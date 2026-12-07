CREATE TABLE [src].[GarminActivities_ClimbingActivities] (
    [total_routes] INT            NULL,
    [activity_id]  NVARCHAR (255) NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminActivities_ClimbingActivities]
    ON [src].[GarminActivities_ClimbingActivities]([activity_id] ASC);


GO

