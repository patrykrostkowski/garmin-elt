-- Dialect: T-SQL (SQL Server 2016 SP1+; plik: database/dbo/Views/v_Export_ActivityLaps_90d.sql)
CREATE VIEW [dbo].[v_Export_ActivityLaps_90d]
AS
WITH cte_anchor AS (
    SELECT DATEADD(DAY, -89, MAX([day])) AS cutoff_date
    FROM [dbo].[DailySummary]
),
cte_qualifying_activities AS (
    SELECT
        a.activity_id,
        CAST(a.start_time AS DATE) AS activity_date,
        COALESCE(m.Category, N'Unmapped') AS category,
        COALESCE(m.MacroGroup, N'Other') AS macro_group
    FROM [src].[GarminActivities_Activities] AS a
    CROSS JOIN cte_anchor AS anc
    LEFT JOIN [acc].[SportCategoryMap] AS m
        ON m.Sport = a.sport
       AND m.SubSport = COALESCE(a.sub_sport, N'generic')
    WHERE a.start_time >= CAST(anc.cutoff_date AS DATETIME2(7))
      AND COALESCE(m.IsExcluded, 0) = 0
      AND COALESCE(a.sport, N'') <> N'transition'
      AND NOT (a.sport = N'training' AND a.sub_sport = N'breathing')
      AND DATEDIFF(SECOND, CAST('00:00:00' AS TIME(0)), COALESCE(a.moving_time, a.elapsed_time)) >= 60
      AND COALESCE(m.MacroGroup, N'Other') IN (N'Cycling', N'Running', N'Hiking', N'Cardio_Other')
),
cte_laps AS (
    SELECT
        qa.activity_id,
        qa.activity_date,
        qa.category,
        qa.macro_group,
        l.lap,
        COUNT(*) OVER (PARTITION BY l.activity_id) AS lap_count,
        CAST(l.start_time AS DATETIME2(0)) AS lap_start_time,
        DATEDIFF(SECOND, CAST('00:00:00' AS TIME(0)), l.elapsed_time) AS elapsed_sec,
        DATEDIFF(SECOND, CAST('00:00:00' AS TIME(0)), l.moving_time) AS moving_sec,
        CAST(l.distance AS DECIMAL(7, 2)) AS distance_km,
        CAST(ROUND(l.ascent, 0) AS INT) AS ascent_m,
        CASE
            WHEN l.avg_speed > 0.5 AND l.avg_speed < 100.0
                THEN CAST(l.avg_speed AS DECIMAL(5, 1))
        END AS avg_speed_kmh,
        CASE WHEN l.avg_hr BETWEEN 35 AND 220 THEN l.avg_hr END AS avg_hr,
        CASE WHEN l.max_hr BETWEEN 40 AND 230 THEN l.max_hr END AS max_hr,
        CASE WHEN l.avg_cadence BETWEEN 1 AND 250 THEN l.avg_cadence END AS avg_cadence,
        l.avg_power,
        l.normalized_power,
        l.calories
    FROM cte_qualifying_activities AS qa
    INNER JOIN [src].[GarminActivities_ActivityLaps] AS l
        ON l.activity_id = qa.activity_id
)
SELECT
    l.activity_id,
    l.activity_date,
    l.category,
    l.macro_group,
    l.lap,
    l.lap_count,
    l.lap_start_time,
    l.elapsed_sec,
    l.moving_sec,
    l.distance_km,
    l.ascent_m,
    l.avg_speed_kmh,
    l.avg_hr,
    l.max_hr,
    l.avg_hr - LAG(l.avg_hr) OVER (PARTITION BY l.activity_id ORDER BY l.lap) AS avg_hr_delta_prev_lap,
    l.avg_cadence,
    l.avg_power,
    l.normalized_power,
    l.calories
FROM cte_laps AS l
WHERE l.lap_count > 1;
GO

