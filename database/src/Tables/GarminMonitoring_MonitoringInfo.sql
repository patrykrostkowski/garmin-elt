CREATE TABLE [src].[GarminMonitoring_MonitoringInfo] (
    [timestamp]              DATETIME2 (7) NULL,
    [file_id]                BIGINT        NULL,
    [activity_type]          NVARCHAR (17) NULL,
    [resting_metabolic_rate] INT           NULL,
    [cycles_to_distance]     FLOAT (53)    NULL,
    [cycles_to_calories]     FLOAT (53)    NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminMonitoring_MonitoringInfo]
    ON [src].[GarminMonitoring_MonitoringInfo]([timestamp] ASC, [activity_type] ASC);


GO

