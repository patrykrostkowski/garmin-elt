CREATE TABLE [src].[GarminHRV_Value] (
    [timestamp] DATETIME2 (7) NOT NULL,
    [hrv_value] INT           NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminHRV_Value]
    ON [src].[GarminHRV_Value]([timestamp] ASC);


GO

