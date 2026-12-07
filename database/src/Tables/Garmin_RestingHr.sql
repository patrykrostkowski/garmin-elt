CREATE TABLE [src].[Garmin_RestingHr] (
    [day]                DATE       NULL,
    [resting_heart_rate] FLOAT (53) NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_Garmin_RestingHr]
    ON [src].[Garmin_RestingHr]([day] ASC);


GO

