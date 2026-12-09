CREATE TABLE [src].[Garmin_HRV] (
    [day]                  DATETIME2 (7)  NULL,
    [weekly_avg]           INT            NULL,
    [last_night_avg]       INT            NULL,
    [last_night_5min_high] INT            NULL,
    [baseline_low]         INT            NULL,
    [baseline_upper]       INT            NULL,
    [status]               NVARCHAR (100) NULL
);


GO

CREATE CLUSTERED INDEX [UCX_Garmin_HRV]
    ON [src].[Garmin_HRV]([day] ASC);


GO

