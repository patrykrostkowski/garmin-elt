CREATE PROCEDURE [dbo].[p_LogEnd]
	@LogID INT
	,@Status NVARCHAR(50) = 'Completed'
	,@ErrorMessage NVARCHAR(MAX)
	,@CutOffDate DATE
AS 
BEGIN
	SET NOCOUNT ON;

	IF @ErrorMessage IS NOT NULL
	SET @Status = 'Error';

	UPDATE acc.LogTable
	SET 
		LoadEnd = GETDATE()
		,Status = @Status
		,ErrorMessage = @ErrorMessage
		,CutOffDate = COALESCE(@CutOffDAte, CutOffDAte)
	WHERE LogID = @LogID;

END

GO

