CREATE TABLE [dbo].[DailySummary] (
    [day]                    DATE            NULL,
    [date_name]              NVARCHAR (30)   NULL,
    [isweekend_ind]          INT             NOT NULL,
    [hr_min]                 INT             NULL,
    [hr_max]                 INT             NULL,
    [hr_avg]                 INT             NULL,
    [rhr]                    INT             NULL,
    [rhr_min]                INT             NULL,
    [rhr_max]                INT             NULL,
    [step_goal]              INT             NULL,
    [steps]                  INT             NULL,
    [moderate_activity_time] INT             NULL,
    [vigorous_activity_time] INT             NULL,
    [intensity_time_goal]    DECIMAL (14, 6) NULL,
    [floors_up]              FLOAT (53)      NULL,
    [floors_down]            FLOAT (53)      NULL,
    [floors_goal]            FLOAT (53)      NULL,
    [total_sleep]            INT             NULL,
    [sleep_min]              INT             NULL,
    [sleep_max]              INT             NULL,
    [deep_sleep]             INT             NULL,
    [light_sleep]            INT             NULL,
    [rem_sleep]              INT             NULL,
    [awake]                  INT             NULL,
    [sleep_score]            INT             NULL,
    [qualifier]              NVARCHAR (255)  NULL,
    [next_day_total_sleep]   INT             NULL,
    [next_day_deep_sleep]    INT             NULL,
    [next_day_light_sleep]   INT             NULL,
    [next_day_rem_sleep]     INT             NULL,
    [next_day_awake]         INT             NULL,
    [next_day_sleep_score]   INT             NULL,
    [next_day_qualifier]     NVARCHAR (255)  NULL,
    [stress_avg]             INT             NULL,
    [passive_distance_km]    FLOAT (53)      NULL,
    [calories_goal]          INT             NULL,
    [calories_total]         INT             NULL,
    [calories_bmr]           INT             NULL,
    [calories_active]        INT             NULL,
    [calories_consumed]      INT             NULL,
    [activities]             INT             NULL,
    [activities_calories]    INT             NULL,
    [activities_distance_km] FLOAT (53)      NULL,
    [total_distance_km]      FLOAT (53)      NULL,
    [hydration_goal]         INT             NULL,
    [hydration_intake]       INT             NULL,
    [sweat_loss]             INT             NULL,
    [spo2_avg]               FLOAT (53)      NULL,
    [spo2_min]               FLOAT (53)      NULL,
    [rr_avg_waking]          FLOAT (53)      NULL,
    [rr_max]                 FLOAT (53)      NULL,
    [rr_min]                 FLOAT (53)      NULL,
    [bb_charged]             INT             NULL,
    [bb_max]                 INT             NULL,
    [bb_min]                 INT             NULL,
    [description]            NVARCHAR (255)  NULL
);


GO

CREATE CLUSTERED INDEX [IX_DailySummary_day]
    ON [dbo].[DailySummary]([day] ASC);


GO

