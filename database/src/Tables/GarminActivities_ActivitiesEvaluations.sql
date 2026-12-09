CREATE TABLE [src].[GarminActivities_ActivitiesEvaluations] (
    [activity_id]      NVARCHAR (255) NOT NULL,
    [self_eval_feel]   NVARCHAR (255) NULL,
    [self_eval_effort] NVARCHAR (255) NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminActivities_ActivitiesEvaluations]
    ON [src].[GarminActivities_ActivitiesEvaluations]([activity_id] ASC);


GO

