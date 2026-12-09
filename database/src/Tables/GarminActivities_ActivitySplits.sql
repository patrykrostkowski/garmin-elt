CREATE TABLE [src].[GarminActivities_ActivitySplits] (
    [activity_id]      NVARCHAR (255) NOT NULL,
    [split]            INT            NOT NULL,
    [start_time]       DATETIME2 (7)  NULL,
    [stop_time]        DATETIME2 (7)  NULL,
    [start_lat]        FLOAT (53)     NULL,
    [start_long]       FLOAT (53)     NULL,
    [stop_lat]         FLOAT (53)     NULL,
    [stop_long]        FLOAT (53)     NULL,
    [avg_power]        INT            NULL,
    [max_power]        INT            NULL,
    [normalized_power] INT            NULL,
    [max_temperature]  FLOAT (53)     NULL,
    [distance]         FLOAT (53)     NULL,
    [max_speed]        FLOAT (53)     NULL,
    [ascent]           FLOAT (53)     NULL,
    [descent]          FLOAT (53)     NULL,
    [avg_cadence]      FLOAT (53)     NULL,
    [max_cadence]      INT            NULL,
    [min_temperature]  FLOAT (53)     NULL,
    [avg_temperature]  FLOAT (53)     NULL,
    [elapsed_time]     TIME (0)       NULL,
    [moving_time]      TIME (0)       NULL,
    [avg_speed]        FLOAT (53)     NULL,
    [calories]         INT            NULL,
    [avg_hr]           INT            NULL,
    [max_hr]           INT            NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminActivities_ActivitySplits]
    ON [src].[GarminActivities_ActivitySplits]([activity_id] ASC, [split] ASC);


GO

