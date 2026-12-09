CREATE TABLE [src].[GarminActivities_ActivitiesDevices] (
    [activity_id]          NVARCHAR (255) NOT NULL,
    [device_serial_number] BIGINT         NOT NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminActivities_ActivitiesDevices]
    ON [src].[GarminActivities_ActivitiesDevices]([activity_id] ASC, [device_serial_number] ASC);


GO

