CREATE   VIEW [dbo].[v_IntensityAnalytics] AS

/* ====================================================================================================
DOCUMENTATION: INTENSITY ANALYTICS & TRAINING PROFILES
====================================================================================================

1. INTENSITY EQUIVALENT & WHO GUIDELINES
   - Based on World Health Organization (WHO) and American Heart Association (AHA) standards.
   - 1 minute of Vigorous activity is physiologically equivalent to 2 minutes of Moderate activity.
   - Total_Intensity_Mins = Moderate_Mins + (Vigorous_Mins * 2).
   - The default rolling weekly goal is 150 minutes of Moderate-equivalent activity.

2. DAILY TRAINING PROFILES (CATEGORIZATION)
   - Rest Day: 0 minutes of intensity.
   - Active Recovery: 1 to 30 minutes of total intensity. Light movement.
   - Base Building (Aerobic): > 30 mins total, with Vigorous minutes making up less than 
     20% of the Moderate minutes. Focuses on Zone 2 / aerobic foundation.
   - High Intensity (Anaerobic): > 30 mins total, with Vigorous minutes exceeding 
     20% of the Moderate minutes. Focuses on threshold, VO2 max, or heavy intervals.

3. ROLLING METRICS (7-DAY)
   - Rolling_7D_Intensity: A dynamic 7-day sum of intensity minutes to track goal completion
     on any given day, without being restricted to calendar weeks (Monday-Sunday).
====================================================================================================
*/

WITH cte_daily_intensity AS (
    SELECT 
        [day],
        [date_name],
        
        -- Raw intensity minutes from Garmin
        ISNULL(moderate_activity_time, 0) AS Mod_Mins,
        ISNULL(vigorous_activity_time, 0) AS Vig_Mins,
        ISNULL(intensity_time_goal, 150) AS Goal_Mins, 
        
        -- Intensity Equivalent calculation (1 Vigorous = 2 Moderate)
        (ISNULL(moderate_activity_time, 0) + (ISNULL(vigorous_activity_time, 0) * 2)) AS Total_Intensity_Mins
    FROM [dbo].[DailySummary]
)
,cte_weekly_rolling AS (
    SELECT 
        *,
        -- 7-day rolling sum of intensity minutes
        SUM(Total_Intensity_Mins) OVER (ORDER BY [day] ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS Rolling_7D_Intensity,
        -- Fetching the goal for the rolling calculation
        SUM(Goal_Mins) OVER (ORDER BY [day] ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS Rolling_7D_Goal
    FROM cte_daily_intensity
)
SELECT 
    [day],
    [date_name],
    
    -- RAW METRICS (Useful for stacked bar charts)
    Mod_Mins,
    Vig_Mins,
    Total_Intensity_Mins,
    
    -- DAY PROFILE CLASSIFICATION (Useful for pie charts / legends)
    CASE
        WHEN Total_Intensity_Mins = 0 THEN 'Rest Day'
        WHEN Total_Intensity_Mins BETWEEN 1 AND 30 THEN 'Active Recovery'
        WHEN Total_Intensity_Mins > 30 AND Vig_Mins < (Mod_Mins * 0.2) THEN 'Base Building (Aerobic)'
        WHEN Vig_Mins >= (Mod_Mins * 0.2) AND Total_Intensity_Mins > 30 THEN 'High Intensity (Anaerobic)'
        ELSE 'Other'
    END AS Day_Training_Profile,

    -- WEEKLY ANALYTICS (Useful for line charts tracking progress vs goal)
    Rolling_7D_Intensity,
    Rolling_7D_Goal,
    ROUND(CAST(Rolling_7D_Intensity AS FLOAT) / NULLIF(Rolling_7D_Goal, 0) * 100, 1) AS Goal_Completion_Pct,
    
    -- GOAL STATUS (Useful for KPI cards or conditional formatting)
    CASE 
        WHEN Rolling_7D_Intensity >= Rolling_7D_Goal THEN 'Goal Reached'
        ELSE 'Under Target'
    END AS Rolling_Goal_Status
FROM cte_weekly_rolling;

GO

