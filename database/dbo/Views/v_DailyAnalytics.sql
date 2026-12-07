
CREATE   VIEW [dbo].[v_DailyAnalytics] AS

/* ====================================================================================================
DOCUMENTATION: ATHLETE READINESS & PERFORMANCE MODELS
====================================================================================================

1. TRAINING STRESS BALANCE (TSB) - BANISTER MODEL
   - CTL (Chronic Training Load): Represents 'Fitness'. Calculated as a 42-day moving average 
     of active calories. It reflects the long-term physiological adaptations.
   - ATL (Acute Training Load): Represents 'Fatigue'. Calculated as a 7-day moving average 
     of active calories. It reflects the short-term impact of training.
   - TSB (Form): Calculated as (CTL - ATL). 
     * Positive TSB (> 5): Tapering/Fresh. Good for competition.
     * Optimal TSB (-10 to 5): Neutral/Training zone.
     * Negative TSB (< -10): Overload. Risk of overtraining or injury.

2. RHR DEVIATION (AUTONOMIC NERVOUS SYSTEM STATUS)
   - Baseline: 30-day moving average of Resting Heart Rate.
   - Deviation: Difference between 7-day average and 30-day baseline.
   - Interpretation: An increase in RHR (> 3-5 bpm) often indicates systemic stress, 
     incomplete recovery, or oncoming illness.

3. CUSTOM READINESS SCORE (ALGORITHMIC APPROACH)
   - A weighted score (0-100) combining Recovery (Sleep), Daily Stress, and RHR Stability.
   - Formula: (SleepScore * W1) + ((100-AvgStress) * W2) + (RHR_Status_Score * W3).
====================================================================================================
*/

WITH cte_weights AS (
    SELECT TOP 1 * FROM [acc].[AnalyticsWeights]
)
,cte_trends AS (
    SELECT 
        d.*,
        w.Weight_Sleep, w.Weight_Stress, w.Weight_RHR
        -- CTL (Fitness)
        ,AVG(CAST(d.calories_active AS FLOAT)) OVER (ORDER BY d.[day] ROWS BETWEEN 41 PRECEDING AND CURRENT ROW) AS CTL
        -- ATL (Fatigue)
        ,AVG(CAST(d.calories_active AS FLOAT)) OVER (ORDER BY d.[day] ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS ATL
        -- RHR Baseline (30 days)
        ,AVG(CAST(d.rhr AS FLOAT)) OVER (ORDER BY d.[day] ROWS BETWEEN 29 PRECEDING AND CURRENT ROW) AS rhr_baseline
        -- RHR Short Term (7 days)
        ,AVG(CAST(d.rhr AS FLOAT)) OVER (ORDER BY d.[day] ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS rhr_7d_avg
    FROM [dbo].[DailySummary] d
    CROSS JOIN cte_weights w
)
SELECT 
    [day],
    [date_name],
    
    -- PERFORMANCE METRICS
    ROUND(CTL, 1) AS Fitness_CTL,
    ROUND(ATL, 1) AS Fatigue_ATL,
    ROUND(CTL - ATL, 1) AS Form_TSB,
    
    -- RECOVERY METRICS
    rhr AS RHR_Daily,
    ROUND(rhr_baseline, 1) AS RHR_Baseline,
    ROUND(rhr_7d_avg - rhr_baseline, 2) AS RHR_Deviation,

    -- READINESS CALCULATION (Using weights from the config table)
    ROUND(
        (ISNULL(sleep_score, 0) * Weight_Sleep) + 
        ((100 - ISNULL(stress_avg, 50)) * Weight_Stress) + 
        (
            CASE 
                WHEN ABS(rhr - rhr_baseline) <= 2 THEN 100
                WHEN ABS(rhr - rhr_baseline) > 12 THEN 0
                ELSE 100 - (ABS(rhr - rhr_baseline) * 8)
            END * Weight_RHR
        ), 1
    ) AS Custom_Readiness_Score,

    CASE 
        WHEN (CTL - ATL) > 10 AND (rhr_7d_avg - rhr_baseline) < 2 THEN 'Peak Performance'
        WHEN (CTL - ATL) < -20 THEN 'High Injury Risk'
        WHEN (rhr_7d_avg - rhr_baseline) > 4 THEN 'Recovery Required (High RHR)'
        ELSE 'Normal Training'
    END AS TSB_Status_Recommendation
     
    -- ACWR (Acute:Chronic Workload Ratio) - Gabbett Model 
    ,ROUND(ATL / NULLIF(CTL, 0), 2) AS ACWR_Injury_Risk
    ,CASE 
        WHEN (ATL / NULLIF(CTL, 0)) > 1.5 THEN 'Danger Zone (ACWR > 1.5)'
        WHEN (CTL - ATL) > 10 AND (rhr_7d_avg - rhr_baseline) < 2 THEN 'Peak Performance'
        WHEN (CTL - ATL) < -20 THEN 'High Fatigue'
        WHEN (rhr_7d_avg - rhr_baseline) > 4 THEN 'Recovery Required (High RHR)'
        ELSE 'Optimal / Sweet Spot'
    END AS ACWR_Status_Recommendation
FROM cte_trends;

GO

