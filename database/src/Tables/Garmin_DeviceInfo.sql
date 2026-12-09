CREATE TABLE [src].[Garmin_DeviceInfo] (
    [timestamp]          DATETIME2 (7)  NOT NULL,
    [file_id]            NVARCHAR (255) NULL,
    [serial_number]      BIGINT         NOT NULL,
    [software_version]   NVARCHAR (50)  NULL,
    [cum_operating_time] TIME (0)       NULL,
    [battery_status]     NVARCHAR (50)  NULL,
    [battery_voltage]    FLOAT (53)     NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_Garmin_DeviceInfo]
    ON [src].[Garmin_DeviceInfo]([timestamp] ASC, [serial_number] ASC);


GO

