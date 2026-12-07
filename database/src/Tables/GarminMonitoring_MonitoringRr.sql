CREATE TABLE [src].[GarminMonitoring_MonitoringRr] (
    [timestamp] DATETIME2 (7) NULL,
    [rr]        FLOAT (53)    NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminMonitoring_MonitoringRr]
    ON [src].[GarminMonitoring_MonitoringRr]([timestamp] ASC);


GO

