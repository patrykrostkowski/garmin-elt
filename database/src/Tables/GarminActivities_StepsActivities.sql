CREATE TABLE [src].[GarminActivities_StepsActivities] (
    [steps]                        INT            NULL,
    [avg_pace]                     TIME (0)       NULL,
    [avg_moving_pace]              TIME (0)       NULL,
    [max_pace]                     TIME (0)       NULL,
    [avg_steps_per_min]            INT            NULL,
    [max_steps_per_min]            INT            NULL,
    [avg_step_length]              FLOAT (53)     NULL,
    [avg_vertical_ratio]           FLOAT (53)     NULL,
    [avg_vertical_oscillation]     FLOAT (53)     NULL,
    [avg_gct_balance]              FLOAT (53)     NULL,
    [avg_ground_contact_time]      TIME (0)       NULL,
    [avg_stance_time_percent]      FLOAT (53)     NULL,
    [vo2_max]                      FLOAT (53)     NULL,
    [lactate_threshold_heart_rate] FLOAT (53)     NULL,
    [lactate_threshold_speed]      FLOAT (53)     NULL,
    [activity_id]                  NVARCHAR (255) NOT NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminActivities_StepsActivities]
    ON [src].[GarminActivities_StepsActivities]([activity_id] ASC);


GO

