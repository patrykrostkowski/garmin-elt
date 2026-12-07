CREATE TABLE [src].[GarminMonitoring_MonitoringPulseOx] (
    [timestamp] DATETIME2 (7) NULL,
    [pulse_ox]  FLOAT (53)    NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminMonitoring_MonitoringPulseOx]
    ON [src].[GarminMonitoring_MonitoringPulseOx]([timestamp] ASC);


GO

