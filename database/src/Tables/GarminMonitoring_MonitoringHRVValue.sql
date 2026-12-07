CREATE TABLE [src].[GarminMonitoring_MonitoringHRVValue] (
    [timestamp] DATETIME2 (7) NULL,
    [hrv]       FLOAT (53)    NOT NULL
);


GO

CREATE CLUSTERED INDEX [UCX_GarminMonitoring_MonitoringHRVValue]
    ON [src].[GarminMonitoring_MonitoringHRVValue]([timestamp] ASC);


GO

