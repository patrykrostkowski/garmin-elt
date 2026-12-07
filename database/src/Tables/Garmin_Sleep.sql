CREATE TABLE [src].[Garmin_Sleep] (
    [day]         DATE           NULL,
    [start]       DATETIME2 (7)  NULL,
    [end]         DATETIME2 (7)  NULL,
    [total_sleep] TIME (0)       NULL,
    [deep_sleep]  TIME (0)       NULL,
    [light_sleep] TIME (0)       NULL,
    [rem_sleep]   TIME (0)       NULL,
    [awake]       TIME (0)       NULL,
    [avg_spo2]    FLOAT (53)     NULL,
    [avg_rr]      FLOAT (53)     NULL,
    [avg_stress]  FLOAT (53)     NULL,
    [score]       INT            NULL,
    [qualifier]   NVARCHAR (255) NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_Garmin_Sleep]
    ON [src].[Garmin_Sleep]([day] ASC);


GO

