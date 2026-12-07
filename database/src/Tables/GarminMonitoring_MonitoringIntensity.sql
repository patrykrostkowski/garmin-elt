CREATE TABLE [src].[GarminMonitoring_MonitoringIntensity] (
    [timestamp]              DATETIME2 (7) NULL,
    [moderate_activity_time] TIME (0)      NULL,
    [vigorous_activity_time] TIME (0)      NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminMonitoring_MonitoringIntensity]
    ON [src].[GarminMonitoring_MonitoringIntensity]([timestamp] ASC);


GO

