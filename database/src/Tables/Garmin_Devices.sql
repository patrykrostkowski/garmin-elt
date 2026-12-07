CREATE TABLE [src].[Garmin_Devices] (
    [serial_number]    BIGINT         NOT NULL,
    [timestamp]        DATETIME2 (7)  NULL,
    [device_type]      NVARCHAR (100) NULL,
    [manufacturer]     NVARCHAR (100) NULL,
    [product]          NVARCHAR (255) NULL,
    [hardware_version] NVARCHAR (100) NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_Garmin_Devices]
    ON [src].[Garmin_Devices]([serial_number] ASC);


GO

