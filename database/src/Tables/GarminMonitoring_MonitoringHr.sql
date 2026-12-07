CREATE TABLE [src].[GarminMonitoring_MonitoringHr] (
    [timestamp]  DATETIME2 (7) NULL,
    [heart_rate] INT           NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminMonitoring_MonitoringHr]
    ON [src].[GarminMonitoring_MonitoringHr]([timestamp] ASC);


GO

