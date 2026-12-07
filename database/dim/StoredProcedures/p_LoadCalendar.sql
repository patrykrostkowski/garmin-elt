CREATE PROCEDURE [dim].[p_LoadCalendar] 
    @StartDate DATE  = '2019-01-01'
    ,@EndDate DATE   = '2039-12-31'
AS

BEGIN
    
    SET NOCOUNT ON;

    --IF EXISTS (SELECT 1 FROM [dim].[CalendarDate])
    --    BEGIN 
    --        --RAISERROR('Table is already populated. Truncate table manually to reload.', 16, 1)
    --        TRUNCATE TABLE [dim].[CalendarDate]
    --    RETURN;
    --    END;
    TRUNCATE TABLE [dim].[CalendarDate];

    WITH n1 (n) AS (SELECT 1 UNION ALL SELECT 1),
         n2 (n) AS (SELECT 1 FROM n1 AS X, n1 AS Y),
         n3 (n) AS (SELECT 1 FROM n2 AS X, n2 AS Y),
         n4 (n) AS (SELECT 1 FROM n3 AS X, n3 AS Y),
         n5 (n) AS (SELECT 1 FROM n4 AS X, n4 AS Y),
         Numbers (n) AS (SELECT ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) FROM n5)
    INSERT INTO [dim].[CalendarDate]
    SELECT 
        [Date] = DATEADD(DAY, n - 1, @StartDate),
        [Year] = YEAR(DATEADD(DAY, n - 1, @StartDate)),
        [Month] = MONTH(DATEADD(DAY, n - 1, @StartDate)),
        [MonthName] = DATENAME(MONTH, DATEADD(DAY, n - 1, @StartDate)),
        [Day] = DAY(DATEADD(DAY, n - 1, @StartDate)),
        [DayOfWeek] = DATEPART(WEEKDAY, DATEADD(DAY, n - 1, @StartDate)),
        [DayOfWeekName] = DATENAME(WEEKDAY, DATEADD(DAY, n - 1, @StartDate)),
        [IsoWeekNumber] = DATEPART(ISO_WEEK, DATEADD(DAY, n - 1, @StartDate)),
        [IsWeekend] = CASE WHEN DATEPART(WEEKDAY, DATEADD(DAY, n - 1, @StartDate)) IN (1, 7) THEN 1 ELSE 0 END -- Assuming Sunday=1, Saturday=7
    FROM Numbers
    WHERE DATEADD(DAY, n - 1, @StartDate) <= @EndDate

END

GO

