CREATE TABLE [src].[GarminSummary_IntensityHr] (
    [timestamp]  DATETIME2 (7) NULL,
    [intensity]  INT           NULL,
    [heart_rate] INT           NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminSummary_IntensityHr]
    ON [src].[GarminSummary_IntensityHr]([timestamp] ASC);


GO

