CREATE TABLE [src].[GarminHRV_StatusSummary] (
    [day]                    DATETIME2 (7) NOT NULL,
    [weekly_average]         FLOAT (53)    NULL,
    [last_night]             FLOAT (53)    NULL,
    [last_night_average]     FLOAT (53)    NULL,
    [baseline_high]          FLOAT (53)    NULL,
    [baseline_low]           FLOAT (53)    NULL,
    [baseline_balanced_high] FLOAT (53)    NULL,
    [baseline_balanced_low]  FLOAT (53)    NULL,
    [hrv_status]             NVARCHAR (50) NULL,
    [reading_count]          INT           NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminHRV_StatusSummary]
    ON [src].[GarminHRV_StatusSummary]([day] ASC);


GO

