CREATE TABLE [src].[GarminSummary_MonthsSummary] (
    [first_day]              DATE       NOT NULL,
    [hr_avg]                 FLOAT (53) NULL,
    [hr_min]                 FLOAT (53) NULL,
    [hr_max]                 FLOAT (53) NULL,
    [rhr_avg]                FLOAT (53) NULL,
    [rhr_min]                FLOAT (53) NULL,
    [rhr_max]                FLOAT (53) NULL,
    [inactive_hr_avg]        FLOAT (53) NULL,
    [inactive_hr_min]        FLOAT (53) NULL,
    [inactive_hr_max]        FLOAT (53) NULL,
    [hrv_avg]                FLOAT (53) NULL,
    [hrv_min]                FLOAT (53) NULL,
    [hrv_max]                FLOAT (53) NULL,
    [weight_avg]             FLOAT (53) NULL,
    [weight_min]             FLOAT (53) NULL,
    [weight_max]             FLOAT (53) NULL,
    [intensity_time]         TIME (0)   NULL,
    [moderate_activity_time] TIME (0)   NULL,
    [vigorous_activity_time] TIME (0)   NULL,
    [intensity_time_goal]    TIME (0)   NULL,
    [steps]                  INT        NULL,
    [steps_goal]             INT        NULL,
    [floors]                 FLOAT (53) NULL,
    [floors_goal]            FLOAT (53) NULL,
    [sleep_avg]              TIME (0)   NULL,
    [sleep_min]              TIME (0)   NULL,
    [sleep_max]              TIME (0)   NULL,
    [rem_sleep_avg]          TIME (0)   NULL,
    [rem_sleep_min]          TIME (0)   NULL,
    [rem_sleep_max]          TIME (0)   NULL,
    [sleep_score_avg]        INT        NULL,
    [sleep_score_min]        INT        NULL,
    [sleep_score_max]        INT        NULL,
    [stress_avg]             FLOAT (53) NULL,
    [calories_avg]           INT        NULL,
    [calories_bmr_avg]       INT        NULL,
    [calories_active_avg]    INT        NULL,
    [calories_goal]          INT        NULL,
    [calories_consumed_avg]  INT        NULL,
    [activities]             INT        NULL,
    [activities_calories]    INT        NULL,
    [activities_distance]    FLOAT (53) NULL,
    [hydration_goal]         INT        NULL,
    [hydration_avg]          INT        NULL,
    [hydration_intake]       INT        NULL,
    [sweat_loss_avg]         INT        NULL,
    [sweat_loss]             INT        NULL,
    [spo2_avg]               FLOAT (53) NULL,
    [spo2_min]               FLOAT (53) NULL,
    [rr_waking_avg]          FLOAT (53) NULL,
    [rr_max]                 FLOAT (53) NULL,
    [rr_min]                 FLOAT (53) NULL,
    [bb_max]                 INT        NULL,
    [bb_min]                 INT        NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminSummary_MonthsSummary]
    ON [src].[GarminSummary_MonthsSummary]([first_day] ASC);


GO

