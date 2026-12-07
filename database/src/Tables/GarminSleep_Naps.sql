CREATE TABLE [src].[GarminSleep_Naps] (
    [day]      DATE           NOT NULL,
    [start]    DATETIME2 (7)  NULL,
    [end]      DATETIME2 (7)  NULL,
    [duration] TIME (0)       NULL,
    [feedback] NVARCHAR (100) NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminSleep_Naps]
    ON [src].[GarminSleep_Naps]([day] ASC);


GO

