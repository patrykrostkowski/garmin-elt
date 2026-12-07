CREATE PROCEDURE [dbo].[p_MergeMonthlySummary] 
    @CutOffDate DATE 
AS  
BEGIN
    SET NOCOUNT ON;

    -- Apply safety buffer (-2 days) for late arriving data (e.g., if today is May 2nd, 
    -- late April data will push the @SafeDate back to April, ensuring April is re-merged)
    DECLARE @SafeDate DATE = DATEADD(day, -2, @CutOffDate);
    
    -- Snap to the first day of that evaluated month
    DECLARE @ProcessDate DATE = DATEFROMPARTS(YEAR(@SafeDate), MONTH(@SafeDate), 1);

    WITH cte_monthly AS (
        SELECT 
             -- strict 1st day of the month, regardless of missing data rows
             DATEFROMPARTS(c.[Year], c.[Month], 1) AS [first_day_of_month]
            ,c.[Year] AS [year]
            ,MIN([hr_min]) AS [hr_min]
            ,MAX([hr_max]) AS [hr_max]
            ,AVG([hr_avg]) AS [hr_avg]
            ,AVG([rhr]) AS [rhr]
            ,MIN([rhr_min]) AS [rhr_min]
            ,MAX([rhr_max]) AS [rhr_max]
            ,SUM([step_goal]) AS [step_goal]
            ,SUM([steps]) AS [steps]
            ,SUM([moderate_activity_time]) AS [moderate_activity_time]
            ,SUM([vigorous_activity_time]) AS [vigorous_activity_time]
            ,SUM([intensity_time_goal]) AS [intensity_time_goal]
            ,SUM([floors_up]) AS [floors_up]
            ,SUM([floors_down]) AS [floors_down]
            ,SUM([floors_goal]) AS [floors_goal]
            ,AVG([total_sleep]) AS [total_sleep_avg]
            ,MIN([sleep_min]) AS [sleep_min]
            ,MAX([sleep_max]) AS [sleep_max]
            ,AVG([deep_sleep]) AS [deep_sleep_avg]
            ,AVG([light_sleep]) AS [light_sleep_avg]
            ,AVG([rem_sleep]) AS [rem_sleep_avg]
            ,AVG([awake]) AS [awake_avg]
            ,AVG([stress_avg]) AS [stress_avg]
            ,SUM([passive_distance_km]) AS [passive_distance_km]
            ,SUM([calories_total]) AS [calories_total]
            ,SUM([calories_bmr]) AS [calories_bmr]
            ,SUM([calories_active]) AS [calories_active]
            ,SUM([activities]) AS [activities]
            ,SUM([activities_calories]) AS [activities_calories]
            ,SUM([activities_distance_km]) AS [activities_distance_km]
            ,SUM([total_distance_km]) AS [total_distance_km] 
            ,SUM([sweat_loss]) AS [sweat_loss]
            ,AVG([spo2_avg]) AS [spo2_avg]
            ,MIN([spo2_min]) AS [spo2_min]
            ,AVG([rr_avg_waking]) AS [rr_avg_waking]
            ,MAX([rr_max]) AS [rr_max]
            ,MIN([rr_min]) AS [rr_min]
            ,AVG([bb_charged]) AS [bb_charged]
            ,MAX([bb_max]) AS [bb_max]
            ,MIN([bb_min]) AS [bb_min]
        FROM [dbo].[DailySummary] d
        JOIN [dim].[CalendarDate] c ON d.[day] = c.[Date]
        WHERE d.[day] >= @ProcessDate
        GROUP BY c.[Year], c.[Month]
    )
    MERGE INTO [dbo].[MonthlySummary] AS Target
    USING cte_monthly AS Source
    ON Target.[first_day_of_month] = Source.[first_day_of_month]  
    WHEN MATCHED THEN
        UPDATE SET
            Target.year = Source.year,
            Target.hr_min = Source.hr_min,
            Target.hr_max = Source.hr_max,
            Target.hr_avg = Source.hr_avg,
            Target.rhr = Source.rhr,
            Target.rhr_min = Source.rhr_min,
            Target.rhr_max = Source.rhr_max,
            Target.step_goal = Source.step_goal,
            Target.steps = Source.steps,
            Target.moderate_activity_time = Source.moderate_activity_time,
            Target.vigorous_activity_time = Source.vigorous_activity_time,
            Target.intensity_time_goal = Source.intensity_time_goal,
            Target.floors_up = Source.floors_up,
            Target.floors_down = Source.floors_down,
            Target.floors_goal = Source.floors_goal,
            Target.total_sleep_avg = Source.total_sleep_avg,
            Target.sleep_min = Source.sleep_min,
            Target.sleep_max = Source.sleep_max,
            Target.deep_sleep_avg = Source.deep_sleep_avg,
            Target.light_sleep_avg = Source.light_sleep_avg,
            Target.rem_sleep_avg = Source.rem_sleep_avg,
            Target.awake_avg = Source.awake_avg,
            Target.stress_avg = Source.stress_avg,
            Target.passive_distance_km = Source.passive_distance_km,
            Target.calories_total = Source.calories_total,
            Target.calories_bmr = Source.calories_bmr,
            Target.calories_active = Source.calories_active,
            Target.activities = Source.activities,
            Target.activities_calories = Source.activities_calories,
            Target.activities_distance_km = Source.activities_distance_km,
            Target.total_distance_km = Source.total_distance_km,
            Target.sweat_loss = Source.sweat_loss,
            Target.spo2_avg = Source.spo2_avg,
            Target.spo2_min = Source.spo2_min,
            Target.rr_avg_waking = Source.rr_avg_waking,
            Target.rr_max = Source.rr_max,
            Target.rr_min = Source.rr_min,
            Target.bb_charged = Source.bb_charged,
            Target.bb_max = Source.bb_max,
            Target.bb_min = Source.bb_min
    WHEN NOT MATCHED THEN
        INSERT (first_day_of_month, year, hr_min, hr_max, hr_avg, rhr, rhr_min, rhr_max, step_goal, steps,
                moderate_activity_time, vigorous_activity_time, intensity_time_goal, floors_up, floors_down, floors_goal,
                total_sleep_avg, sleep_min, sleep_max, deep_sleep_avg, light_sleep_avg, rem_sleep_avg, awake_avg,
                stress_avg, passive_distance_km, calories_total, calories_bmr, calories_active, activities, activities_calories,
                activities_distance_km, total_distance_km, sweat_loss, spo2_avg, spo2_min, rr_avg_waking, rr_max,
                rr_min, bb_charged, bb_max, bb_min)
        VALUES (Source.first_day_of_month, Source.year, Source.hr_min, Source.hr_max, Source.hr_avg,
                Source.rhr, Source.rhr_min, Source.rhr_max, Source.step_goal, Source.steps, Source.moderate_activity_time,
                Source.vigorous_activity_time, Source.intensity_time_goal, Source.floors_up, Source.floors_down,
                Source.floors_goal, Source.total_sleep_avg, Source.sleep_min, Source.sleep_max, Source.deep_sleep_avg,
                Source.light_sleep_avg, Source.rem_sleep_avg, Source.awake_avg, Source.stress_avg, Source.passive_distance_km,
                Source.calories_total, Source.calories_bmr, Source.calories_active, Source.activities,
                Source.activities_calories, Source.activities_distance_km, Source.total_distance_km, Source.sweat_loss,
                Source.spo2_avg, Source.spo2_min, Source.rr_avg_waking, Source.rr_max, Source.rr_min, Source.bb_charged,
                Source.bb_max, Source.bb_min);
END

GO

