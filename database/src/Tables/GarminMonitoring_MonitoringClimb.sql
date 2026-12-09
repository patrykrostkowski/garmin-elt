CREATE TABLE [src].[GarminMonitoring_MonitoringClimb] (
    [timestamp]   DATETIME2 (7) NULL,
    [ascent]      FLOAT (53)    NULL,
    [descent]     FLOAT (53)    NULL,
    [cum_ascent]  FLOAT (53)    NULL,
    [cum_descent] FLOAT (53)    NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminMonitoring_MonitoringClimb]
    ON [src].[GarminMonitoring_MonitoringClimb]([timestamp] ASC);


GO

