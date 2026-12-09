CREATE TABLE [src].[GarminActivities_Activities] (
    [activity_id]               NVARCHAR (255) NOT NULL,
    [name]                      NVARCHAR (255) NULL,
    [description]               NVARCHAR (255) NULL,
    [type]                      NVARCHAR (255) NULL,
    [laps]                      INT            NULL,
    [sport]                     NVARCHAR (255) NULL,
    [sub_sport]                 NVARCHAR (255) NULL,
    [training_load]             FLOAT (53)     NULL,
    [training_effect]           FLOAT (53)     NULL,
    [anaerobic_training_effect] FLOAT (53)     NULL,
    [primary_benefit]           NVARCHAR (50)  NULL,
    [moving_time]               TIME (0)       NULL,
    [cycles]                    FLOAT (53)     NULL,
    [est_sweat_loss]            INT            NULL,
    [avg_rr]                    FLOAT (53)     NULL,
    [max_rr]                    FLOAT (53)     NULL,
    [hr_calc_type]              NVARCHAR (50)  NULL,
    [hrz_1_hr]                  INT            NULL,
    [hrz_2_hr]                  INT            NULL,
    [hrz_3_hr]                  INT            NULL,
    [hrz_4_hr]                  INT            NULL,
    [hrz_5_hr]                  INT            NULL,
    [hrz_1_time]                TIME (0)       NULL,
    [hrz_2_time]                TIME (0)       NULL,
    [hrz_3_time]                TIME (0)       NULL,
    [hrz_4_time]                TIME (0)       NULL,
    [hrz_5_time]                TIME (0)       NULL,
    [start_time]                DATETIME2 (7)  NULL,
    [stop_time]                 DATETIME2 (7)  NULL,
    [start_lat]                 FLOAT (53)     NULL,
    [start_long]                FLOAT (53)     NULL,
    [stop_lat]                  FLOAT (53)     NULL,
    [stop_long]                 FLOAT (53)     NULL,
    [avg_power]                 INT            NULL,
    [max_power]                 INT            NULL,
    [normalized_power]          INT            NULL,
    [max_temperature]           FLOAT (53)     NULL,
    [distance]                  FLOAT (53)     NULL,
    [max_speed]                 FLOAT (53)     NULL,
    [ascent]                    FLOAT (53)     NULL,
    [descent]                   FLOAT (53)     NULL,
    [avg_cadence]               INT            NULL,
    [max_cadence]               INT            NULL,
    [min_temperature]           FLOAT (53)     NULL,
    [avg_temperature]           FLOAT (53)     NULL,
    [elapsed_time]              TIME (0)       NULL,
    [avg_speed]                 FLOAT (53)     NULL,
    [calories]                  INT            NULL,
    [avg_hr]                    INT            NULL,
    [max_hr]                    INT            NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminActivities_Activities]
    ON [src].[GarminActivities_Activities]([activity_id] ASC);


GO

