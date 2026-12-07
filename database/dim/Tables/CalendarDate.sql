CREATE TABLE [dim].[CalendarDate] (
    [Date]          DATE         NOT NULL,
    [Year]          INT          NOT NULL,
    [Month]         INT          NOT NULL,
    [MonthName]     VARCHAR (20) NOT NULL,
    [Day]           INT          NOT NULL,
    [DayOfWeek]     INT          NOT NULL,
    [DayOfWeekName] VARCHAR (20) NOT NULL,
    [IsoWeekNumber] INT          NOT NULL,
    [IsWeekend]     BIT          NOT NULL,
    CONSTRAINT [PK_dim_Date] PRIMARY KEY CLUSTERED ([Date] ASC)
);


GO

