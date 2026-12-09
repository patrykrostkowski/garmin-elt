CREATE TABLE [src].[Garmin_SleepEvents] (
    [timestamp] DATETIME2 (7)  NULL,
    [event]     NVARCHAR (255) NULL,
    [duration]  TIME (0)       NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_Garmin_SleepEvents]
    ON [src].[Garmin_SleepEvents]([timestamp] ASC);


GO

