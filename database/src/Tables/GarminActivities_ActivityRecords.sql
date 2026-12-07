CREATE TABLE [src].[GarminActivities_ActivityRecords] (
    [activity_id]   NVARCHAR (255) NULL,
    [record]        INT            NULL,
    [timestamp]     DATETIME2 (7)  NULL,
    [position_lat]  FLOAT (53)     NULL,
    [position_long] FLOAT (53)     NULL,
    [distance]      FLOAT (53)     NULL,
    [cadence]       INT            NULL,
    [altitude]      FLOAT (53)     NULL,
    [hr]            INT            NULL,
    [rr]            FLOAT (53)     NULL,
    [speed]         FLOAT (53)     NULL,
    [temperature]   FLOAT (53)     NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminActivities_ActivityRecords]
    ON [src].[GarminActivities_ActivityRecords]([activity_id] ASC, [record] ASC);


GO

