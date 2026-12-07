CREATE TABLE [src].[Garmin_Files] (
    [id]            NVARCHAR (255) NULL,
    [name]          NVARCHAR (255) NULL,
    [type]          NVARCHAR (28)  NULL,
    [serial_number] BIGINT         NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_Garmin_Files]
    ON [src].[Garmin_Files]([id] ASC);


GO

