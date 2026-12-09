


CREATE   VIEW [dbo].[v_Export_DailyHealth_90d]
AS
/* ====================================================================================================
DOCUMENTATION: DAILY HEALTH, RECOVERY & LOAD EXPORT (90-DAY ROLLING SNAPSHOT)
====================================================================================================
Target file: daily_health_90d.csv | Grain: 1 row per calendar day ([day])
Window:      Last 90 days anchored to MAX([day]) in [dbo].[DailySummary], computed over a 134-day
             warm-up buffer so 42-day CTL, 30-day RHR, and 28-day HRV baselines avoid cold-start bias.
====================================================================================================
*/
WITH cte_bounds AS (
    SELECT MAX([day]) AS max_day
    FROM [dbo].[DailySummary]
),
cte_weights AS (
    SELECT TOP (1)
        Weight_Sleep,
        Weight_Stress,
        Weight_RHR
    FROM [acc].[AnalyticsWeights]
),
cte_hrv AS (
    -- Prefer JSON midnight row (reading_count IS NULL); remap shifted FIT columns as fallback
    SELECT
        CAST(h.[day] AS date) AS [day],
        CAST(ROUND(CASE WHEN h.[reading_count] IS NULL THEN h.[last_night_average] ELSE h.[last_night]            END, 0) AS int) AS hrv_last_night,
        CAST(ROUND(h.[weekly_average], 0) AS int)                                                                                   AS hrv_7d_garmin,
        CAST(ROUND(CASE WHEN h.[reading_count] IS NULL THEN h.[baseline_low]       ELSE h.[baseline_high]         END, 0) AS int) AS hrv_baseline_low,
        CAST(ROUND(CASE WHEN h.[reading_count] IS NULL THEN h.[baseline_high]      ELSE h.[baseline_balanced_low] END, 0) AS int) AS hrv_baseline_upper,
        h.[hrv_status],
        ROW_NUMBER() OVER (
            PARTITION BY CAST(h.[day] AS date)
            ORDER BY CASE WHEN h.[reading_count] IS NULL THEN 0 ELSE 1 END, h.[day] DESC
        ) AS rn
    FROM [src].[GarminHRV_StatusSummary] h
    CROSS JOIN cte_bounds b
    WHERE h.[day] >= CAST(DATEADD(DAY, -134, b.max_day) AS datetime2(7))
),
cte_daily_load AS (
    SELECT
        CAST(a.start_time AS date) AS activity_date,
        COUNT(*) AS activity_count,
        SUM(ISNULL(a.training_load, 0.0)) AS daily_training_load,
        SUM(
            DATEDIFF(SECOND, CAST('00:00:00' AS time(0)), COALESCE(a.moving_time, a.elapsed_time))
        ) / 60.0 AS daily_activity_min
    FROM [src].[GarminActivities_Activities] a
    CROSS JOIN cte_bounds b
    LEFT JOIN [acc].[SportCategoryMap] m
        ON m.Sport = a.sport
       AND m.SubSport = ISNULL(a.sub_sport, N'generic')
    WHERE a.start_time >= CAST(DATEADD(DAY, -134, b.max_day) AS datetime2(7))
      AND ISNULL(m.IsExcluded, 0) = 0
      AND ISNULL(a.sport, N'') <> N'transition'
      AND NOT (a.sport = N'training' AND a.sub_sport = N'breathing')
      AND DATEDIFF(SECOND, CAST('00:00:00' AS time(0)), COALESCE(a.moving_time, a.elapsed_time)) >= 60
    GROUP BY CAST(a.start_time AS date)
),
cte_base AS (
    SELECT
        d.[day],
        b.max_day,
        d.date_name,
        d.isweekend_ind,
        CASE WHEN d.rhr BETWEEN 30 AND 120 THEN d.rhr END AS rhr_clean,
        d.total_sleep,
        d.deep_sleep,
        d.rem_sleep,
        d.sleep_score,
        d.qualifier AS sleep_qualifier,
        d.stress_avg,
        d.bb_min,
        d.bb_max,
        d.bb_charged,
        d.steps,
        CASE WHEN d.calories_bmr > 0 THEN d.calories_bmr END AS calories_bmr,
        ISNULL(d.calories_active, 0) AS calories_active,
        ISNULL(d.moderate_activity_time, 0) AS mod_min,
        ISNULL(d.vigorous_activity_time, 0) AS vig_min,
        ISNULL(d.moderate_activity_time, 0) + (ISNULL(d.vigorous_activity_time, 0) * 2) AS who_intensity_min,
        ISNULL(d.intensity_time_goal, CAST(250.0 / 7.0 AS decimal(14, 6))) AS intensity_goal_daily,
        h.hrv_last_night,
        h.hrv_7d_garmin,
        h.hrv_baseline_low,
        h.hrv_baseline_upper,
        h.hrv_status,
        ISNULL(l.activity_count, 0) AS activity_count,
        ISNULL(l.daily_training_load, 0.0) AS daily_training_load,
        ISNULL(l.daily_activity_min, 0.0) AS daily_activity_min,
        w.[weight] AS weight_kg,
        wt.Weight_Sleep,
        wt.Weight_Stress,
        wt.Weight_RHR
    FROM [dbo].[DailySummary] d
    CROSS JOIN cte_bounds b
    CROSS JOIN cte_weights wt
    LEFT JOIN cte_hrv h
        ON h.[day] = d.[day]
       AND h.rn = 1
    LEFT JOIN cte_daily_load l
        ON l.activity_date = d.[day]
    LEFT JOIN [src].[Garmin_Weight] w
        ON w.[day] = d.[day]
    WHERE d.[day] >= DATEADD(DAY, -134, b.max_day)
),
cte_rolling AS (
    SELECT
        *,
        AVG(CAST(rhr_clean AS float)) OVER (ORDER BY [day] ROWS BETWEEN 29 PRECEDING AND CURRENT ROW) AS rhr_30d_baseline,
        AVG(CAST(rhr_clean AS float)) OVER (ORDER BY [day] ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS rhr_7d_avg,
        AVG(CAST(hrv_last_night AS float)) OVER (ORDER BY [day] ROWS BETWEEN 27 PRECEDING AND CURRENT ROW) AS hrv_28d_avg,
        AVG(daily_training_load) OVER (ORDER BY [day] ROWS BETWEEN 41 PRECEDING AND CURRENT ROW) AS load_ctl_42d,
        AVG(daily_training_load) OVER (ORDER BY [day] ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS load_atl_7d,
        AVG(CAST(calories_active AS float)) OVER (ORDER BY [day] ROWS BETWEEN 41 PRECEDING AND CURRENT ROW) AS kcal_ctl_42d,
        AVG(CAST(calories_active AS float)) OVER (ORDER BY [day] ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS kcal_atl_7d,
        SUM(who_intensity_min) OVER (ORDER BY [day] ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS rolling_7d_intensity_min,
        SUM(intensity_goal_daily) OVER (ORDER BY [day] ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS rolling_7d_goal_min
    FROM cte_base
)
SELECT
    [day],
    date_name AS day_name,
    isweekend_ind AS is_weekend,
    total_sleep AS sleep_min,
    deep_sleep AS deep_sleep_min,
    rem_sleep AS rem_sleep_min,
    sleep_score,
    sleep_qualifier,
    rhr_clean AS rhr,
    CAST(ROUND(rhr_30d_baseline, 1) AS decimal(5, 1)) AS rhr_30d_baseline,
    CAST(ROUND(rhr_7d_avg - rhr_30d_baseline, 2) AS decimal(5, 2)) AS rhr_7d_dev,
    hrv_last_night,
    hrv_7d_garmin,
    CAST(ROUND(hrv_28d_avg, 1) AS decimal(5, 1)) AS hrv_28d_avg,
    hrv_baseline_low,
    hrv_baseline_upper,
    hrv_status,
    stress_avg,
    bb_min,
    bb_max,
    bb_charged,
    CAST(ROUND(weight_kg, 1) AS decimal(5, 1)) AS weight_kg,
    steps,
    calories_bmr,
    calories_active,
    activity_count,
    CAST(ROUND(daily_activity_min, 1) AS decimal(6, 1)) AS daily_activity_min,
    CAST(ROUND(daily_training_load, 1) AS decimal(6, 1)) AS daily_training_load,
    CAST(ROUND(load_ctl_42d, 1) AS decimal(6, 1)) AS load_ctl_42d,
    CAST(ROUND(load_atl_7d, 1) AS decimal(6, 1)) AS load_atl_7d,
    CAST(ROUND(load_ctl_42d - load_atl_7d, 1) AS decimal(6, 1)) AS load_tsb,
    CAST(ROUND(load_atl_7d / NULLIF(load_ctl_42d, 0.0), 2) AS decimal(5, 2)) AS load_acwr,
    CAST(ROUND(kcal_atl_7d / NULLIF(kcal_ctl_42d, 0.0), 2) AS decimal(5, 2)) AS kcal_acwr,
    CASE
        WHEN sleep_score IS NULL OR rhr_clean IS NULL THEN NULL
        ELSE CAST(ROUND(
            (sleep_score * Weight_Sleep)
            + ((100 - ISNULL(stress_avg, 50)) * Weight_Stress)
            + (
                CASE
                    WHEN ABS(rhr_clean - rhr_30d_baseline) <= 2 THEN 100
                    WHEN ABS(rhr_clean - rhr_30d_baseline) > 12 THEN 0
                    ELSE 100 - (ABS(rhr_clean - rhr_30d_baseline) * 8)
                END * Weight_RHR
            ), 1
        ) AS decimal(5, 1))
    END AS readiness_score,
    mod_min,
    vig_min,
    rolling_7d_intensity_min,
    CAST(ROUND(
        CAST(rolling_7d_intensity_min AS float) / NULLIF(CAST(rolling_7d_goal_min AS float), 0.0) * 100.0, 1
    ) AS decimal(5, 1)) AS rolling_7d_who_goal_pct
FROM cte_rolling
WHERE [day] >= DATEADD(DAY, -89, max_day);

GO

