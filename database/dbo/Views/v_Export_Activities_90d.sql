

CREATE   VIEW [dbo].[v_Export_Activities_90d]
AS
/* ====================================================================================================
DOCUMENTATION: INDIVIDUAL ACTIVITIES & CARDIAC DRIFT EXPORT (90-DAY ROLLING SNAPSHOT)
====================================================================================================
Target file: activities_90d.csv | Grain: 1 row per qualifying workout (activity_id)
Window:      Last 90 days anchored to MAX([day]) in [dbo].[DailySummary].

METRICS CALCULATED:
1. Classification & Volume:
   - Maps (sport, sub_sport) via [acc].[SportCategoryMap] to category, macro_group, and foot_impact
     (fallback: 'Unmapped' / 'Other' / 'Unknown').
   - Elapsed/moving duration (min), distance (km), ascent (m), avg_speed (km/h), sanitized HR/cadence,
     calories, training_load, aerobic/anaerobic TE, self-evaluation (feel/effort), and steps VO2max.
2. Heart Rate Zone Distribution:
   - Preserves Garmin hr_zones_method and hrz_2_bounds (to distinguish %HRmax vs %LTHR cutovers).
   - Time in Z1-Z5 (min) and low-intensity share (z1_z2_pct = (Z1 + Z2) / total zone time * 100).
3. Cardiac Drift & Aerobic Decoupling (from [src].[GarminActivities_ActivityRecords]):
   - Scope: Cycling, Running, Hiking, Cardio_Other (excluding Swimming); ignores pauses (> 15s gap)
     and barometer spikes (>= 50m between consecutive samples).
   - hr_q1_q4 (active time >= 15 min): time-weighted avg HR across the 4 quartiles of active time.
   - Full-session H1 vs H2 metrics (active time >= 35 min / 2100s, >= 15 min per half; no warm-up cutoff
     since warm-up is excluded from recorded sessions):
     * steady_hr_cv_pct: HR coefficient of variation (SD / mean * 100); distinguishes steady Z2 vs intervals.
     * hr_drift_pct: % HR change from H1 to H2 ((H2_HR - H1_HR) / H1_HR * 100).
     * speed_delta_pct: % speed change from H1 to H2 (requires >= 80% valid speed coverage per half).
     * spd_hr_decoupling_pct: Efficiency Factor (EF = Speed / HR) drop ((EF_H1 - EF_H2) / EF_H1 * 100).
     * elev_h1_h2_m: net elevation gain/loss (m) in H1 vs H2 (requires >= 30 valid samples per half).

EXCLUSION RULES:
   - Excludes mapped IsExcluded = 1 sports, 'transition', 'training/breathing', and sessions < 60s.
====================================================================================================
*/
WITH cte_bounds AS (
    SELECT MAX([day]) AS max_day
    FROM [dbo].[DailySummary]
),
cte_raw AS (
    SELECT
        a.activity_id,
        CAST(a.start_time AS date) AS activity_date,
        CAST(a.start_time AS datetime2(0)) AS start_time,
        a.[name],
        a.[description],
        ISNULL(m.Category, N'Unmapped') AS category,
        ISNULL(m.MacroGroup, N'Other') AS macro_group,
        ISNULL(m.FootImpact, 'Unknown') AS foot_impact,
        a.sport,
        a.sub_sport,
        DATEDIFF(SECOND, CAST('00:00:00' AS time(0)), a.elapsed_time) AS elapsed_sec,
        DATEDIFF(SECOND, CAST('00:00:00' AS time(0)), a.moving_time) AS moving_sec,
        a.distance,
        a.ascent,
        a.avg_speed,
        CASE WHEN a.avg_hr BETWEEN 35 AND 220 THEN a.avg_hr END AS avg_hr,
        CASE WHEN a.max_hr BETWEEN 40 AND 230 THEN a.max_hr END AS max_hr,
        CASE WHEN a.avg_cadence BETWEEN 1 AND 250 THEN a.avg_cadence END AS avg_cadence,
        a.calories,
        a.training_load,
        a.training_effect,
        a.anaerobic_training_effect,
        ev.self_eval_feel,
        ev.self_eval_effort,
        s.vo2_max,
        a.hr_calc_type AS hr_zones_method,
        CASE
            WHEN a.hrz_2_hr IS NOT NULL AND a.hrz_3_hr IS NOT NULL
            THEN CONCAT(a.hrz_2_hr, '-', a.hrz_3_hr)
        END AS hrz_2_bounds,
        ISNULL(DATEDIFF(SECOND, CAST('00:00:00' AS time(0)), a.hrz_1_time), 0) AS hrz_1_sec,
        ISNULL(DATEDIFF(SECOND, CAST('00:00:00' AS time(0)), a.hrz_2_time), 0) AS hrz_2_sec,
        ISNULL(DATEDIFF(SECOND, CAST('00:00:00' AS time(0)), a.hrz_3_time), 0) AS hrz_3_sec,
        ISNULL(DATEDIFF(SECOND, CAST('00:00:00' AS time(0)), a.hrz_4_time), 0) AS hrz_4_sec,
        ISNULL(DATEDIFF(SECOND, CAST('00:00:00' AS time(0)), a.hrz_5_time), 0) AS hrz_5_sec
    FROM [src].[GarminActivities_Activities] a
    CROSS JOIN cte_bounds b
    LEFT JOIN [acc].[SportCategoryMap] m
        ON m.Sport = a.sport
       AND m.SubSport = ISNULL(a.sub_sport, N'generic')
    LEFT JOIN [src].[GarminActivities_StepsActivities] s
        ON s.activity_id = a.activity_id
    LEFT JOIN [src].[GarminActivities_ActivitiesEvaluations] ev
        ON ev.activity_id = a.activity_id
    WHERE a.start_time >= CAST(DATEADD(DAY, -89, b.max_day) AS datetime2(7))
      AND ISNULL(m.IsExcluded, 0) = 0
      AND ISNULL(a.sport, N'') <> N'transition'
      AND NOT (a.sport = N'training' AND a.sub_sport = N'breathing')
      AND DATEDIFF(SECOND, CAST('00:00:00' AS time(0)), COALESCE(a.moving_time, a.elapsed_time)) >= 60
),
cte_rec_lag AS (
    SELECT
        r.activity_id,
        r.[record],
        r.[timestamp],
        r.hr,
        CASE WHEN r.speed > 0.5 AND r.speed < 100.0 THEN r.speed END AS valid_speed,
        r.altitude,
        LAG(r.[timestamp]) OVER (PARTITION BY r.activity_id ORDER BY r.[record]) AS prev_ts,
        LAG(r.altitude) OVER (PARTITION BY r.activity_id ORDER BY r.[record]) AS prev_alt
    FROM cte_raw c
    INNER JOIN [src].[GarminActivities_ActivityRecords] r
        ON r.activity_id = c.activity_id
    WHERE c.macro_group IN (N'Cycling', N'Running', N'Hiking', N'Cardio_Other')
      AND c.category <> N'Swimming'
      AND COALESCE(c.moving_sec, c.elapsed_sec) >= 900
      AND r.[timestamp] IS NOT NULL
      AND r.hr BETWEEN 40 AND 220
),
cte_rec_deltas AS (
    SELECT
        activity_id,
        [record],
        hr,
        valid_speed,
        CASE
            WHEN prev_ts IS NOT NULL
             AND DATEDIFF(SECOND, prev_ts, [timestamp]) BETWEEN 1 AND 15
            THEN DATEDIFF(SECOND, prev_ts, [timestamp])
            ELSE 0
        END AS dt_sec,
        CASE
            WHEN altitude IS NOT NULL AND prev_alt IS NOT NULL
             AND ABS(altitude - prev_alt) < 50.0
            THEN altitude - prev_alt
        END AS alt_diff
    FROM cte_rec_lag
),
cte_rec_window AS (
    SELECT
        activity_id,
        hr,
        valid_speed,
        dt_sec,
        alt_diff,
        SUM(dt_sec) OVER (PARTITION BY activity_id ORDER BY [record] ROWS UNBOUNDED PRECEDING) AS cum_sec,
        SUM(dt_sec) OVER (PARTITION BY activity_id) AS total_active_sec
    FROM cte_rec_deltas
    WHERE dt_sec > 0
),
cte_drift_agg AS (
    SELECT
        activity_id,
        MAX(total_active_sec) AS total_active_sec,
        CAST(ROUND(
            SUM(CASE WHEN cum_sec <= total_active_sec * 0.25 THEN CAST(hr AS float) * dt_sec END)
            / NULLIF(SUM(CASE WHEN cum_sec <= total_active_sec * 0.25 THEN dt_sec END), 0), 0
        ) AS int) AS hr_q1,
        CAST(ROUND(
            SUM(CASE WHEN cum_sec > total_active_sec * 0.25 AND cum_sec <= total_active_sec * 0.50 THEN CAST(hr AS float) * dt_sec END)
            / NULLIF(SUM(CASE WHEN cum_sec > total_active_sec * 0.25 AND cum_sec <= total_active_sec * 0.50 THEN dt_sec END), 0), 0
        ) AS int) AS hr_q2,
        CAST(ROUND(
            SUM(CASE WHEN cum_sec > total_active_sec * 0.50 AND cum_sec <= total_active_sec * 0.75 THEN CAST(hr AS float) * dt_sec END)
            / NULLIF(SUM(CASE WHEN cum_sec > total_active_sec * 0.50 AND cum_sec <= total_active_sec * 0.75 THEN dt_sec END), 0), 0
        ) AS int) AS hr_q3,
        CAST(ROUND(
            SUM(CASE WHEN cum_sec > total_active_sec * 0.75 THEN CAST(hr AS float) * dt_sec END)
            / NULLIF(SUM(CASE WHEN cum_sec > total_active_sec * 0.75 THEN dt_sec END), 0), 0
        ) AS int) AS hr_q4,
        STDEV(CASE WHEN total_active_sec >= 2100 THEN CAST(hr AS float) END)
        / NULLIF(AVG(CASE WHEN total_active_sec >= 2100 THEN CAST(hr AS float) END), 0)
        * 100.0 AS steady_hr_cv_pct,
        SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec <= total_active_sec * 0.50 THEN dt_sec END) AS h1_hr_sec,
        SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec > total_active_sec * 0.50 THEN dt_sec END) AS h2_hr_sec,
        SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec <= total_active_sec * 0.50 THEN CAST(hr AS float) * dt_sec END)
        / NULLIF(SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec <= total_active_sec * 0.50 THEN dt_sec END), 0) AS h1_hr,
        SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec > total_active_sec * 0.50 THEN CAST(hr AS float) * dt_sec END)
        / NULLIF(SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec > total_active_sec * 0.50 THEN dt_sec END), 0) AS h2_hr,
        SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec <= total_active_sec * 0.50 AND valid_speed IS NOT NULL THEN dt_sec END) AS h1_spd_sec,
        SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec > total_active_sec * 0.50 AND valid_speed IS NOT NULL THEN dt_sec END) AS h2_spd_sec,
        SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec <= total_active_sec * 0.50 AND valid_speed IS NOT NULL THEN valid_speed * dt_sec END)
        / NULLIF(SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec <= total_active_sec * 0.50 AND valid_speed IS NOT NULL THEN dt_sec END), 0) AS h1_spd,
        SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec > total_active_sec * 0.50 AND valid_speed IS NOT NULL THEN valid_speed * dt_sec END)
        / NULLIF(SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec > total_active_sec * 0.50 AND valid_speed IS NOT NULL THEN dt_sec END), 0) AS h2_spd,
        COUNT(CASE WHEN total_active_sec >= 2100 AND cum_sec <= total_active_sec * 0.50 AND alt_diff IS NOT NULL THEN 1 END) AS h1_elev_cnt,
        COUNT(CASE WHEN total_active_sec >= 2100 AND cum_sec > total_active_sec * 0.50 AND alt_diff IS NOT NULL THEN 1 END) AS h2_elev_cnt,
        SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec <= total_active_sec * 0.50 THEN alt_diff END) AS h1_net_elev,
        SUM(CASE WHEN total_active_sec >= 2100 AND cum_sec > total_active_sec * 0.50 THEN alt_diff END) AS h2_net_elev
    FROM cte_rec_window
    GROUP BY activity_id
),
cte_drift_final AS (
    SELECT
        activity_id,
        CASE
            WHEN hr_q1 IS NOT NULL AND hr_q2 IS NOT NULL AND hr_q3 IS NOT NULL AND hr_q4 IS NOT NULL
            THEN CONCAT(hr_q1, '/', hr_q2, '/', hr_q3, '/', hr_q4)
        END AS hr_q1_q4,
        CASE
            WHEN h1_hr_sec >= 900 AND h2_hr_sec >= 900
            THEN CAST(ROUND(steady_hr_cv_pct, 1) AS decimal(5, 1))
        END AS steady_hr_cv_pct,
        CASE
            WHEN h1_hr_sec >= 900 AND h2_hr_sec >= 900
            THEN CAST(ROUND((h2_hr - h1_hr) / NULLIF(h1_hr, 0.0) * 100.0, 1) AS decimal(6, 1))
        END AS hr_drift_pct,
        CASE
            WHEN h1_hr_sec >= 900 AND h2_hr_sec >= 900
             AND h1_spd_sec >= h1_hr_sec * 0.8 AND h2_spd_sec >= h2_hr_sec * 0.8
            THEN CAST(ROUND((h2_spd - h1_spd) / NULLIF(h1_spd, 0.0) * 100.0, 1) AS decimal(6, 1))
        END AS speed_delta_pct,
        CASE
            WHEN h1_hr_sec >= 900 AND h2_hr_sec >= 900
             AND h1_spd_sec >= h1_hr_sec * 0.8 AND h2_spd_sec >= h2_hr_sec * 0.8
            THEN CAST(ROUND(
                ((h1_spd / NULLIF(h1_hr, 0.0)) - (h2_spd / NULLIF(h2_hr, 0.0)))
                / NULLIF((h1_spd / NULLIF(h1_hr, 0.0)), 0.0) * 100.0, 1
            ) AS decimal(6, 1))
        END AS spd_hr_decoupling_pct,
        CASE
            WHEN h1_elev_cnt >= 30 AND h2_elev_cnt >= 30
            THEN CONCAT(
                CASE WHEN CAST(ROUND(h1_net_elev, 0) AS int) >= 0 THEN '+' ELSE '' END,
                CAST(ROUND(h1_net_elev, 0) AS int),
                '/',
                CASE WHEN CAST(ROUND(h2_net_elev, 0) AS int) >= 0 THEN '+' ELSE '' END,
                CAST(ROUND(h2_net_elev, 0) AS int)
            )
        END AS elev_h1_h2_m
    FROM cte_drift_agg
)
SELECT
    c.activity_id,
    c.activity_date,
    c.start_time,
    c.[name],
    c.[description],
    c.category,
    c.macro_group,
    c.foot_impact,
    c.sport,
    c.sub_sport,
    CAST(ROUND(c.elapsed_sec / 60.0, 1) AS decimal(6, 1)) AS elapsed_min,
    CAST(ROUND(c.moving_sec / 60.0, 1) AS decimal(6, 1)) AS moving_min,
    CAST(ROUND(c.distance, 2) AS decimal(7, 2)) AS distance_km,
    CAST(ROUND(c.ascent, 0) AS int) AS ascent_m,
    CAST(ROUND(c.avg_speed, 1) AS decimal(5, 1)) AS avg_speed_kmh,
    c.avg_hr,
    c.max_hr,
    c.avg_cadence,
    c.calories,
    CAST(ROUND(c.training_load, 1) AS decimal(6, 1)) AS training_load,
    CAST(ROUND(c.training_effect, 1) AS decimal(4, 1)) AS aerobic_te,
    CAST(ROUND(c.anaerobic_training_effect, 1) AS decimal(4, 1)) AS anaerobic_te,
    c.self_eval_feel,
    c.self_eval_effort,
    CAST(ROUND(c.vo2_max, 1) AS decimal(4, 1)) AS vo2_max,
    c.hr_zones_method,
    c.hrz_2_bounds,
    CAST(ROUND(c.hrz_1_sec / 60.0, 1) AS decimal(5, 1)) AS hrz_1_min,
    CAST(ROUND(c.hrz_2_sec / 60.0, 1) AS decimal(5, 1)) AS hrz_2_min,
    CAST(ROUND(c.hrz_3_sec / 60.0, 1) AS decimal(5, 1)) AS hrz_3_min,
    CAST(ROUND(c.hrz_4_sec / 60.0, 1) AS decimal(5, 1)) AS hrz_4_min,
    CAST(ROUND(c.hrz_5_sec / 60.0, 1) AS decimal(5, 1)) AS hrz_5_min,
    CAST(ROUND(
        100.0 * (c.hrz_1_sec + c.hrz_2_sec)
        / NULLIF(c.hrz_1_sec + c.hrz_2_sec + c.hrz_3_sec + c.hrz_4_sec + c.hrz_5_sec, 0), 1
    ) AS decimal(5, 1)) AS z1_z2_pct,
    d.hr_q1_q4,
    d.steady_hr_cv_pct,
    d.hr_drift_pct,
    d.speed_delta_pct,
    d.spd_hr_decoupling_pct,
    d.elev_h1_h2_m
FROM cte_raw c
LEFT JOIN cte_drift_final d
    ON d.activity_id = c.activity_id;

GO

