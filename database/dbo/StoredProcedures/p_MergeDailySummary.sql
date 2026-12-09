
CREATE PROCEDURE [dbo].[p_MergeDailySummary]
    @CutOffDate DATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Start parameter for standard filtering (-1 day to catch late arrivals)
    DECLARE @ProcessStartDate DATETIME2 =
        CAST(DATEADD(DAY, -1, @CutOffDate) AS DATETIME2);

    -- Buffer parameter for Moving Average (RHR)
    DECLARE @WindowBufferStartDate DATETIME2 =
        CAST(DATEADD(DAY, -3, @CutOffDate) AS DATETIME2);

    DROP TABLE IF EXISTS #dailysummary;

    CREATE TABLE #dailysummary
    (
        [day] DATE PRIMARY KEY,
        [date_name] NVARCHAR(30),
        [isweekend_ind] INT,
        [hr_min] INT,
        [hr_max] INT,
        [hr_avg] INT,
        [rhr] INT,
        [rhr_min] INT,
        [rhr_max] INT,
        [step_goal] INT,
        [steps] INT,
        [moderate_activity_time] INT,
        [vigorous_activity_time] INT,
        [intensity_time_goal] DECIMAL(14, 6),
        [floors_up] FLOAT,
        [floors_down] FLOAT,
        [floors_goal] FLOAT,
        [total_sleep] INT,
        [sleep_min] INT,
        [sleep_max] INT,
        [deep_sleep] INT,
        [light_sleep] INT,
        [rem_sleep] INT,
        [awake] INT,
        [sleep_score] INT,
        [qualifier] NVARCHAR(255),
        [next_day_total_sleep] INT,
        [next_day_deep_sleep] INT,
        [next_day_light_sleep] INT,
        [next_day_rem_sleep] INT,
        [next_day_awake] INT,
        [next_day_sleep_score] INT,
        [next_day_qualifier] NVARCHAR(255),
        [stress_avg] INT,
        [passive_distance_km] FLOAT,
        [calories_total] INT,
        [calories_bmr] INT,
        [calories_active] INT,
        [activities] INT,
        [activities_calories] INT,
        [activities_distance_km] FLOAT,
        [total_distance_km] FLOAT,
        [hydration_goal] INT,
        [hydration_intake] INT,
        [sweat_loss] INT,
        [spo2_avg] FLOAT,
        [spo2_min] FLOAT,
        [rr_avg_waking] FLOAT,
        [rr_max] FLOAT,
        [rr_min] FLOAT,
        [bb_charged] INT,
        [bb_max] INT,
        [bb_min] INT,
        [description] NVARCHAR(255)
    );

    -- 1. ISOLATED AGGREGATIONS
    WITH cte_rhr_window AS
    (
        SELECT
            [timestamp],
            AVG(heart_rate) OVER (
                ORDER BY [timestamp]
                ROWS BETWEEN 30 PRECEDING AND CURRENT ROW
            ) AS moving_avg
        FROM [src].[GarminMonitoring_MonitoringHr]
        WHERE [timestamp] >= @WindowBufferStartDate
    ),
    cte_rhr AS
    (
        SELECT
            CAST([timestamp] AS DATE) AS [day],
            MIN(moving_avg) AS resting_heart_rate
        FROM cte_rhr_window
        WHERE [timestamp] >= @ProcessStartDate
        GROUP BY CAST([timestamp] AS DATE)
    ),
    cte_hr AS
    (
        SELECT
            CAST([timestamp] AS DATE) AS [day],
            MIN(heart_rate) AS min_heart_rate,
            MAX(heart_rate) AS max_heart_rate,
            AVG(heart_rate) AS avg_heart_rate
        FROM [src].[GarminMonitoring_MonitoringHr]
        WHERE [timestamp] >= @ProcessStartDate
        GROUP BY CAST([timestamp] AS DATE)
    ),
    cte_stress AS
    (
        SELECT
            CAST([timestamp] AS DATE) AS [day],
            AVG(stress) AS avg_stress
        FROM [src].[Garmin_Stress]
        WHERE [timestamp] >= @ProcessStartDate
          AND stress > 0
        GROUP BY CAST([timestamp] AS DATE)
    ),
    cte_activity_time AS
    (
        SELECT
            CAST([timestamp] AS DATE) AS [day],
            SUM(DATEDIFF(MINUTE, '00:00:00', moderate_activity_time)) AS moderate_activity_time,
            SUM(DATEDIFF(MINUTE, '00:00:00', vigorous_activity_time)) AS vigorous_activity_time
        FROM [src].[GarminMonitoring_MonitoringIntensity]
        WHERE [timestamp] >= @ProcessStartDate
        GROUP BY CAST([timestamp] AS DATE)
    ),
    cte_steps AS
    (
        SELECT
            CAST([timestamp] AS DATE) AS [day],
            ROUND(SUM(distance) / 1000.0, 2) AS passive_distance_km,
            SUM(steps) AS steps,
            SUM(active_calories) AS active_calories
        FROM [src].[GarminMonitoring_Monitoring]
        WHERE [timestamp] >= @ProcessStartDate
          AND CAST([timestamp] AS TIME) = '23:59:59'
          AND activity_type NOT IN ('generic', 'stop_disable')
        GROUP BY CAST([timestamp] AS DATE)
    ),
    cte_walking_steps AS
    (
        SELECT
            CAST([timestamp] AS DATE) AS [day],
            SUM(distance) / 1000.0 AS walking_distance,
            SUM(steps) AS walking_steps
        FROM [src].[GarminMonitoring_Monitoring]
        WHERE [timestamp] >= @ProcessStartDate
          AND CAST([timestamp] AS TIME) = '23:59:59'
          AND activity_type = 'walking'
        GROUP BY CAST([timestamp] AS DATE)
    ),
    cte_floors AS
    (
        SELECT
            CAST([timestamp] AS DATE) AS [day],
            ROUND(SUM(ascent) / 3.0, 2) AS floors_up,
            ROUND(SUM(descent) / 3.0, 2) AS floors_down
        FROM [src].[GarminMonitoring_MonitoringClimb]
        WHERE [timestamp] >= @ProcessStartDate
        GROUP BY CAST([timestamp] AS DATE)
    ),
    cte_monitoring_info AS
    (
        SELECT
            CAST([timestamp] AS DATE) AS [day],
            MAX(resting_metabolic_rate) AS resting_metabolic_rate
        FROM [src].[GarminMonitoring_MonitoringInfo]
        WHERE [timestamp] >= @ProcessStartDate
        GROUP BY CAST([timestamp] AS DATE)
    ),
    cte_base_rr AS
    (
        SELECT
            CAST([timestamp] AS DATE) AS [day],
            MAX(rr) AS rr_max,
            MIN(rr) AS rr_min
        FROM [src].[GarminMonitoring_MonitoringRr]
        WHERE [timestamp] >= @ProcessStartDate
        GROUP BY CAST([timestamp] AS DATE)
    ),
    cte_sleeping_rr AS
    (
        SELECT
            slp.[day],
            ROUND(AVG(rr.rr), 2) AS rr_avg_waking
        FROM [src].[Garmin_Sleep] slp
        JOIN [src].[GarminMonitoring_MonitoringRr] rr
            ON rr.[timestamp] >= slp.[start]
           AND rr.[timestamp] <= slp.[end]
        WHERE slp.[day] >= @ProcessStartDate
        GROUP BY slp.[day]
    ),
    cte_sleep AS
    (
        SELECT
            [day],
            DATEDIFF(MINUTE, '00:00:00', total_sleep) AS total_sleep,
            DATEDIFF(MINUTE, '00:00:00', deep_sleep) AS deep_sleep,
            DATEDIFF(MINUTE, '00:00:00', light_sleep) AS light_sleep,
            DATEDIFF(MINUTE, '00:00:00', rem_sleep) AS rem_sleep,
            DATEDIFF(MINUTE, '00:00:00', awake) AS awake,
            score AS sleep_score,
            qualifier,
            LEAD(DATEDIFF(MINUTE, '00:00:00', total_sleep), 1) OVER (ORDER BY [day]) AS next_day_total_sleep,
            LEAD(DATEDIFF(MINUTE, '00:00:00', deep_sleep), 1) OVER (ORDER BY [day]) AS next_day_deep_sleep,
            LEAD(DATEDIFF(MINUTE, '00:00:00', light_sleep), 1) OVER (ORDER BY [day]) AS next_day_light_sleep,
            LEAD(DATEDIFF(MINUTE, '00:00:00', rem_sleep), 1) OVER (ORDER BY [day]) AS next_day_rem_sleep,
            LEAD(DATEDIFF(MINUTE, '00:00:00', awake), 1) OVER (ORDER BY [day]) AS next_day_awake,
            LEAD(score, 1) OVER (ORDER BY [day]) AS next_day_sleep_score,
            LEAD(qualifier, 1) OVER (ORDER BY [day]) AS next_day_qualifier
        FROM [src].[Garmin_Sleep]
        WHERE [day] >= CAST(@ProcessStartDate AS DATE)
    ),
    cte_activities AS
    (
        SELECT
            CAST(start_time AS DATE) AS [day],
            COUNT(sport) AS activity_count,
            SUM(calories) AS activity_calories,
            SUM(distance) AS activity_distance
        FROM [src].[GarminActivities_Activities]
        WHERE start_time >= @ProcessStartDate
        GROUP BY CAST(start_time AS DATE)
    ),
    cte_master_dates AS
    (
        SELECT DISTINCT
            CAST([timestamp] AS DATE) AS [day]
        FROM [src].[GarminMonitoring_MonitoringHr]
        WHERE [timestamp] >= @ProcessStartDate
    )

    INSERT INTO #dailysummary
    SELECT
        md.[day],
        DATENAME(WEEKDAY, md.[day]) AS date_name,
        CASE
            WHEN DATENAME(WEEKDAY, md.[day]) IN ('Saturday', 'Sunday') THEN 1
            ELSE 0
        END AS isweekend_ind,
        htr.min_heart_rate,
        htr.max_heart_rate,
        htr.avg_heart_rate,
        rhr.resting_heart_rate,
        rhr.resting_heart_rate,
        rhr.resting_heart_rate,
        dsm.step_goal,
        COALESCE(wstp.walking_steps, 0),
        COALESCE(act.moderate_activity_time, 0),
        COALESCE(act.vigorous_activity_time, 0),
        ROUND(DATEDIFF(MINUTE, 0, dsm.intensity_time_goal) / 7.0, 2),
        flr.floors_up,
        flr.floors_down,
        dsm.floors_goal,
        slp.total_sleep,
        slp.total_sleep,
        slp.total_sleep,
        slp.deep_sleep,
        slp.light_sleep,
        slp.rem_sleep,
        slp.awake,
        slp.sleep_score,
        slp.qualifier,
        slp.next_day_total_sleep,
        slp.next_day_deep_sleep,
        slp.next_day_light_sleep,
        slp.next_day_rem_sleep,
        slp.next_day_awake,
        slp.next_day_sleep_score,
        slp.next_day_qualifier,
        sts.avg_stress,
        stp.passive_distance_km,
        COALESCE(stp.active_calories, 0) + COALESCE(mi.resting_metabolic_rate, 0),
        mi.resting_metabolic_rate,
        COALESCE(stp.active_calories, 0),
        COALESCE(acts.activity_count, 0),
        COALESCE(acts.activity_calories, 0),
        COALESCE(acts.activity_distance, 0),
        COALESCE(wstp.walking_distance, 0) + COALESCE(acts.activity_distance, 0),
        dsm.hydration_goal,
        dsm.hydration_intake,
        COALESCE(dsm.sweat_loss, 0),
        dsm.spo2_avg,
        dsm.spo2_min,
        slprr.rr_avg_waking,
        brr.rr_max,
        brr.rr_min,
        dsm.bb_charged,
        dsm.bb_max,
        dsm.bb_min,
        dsm.[description]
    FROM cte_master_dates md
    LEFT JOIN cte_rhr rhr ON rhr.[day] = md.[day]
    LEFT JOIN cte_hr htr ON htr.[day] = md.[day]
    LEFT JOIN cte_stress sts ON sts.[day] = md.[day]
    LEFT JOIN cte_activity_time act ON act.[day] = md.[day]
    LEFT JOIN cte_steps stp ON stp.[day] = md.[day]
    LEFT JOIN cte_walking_steps wstp ON wstp.[day] = md.[day]
    LEFT JOIN cte_floors flr ON flr.[day] = md.[day]
    LEFT JOIN cte_sleep slp ON slp.[day] = md.[day]
    LEFT JOIN cte_monitoring_info mi ON mi.[day] = md.[day]
    LEFT JOIN cte_base_rr brr ON brr.[day] = md.[day]
    LEFT JOIN cte_sleeping_rr slprr ON slprr.[day] = md.[day]
    LEFT JOIN cte_activities acts ON acts.[day] = md.[day]
    LEFT JOIN [src].[Garmin_DailySummary] dsm ON dsm.[day] = md.[day];

    MERGE INTO [dbo].[DailySummary] AS target
    USING #dailysummary AS source
        ON target.[day] = source.[day]
    WHEN MATCHED THEN
        UPDATE SET
            target.[date_name] = source.[date_name],
            target.[isweekend_ind] = source.[isweekend_ind],
            target.[hr_min] = source.[hr_min],
            target.[hr_max] = source.[hr_max],
            target.[hr_avg] = source.[hr_avg],
            target.[rhr] = source.[rhr],
            target.[rhr_min] = source.[rhr_min],
            target.[rhr_max] = source.[rhr_max],
            target.[step_goal] = source.[step_goal],
            target.[steps] = source.[steps],
            target.[moderate_activity_time] = source.[moderate_activity_time],
            target.[vigorous_activity_time] = source.[vigorous_activity_time],
            target.[intensity_time_goal] = source.[intensity_time_goal],
            target.[floors_up] = source.[floors_up],
            target.[floors_down] = source.[floors_down],
            target.[floors_goal] = source.[floors_goal],
            target.[total_sleep] = source.[total_sleep],
            target.[sleep_min] = source.[sleep_min],
            target.[sleep_max] = source.[sleep_max],
            target.[deep_sleep] = source.[deep_sleep],
            target.[light_sleep] = source.[light_sleep],
            target.[rem_sleep] = source.[rem_sleep],
            target.[awake] = source.[awake],
            target.[sleep_score] = source.[sleep_score],
            target.[qualifier] = source.[qualifier],
            target.[next_day_total_sleep] = source.[next_day_total_sleep],
            target.[next_day_deep_sleep] = source.[next_day_deep_sleep],
            target.[next_day_light_sleep] = source.[next_day_light_sleep],
            target.[next_day_rem_sleep] = source.[next_day_rem_sleep],
            target.[next_day_awake] = source.[next_day_awake],
            target.[next_day_sleep_score] = source.[next_day_sleep_score],
            target.[next_day_qualifier] = source.[next_day_qualifier],
            target.[stress_avg] = source.[stress_avg],
            target.[passive_distance_km] = source.[passive_distance_km],
            target.[calories_total] = source.[calories_total],
            target.[calories_bmr] = source.[calories_bmr],
            target.[calories_active] = source.[calories_active],
            target.[activities] = source.[activities],
            target.[activities_calories] = source.[activities_calories],
            target.[activities_distance_km] = source.[activities_distance_km],
            target.[total_distance_km] = source.[total_distance_km],
            target.[hydration_goal] = source.[hydration_goal],
            target.[hydration_intake] = source.[hydration_intake],
            target.[sweat_loss] = source.[sweat_loss],
            target.[spo2_avg] = source.[spo2_avg],
            target.[spo2_min] = source.[spo2_min],
            target.[rr_avg_waking] = source.[rr_avg_waking],
            target.[rr_max] = source.[rr_max],
            target.[rr_min] = source.[rr_min],
            target.[bb_charged] = source.[bb_charged],
            target.[bb_max] = source.[bb_max],
            target.[bb_min] = source.[bb_min],
            target.[description] = source.[description]
    WHEN NOT MATCHED THEN
        INSERT
        (
            [day], [date_name], [isweekend_ind],
            [hr_min], [hr_max], [hr_avg],
            [rhr], [rhr_min], [rhr_max],
            [step_goal], [steps],
            [moderate_activity_time], [vigorous_activity_time],
            [intensity_time_goal],
            [floors_up], [floors_down], [floors_goal],
            [total_sleep], [sleep_min], [sleep_max],
            [deep_sleep], [light_sleep], [rem_sleep], [awake],
            [sleep_score], [qualifier],
            [next_day_total_sleep], [next_day_deep_sleep],
            [next_day_light_sleep], [next_day_rem_sleep],
            [next_day_awake], [next_day_sleep_score], [next_day_qualifier],
            [stress_avg], [passive_distance_km],
            [calories_total], [calories_bmr], [calories_active],
            [activities], [activities_calories], [activities_distance_km],
            [total_distance_km],
            [hydration_goal], [hydration_intake], [sweat_loss],
            [spo2_avg], [spo2_min],
            [rr_avg_waking], [rr_max], [rr_min],
            [bb_charged], [bb_max], [bb_min],
            [description]
        )
        VALUES
        (
            source.[day],
            source.[date_name],
            source.[isweekend_ind],
            source.[hr_min],
            source.[hr_max],
            source.[hr_avg],
            source.[rhr],
            source.[rhr_min],
            source.[rhr_max],
            source.[step_goal],
            source.[steps],
            source.[moderate_activity_time],
            source.[vigorous_activity_time],
            source.[intensity_time_goal],
            source.[floors_up],
            source.[floors_down],
            source.[floors_goal],
            source.[total_sleep],
            source.[sleep_min],
            source.[sleep_max],
            source.[deep_sleep],
            source.[light_sleep],
            source.[rem_sleep],
            source.[awake],
            source.[sleep_score],
            source.[qualifier],
            source.[next_day_total_sleep],
            source.[next_day_deep_sleep],
            source.[next_day_light_sleep],
            source.[next_day_rem_sleep],
            source.[next_day_awake],
            source.[next_day_sleep_score],
            source.[next_day_qualifier],
            source.[stress_avg],
            source.[passive_distance_km],
            source.[calories_total],
            source.[calories_bmr],
            source.[calories_active],
            source.[activities],
            source.[activities_calories],
            source.[activities_distance_km],
            source.[total_distance_km],
            source.[hydration_goal],
            source.[hydration_intake],
            source.[sweat_loss],
            source.[spo2_avg],
            source.[spo2_min],
            source.[rr_avg_waking],
            source.[rr_max],
            source.[rr_min],
            source.[bb_charged],
            source.[bb_max],
            source.[bb_min],
            source.[description]
        );

    DROP TABLE #dailysummary;
END

GO

