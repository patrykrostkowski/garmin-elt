CREATE TABLE [src].[Garmin_Stress] (
    [timestamp] DATETIME2 (7) NULL,
    [stress]    INT           NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_Garmin_Stress]
    ON [src].[Garmin_Stress]([timestamp] ASC);


GO

