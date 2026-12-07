CREATE TABLE [src].[GarminMonitoring_MonitoringSpo2] (
    [timestamp]          DATETIME2 (7) NOT NULL,
    [reading_spo2]       FLOAT (53)    NULL,
    [reading_confidence] INT           NULL,
    [measurement_type]   NVARCHAR (50) NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminMonitoring_MonitoringSpo2]
    ON [src].[GarminMonitoring_MonitoringSpo2]([timestamp] ASC);


GO

