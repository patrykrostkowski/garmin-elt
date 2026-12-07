
CREATE VIEW [dbo].[v_Export_WeeklySummary_16w]
AS
WITH cte_bounds AS (
    SELECT
        MAX([day]) AS max_day,
        -- Monday of the current week, independent of session SET DATEFIRST
        DATEADD(DAY, -((DATEPART(WEEKDAY, MAX([day])) + @@DATEFIRST - 2) % 7), MAX([day])) AS current_week_start
    FROM [dbo].[DailySummary]
),
cte_hrv AS (
    -- Prefer JSON midnight row (reading_count IS NULL); remap shifted FIT columns as fallback
    SELECT
        CAST(h.[day] AS date) AS hrv_day,
        CASE WHEN h.[reading_count] IS NULL THEN h.[last_night_average] ELSE h.[last_night]            END AS hrv_last_night,
        CASE WHEN h.[reading_count] IS NULL THEN h.[baseline_low]       ELSE h.[baseline_high]         END AS hrv_baseline_low,
        CASE WHEN h.[reading_count] IS NULL THEN h.[baseline_high]      ELSE h.[baseline_balanced_low] END AS hrv_baseline_upper,
        ROW_NUMBER() OVER (
            PARTITION BY CAST(h.[day] AS date)
            ORDER BY CASE WHEN h.[reading_count] IS NULL THEN 0 ELSE 1 END, h.[day] DESC
        ) AS rn
    FROM [src].[GarminHRV_StatusSummary] h
    CROSS JOIN cte_bounds b
    WHERE h.[day] >= CAST(DATEADD(DAY, -160, b.max_day) AS datetime2(7))
),
cte_act_daily AS (
    SELECT
        CAST(a.start_time AS date) AS activity_date,
        COUNT(*) AS sessions_total,
        SUM(CASE WHEN m.Category = N'CrossFit_HIIT' THEN 1 ELSE 0 END) AS sessions_crossfit_hiit,
        SUM(CASE WHEN m.Category = N'Strength' THEN 1 ELSE 0 END) AS sessions_strength,
        SUM(CASE WHEN m.MacroGroup = N'Cycling' THEN 1 ELSE 0 END) AS sessions_cycling,
        SUM(CASE WHEN m.MacroGroup = N'Hiking' THEN 1 ELSE 0 END) AS sessions_hiking,
        SUM(CASE WHEN m.MacroGroup = N'Running' THEN 1 ELSE 0 END) AS sessions_running,
        SUM(CASE WHEN m.FootImpact = 'High' THEN 1 ELSE 0 END) AS sessions_high_foot_impact,
        SUM(DATEDIFF(SECOND, CAST('00:00:00' AS time(0)), COALESCE(a.moving_time, a.elapsed_time))) / 60.0 AS activity_min,
        SUM(CASE WHEN m.MacroGroup = N'Cycling' THEN ISNULL(a.distance, 0.0) ELSE 0.0 END) AS cycling_distance_km,
        SUM(CASE WHEN m.MacroGroup = N'Cycling' THEN ISNULL(a.ascent, 0.0) ELSE 0.0 END) AS cycling_ascent_m,
        SUM(CASE WHEN m.MacroGroup = N'Hiking' THEN ISNULL(a.distance, 0.0) ELSE 0.0 END) AS hiking_distance_km,
        SUM(ISNULL(a.training_load, 0.0)) AS daily_training_load
    FROM [src].[GarminActivities_Activities] a
    CROSS JOIN cte_bounds b
    LEFT JOIN [acc].[SportCategoryMap] m
        ON m.Sport = a.sport
       AND m.SubSport = ISNULL(a.sub_sport, N'generic')
    WHERE a.start_time >= CAST(DATEADD(DAY, -160, b.max_day) AS datetime2(7))
      AND ISNULL(m.IsExcluded, 0) = 0
      AND ISNULL(a.sport, N'') <> N'transition'
      AND NOT (a.sport = N'training' AND a.sub_sport = N'breathing')
      AND DATEDIFF(SECOND, CAST('00:00:00' AS time(0)), COALESCE(a.moving_time, a.elapsed_time)) >= 60
    GROUP BY CAST(a.start_time AS date)
),
cte_daily_enriched AS (
    SELECT
        d.[day],
        DATEADD(DAY, -((DATEPART(WEEKDAY, d.[day]) + @@DATEFIRST - 2) % 7), d.[day]) AS week_start_date,
        b.current_week_start,
        d.total_sleep,
        d.deep_sleep,
        d.rem_sleep,
        d.sleep_score,
        CASE WHEN d.rhr BETWEEN 30 AND 120 THEN d.rhr END AS rhr_clean,
        h.hrv_last_night,
        h.hrv_baseline_low,
        h.hrv_baseline_upper,
        d.stress_avg,
        d.steps,
        CASE WHEN d.calories_bmr > 0 THEN d.calories_bmr END AS calories_bmr,
        ISNULL(d.calories_active, 0) AS calories_active,
        ISNULL(d.moderate_activity_time, 0) + (ISNULL(d.vigorous_activity_time, 0) * 2) AS who_intensity_min,
        ISNULL(d.intensity_time_goal, CAST(250.0 / 7.0 AS decimal(14, 6))) AS intensity_goal_daily,
        ISNULL(a.sessions_total, 0) AS sessions_total,
        ISNULL(a.sessions_crossfit_hiit, 0) AS sessions_crossfit_hiit,
        ISNULL(a.sessions_strength, 0) AS sessions_strength,
        ISNULL(a.sessions_cycling, 0) AS sessions_cycling,
        ISNULL(a.sessions_hiking, 0) AS sessions_hiking,
        ISNULL(a.sessions_running, 0) AS sessions_running,
        ISNULL(a.sessions_high_foot_impact, 0) AS sessions_high_foot_impact,
        ISNULL(a.activity_min, 0.0) AS activity_min,
        ISNULL(a.cycling_distance_km, 0.0) AS cycling_distance_km,
        ISNULL(a.cycling_ascent_m, 0.0) AS cycling_ascent_m,
        ISNULL(a.hiking_distance_km, 0.0) AS hiking_distance_km,
        ISNULL(a.daily_training_load, 0.0) AS daily_training_load
    FROM [dbo].[DailySummary] d
    CROSS JOIN cte_bounds b
    LEFT JOIN cte_hrv h
        ON h.hrv_day = d.[day]
       AND h.rn = 1
    LEFT JOIN cte_act_daily a
        ON a.activity_date = d.[day]
    WHERE d.[day] >= DATEADD(DAY, -160, b.max_day)
),
cte_with_load_ratio AS (
    SELECT
        *,
        AVG(daily_training_load) OVER (ORDER BY [day] ROWS BETWEEN 41 PRECEDING AND CURRENT ROW) AS load_ctl_42d,
        AVG(daily_training_load) OVER (ORDER BY [day] ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS load_atl_7d,
        AVG(CAST(rhr_clean AS float)) OVER (ORDER BY [day] ROWS BETWEEN 29 PRECEDING AND CURRENT ROW) AS rhr_30d_baseline,
        ROW_NUMBER() OVER (PARTITION BY week_start_date ORDER BY [day] DESC) AS rn_week_end,
        ROW_NUMBER() OVER (
            PARTITION BY week_start_date
            ORDER BY CASE WHEN hrv_baseline_low IS NOT NULL THEN 0 ELSE 1 END, [day] DESC
        ) AS rn_hrv_end
    FROM cte_daily_enriched
)
SELECT
    week_start_date,
    DATEPART(ISO_WEEK, week_start_date) AS iso_week,
    COUNT(*) AS days_in_week,
    SUM(sessions_total) AS sessions_total,
    SUM(sessions_crossfit_hiit) AS sessions_crossfit_hiit,
    SUM(sessions_strength) AS sessions_strength,
    SUM(sessions_cycling) AS sessions_cycling,
    SUM(sessions_hiking) AS sessions_hiking,
    SUM(sessions_running) AS sessions_running,
    SUM(sessions_high_foot_impact) AS sessions_high_foot_impact,
    CAST(ROUND(SUM(activity_min), 0) AS int) AS total_activity_min,
    CAST(ROUND(SUM(cycling_distance_km), 1) AS decimal(7, 1)) AS cycling_distance_km,
    CAST(ROUND(SUM(cycling_ascent_m), 0) AS int) AS cycling_ascent_m,
    CAST(ROUND(SUM(hiking_distance_km), 1) AS decimal(6, 1)) AS hiking_distance_km,
    CAST(ROUND(SUM(daily_training_load), 1) AS decimal(7, 1)) AS weekly_training_load,
    SUM(who_intensity_min) AS weekly_who_intensity_min,
    CAST(ROUND(
        CAST(SUM(who_intensity_min) AS float) / NULLIF(CAST(SUM(intensity_goal_daily) AS float), 0.0) * 100.0, 1
    ) AS decimal(5, 1)) AS who_goal_pct,
    CAST(ROUND(AVG(CAST(total_sleep AS float)), 0) AS int) AS avg_sleep_min,
    CAST(ROUND(AVG(CAST(sleep_score AS float)), 1) AS decimal(4, 1)) AS avg_sleep_score,
    CAST(ROUND(AVG(CAST(rhr_clean AS float)), 1) AS decimal(4, 1)) AS avg_rhr,
    CAST(ROUND(AVG(CAST(hrv_last_night AS float)), 1) AS decimal(4, 1)) AS avg_hrv,
    CAST(ROUND(AVG(CAST(stress_avg AS float)), 1) AS decimal(4, 1)) AS avg_stress,
    CAST(ROUND(
        MAX(CASE WHEN rn_week_end = 1 THEN load_atl_7d / NULLIF(load_ctl_42d, 0.0) END), 2
    ) AS decimal(5, 2)) AS week_end_load_acwr,
    CAST(ROUND(AVG(CAST(deep_sleep AS float)), 0) AS int) AS avg_deep_sleep_min,
    CAST(ROUND(AVG(CAST(rem_sleep AS float)), 0) AS int) AS avg_rem_sleep_min,
    CAST(ROUND(AVG(CAST(steps AS float)), 0) AS int) AS avg_steps,
    CAST(ROUND(AVG(CAST(calories_bmr AS float)), 0) AS int) AS avg_calories_bmr,
    CAST(ROUND(AVG(CAST(calories_active AS float)), 0) AS int) AS avg_calories_active,
    CAST(ROUND(MAX(CASE WHEN rn_week_end = 1 THEN load_ctl_42d END), 1) AS decimal(6, 1)) AS week_end_load_ctl,
    CAST(ROUND(MAX(CASE WHEN rn_week_end = 1 THEN load_atl_7d END), 1) AS decimal(6, 1)) AS week_end_load_atl,
    CAST(ROUND(MAX(CASE WHEN rn_week_end = 1 THEN load_ctl_42d - load_atl_7d END), 1) AS decimal(6, 1)) AS week_end_load_tsb,
    CAST(ROUND(MAX(CASE WHEN rn_week_end = 1 THEN rhr_30d_baseline END), 1) AS decimal(5, 1)) AS week_end_rhr_30d_baseline,
    CAST(ROUND(MAX(CASE WHEN rn_hrv_end = 1 THEN hrv_baseline_low END), 0) AS int) AS week_end_hrv_baseline_low,
    CAST(ROUND(MAX(CASE WHEN rn_hrv_end = 1 THEN hrv_baseline_upper END), 0) AS int) AS week_end_hrv_baseline_upper
FROM cte_with_load_ratio
WHERE week_start_date >= DATEADD(WEEK, -15, current_week_start)
GROUP BY week_start_date;

GO

