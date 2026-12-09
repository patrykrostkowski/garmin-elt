CREATE PROCEDURE [dbo].[p_LogStart] 
	@ProcessType NVARCHAR(100)
	,@LogID INT OUTPUT
AS 
BEGIN

	SET NOCOUNT ON;
	INSERT INTO acc.LogTable (ProcessType, LoadStart, PriorCutOffDate, Status)
	SELECT
		@ProcessType
		,GETDATE() AS LoadStart
		,(SELECT MAX([day]) FROM dbo.DailySummary) AS PriorCutOffDate
		,'Started' AS Status

	SET @LogID = SCOPE_IDENTITY()
END

GO

