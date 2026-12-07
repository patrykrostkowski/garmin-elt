CREATE TABLE [src].[GarminActivities_CycleActivities] (
    [strokes]     INT            NULL,
    [vo2_max]     FLOAT (53)     NULL,
    [activity_id] NVARCHAR (255) NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminActivities_CycleActivities]
    ON [src].[GarminActivities_CycleActivities]([activity_id] ASC);


GO

