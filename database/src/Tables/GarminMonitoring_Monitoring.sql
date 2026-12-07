CREATE TABLE [src].[GarminMonitoring_Monitoring] (
    [timestamp]       DATETIME2 (7) NULL,
    [activity_type]   NVARCHAR (17) NULL,
    [intensity]       INT           NULL,
    [duration]        TIME (0)      NULL,
    [distance]        FLOAT (53)    NULL,
    [cum_active_time] TIME (0)      NULL,
    [active_calories] INT           NULL,
    [steps]           INT           NULL,
    [strokes]         INT           NULL,
    [cycles]          FLOAT (53)    NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminMonitoring_Monitoring]
    ON [src].[GarminMonitoring_Monitoring]([timestamp] ASC, [activity_type] ASC);


GO

