CREATE TABLE [src].[GarminActivities_PaddleActivities] (
    [strokes]             INT            NULL,
    [avg_stroke_distance] FLOAT (53)     NULL,
    [activity_id]         NVARCHAR (255) NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminActivities_PaddleActivities]
    ON [src].[GarminActivities_PaddleActivities]([activity_id] ASC);


GO

