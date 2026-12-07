CREATE TABLE [src].[Garmin_DailySummary] (
    [day]                    DATE            NULL,
    [hr_min]                 DECIMAL (10, 2) NULL,
    [hr_max]                 DECIMAL (10, 2) NULL,
    [rhr]                    DECIMAL (10, 2) NULL,
    [stress_avg]             DECIMAL (10, 2) NULL,
    [step_goal]              DECIMAL (18)    NULL,
    [steps]                  DECIMAL (18)    NULL,
    [moderate_activity_time] TIME (0)        NULL,
    [vigorous_activity_time] TIME (0)        NULL,
    [intensity_time_goal]    TIME (0)        NULL,
    [floors_up]              FLOAT (53)      NULL,
    [floors_down]            FLOAT (53)      NULL,
    [floors_goal]            FLOAT (53)      NULL,
    [distance]               FLOAT (53)      NULL,
    [calories_goal]          DECIMAL (10, 2) NULL,
    [calories_total]         DECIMAL (10, 2) NULL,
    [calories_bmr]           DECIMAL (10, 2) NULL,
    [calories_active]        DECIMAL (10, 2) NULL,
    [calories_consumed]      DECIMAL (10, 2) NULL,
    [hydration_goal]         DECIMAL (10, 2) NULL,
    [hydration_intake]       DECIMAL (10, 2) NULL,
    [sweat_loss]             DECIMAL (10, 2) NULL,
    [spo2_avg]               FLOAT (53)      NULL,
    [spo2_min]               FLOAT (53)      NULL,
    [rr_waking_avg]          FLOAT (53)      NULL,
    [rr_max]                 FLOAT (53)      NULL,
    [rr_min]                 FLOAT (53)      NULL,
    [bb_charged]             DECIMAL (18)    NULL,
    [bb_max]                 DECIMAL (18)    NULL,
    [bb_min]                 DECIMAL (18)    NULL,
    [description]            NVARCHAR (255)  NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_Garmin_DailySummary]
    ON [src].[Garmin_DailySummary]([day] ASC);


GO

