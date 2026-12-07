CREATE TABLE [src].[GarminMonitoring_MonitoringHRVStatus] (
    [timestamp]          DATETIME2 (7) NULL,
    [weekly_average]     FLOAT (53)    NULL,
    [last_night]         FLOAT (53)    NULL,
    [last_night_average] FLOAT (53)    NULL,
    [baseline_low]       FLOAT (53)    NULL,
    [baseline_high]      FLOAT (53)    NULL,
    [status]             INT           NULL,
    [reading_count]      INT           NULL
);


GO

CREATE CLUSTERED INDEX [UCX_GarminMonitoring_MonitoringHRVStatus]
    ON [src].[GarminMonitoring_MonitoringHRVStatus]([timestamp] ASC);


GO

