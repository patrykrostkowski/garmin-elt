CREATE TABLE [src].[Garmin_Weight] (
    [day]    DATE       NULL,
    [weight] FLOAT (53) NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_Garmin_Weight]
    ON [src].[Garmin_Weight]([day] ASC);


GO

