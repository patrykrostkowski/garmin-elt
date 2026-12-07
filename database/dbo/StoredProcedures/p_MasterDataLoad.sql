
CREATE PROCEDURE [dbo].[p_MasterDataLoad]
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON; -- Guarantees immediate abort (Fail-Fast) and marks the transaction as doomed

    DECLARE @LogID INT;
    DECLARE @ProcessType NVARCHAR(100) = 'ELT Master Load';
    DECLARE @StartCutOffDate DATE;
    DECLARE @EndCutOffDate DATE;
    DECLARE @ErrorMessage NVARCHAR(MAX);

    -- 1. Determine the starting point
    SELECT @StartCutOffDate = COALESCE(MAX(CutOffDate), '1900-01-01') 
    FROM [acc].[LogTable] 
    WHERE Status = 'Completed';

    -- 2. Log Start
    EXEC [dbo].[p_LogStart] 
        @ProcessType = @ProcessType,
        @LogID = @LogID OUTPUT;

    PRINT 'Starting Core ELT Process. CutOffDate: ' + CAST(@StartCutOffDate AS VARCHAR(10));

    BEGIN TRY
        BEGIN TRANSACTION;

        -- 3. Load stg -> src
        PRINT '  -> Executing: p_MergeSrcTables';
        EXEC [dbo].[p_MergeSrcTables];

        -- 4. Analytical aggregations
        PRINT '  -> Executing: Aggregations';
        EXEC [dbo].[p_MergeDailySummary] @CutOffDate = @StartCutOffDate;
        EXEC [dbo].[p_MergeWeeklySummary] @CutOffDate = @StartCutOffDate;
        EXEC [dbo].[p_MergeMonthlySummary] @CutOffDate = @StartCutOffDate;
        EXEC [dbo].[p_MergeYearlySummary] @CutOffDate = @StartCutOffDate;

        -- 5. Retrieve the new cut-off date after successful recalculation
        SELECT @EndCutOffDate = MAX([day]) 
        FROM [dbo].[DailySummary];

        -- Finalize the data changes
        COMMIT TRANSACTION;

        -- 6. Log End - Success (outside the main transaction)
        EXEC [dbo].[p_LogEnd] 
            @LogID = @LogID, 
            @Status = 'Completed', 
            @ErrorMessage = NULL, 
            @CutOffDate = @EndCutOffDate;

        PRINT 'ELT Process completed successfully.';
    END TRY
    BEGIN CATCH
        -- Safe ROLLBACK before writing to the logs
        IF XACT_STATE() <> 0 
        BEGIN
            ROLLBACK TRANSACTION;
        END

        -- Capture the error
        SET @ErrorMessage = ERROR_MESSAGE();
        PRINT 'ELT Process failed: ' + @ErrorMessage;
        
        -- Log End - Error (the write will succeed because the outer transaction has been rolled back)
        EXEC [dbo].[p_LogEnd] 
            @LogID = @LogID, 
            @Status = 'Error', 
            @ErrorMessage = @ErrorMessage, 
            @CutOffDate = @StartCutOffDate; -- Keep the old date so the data is reprocessed
        
        -- Re-throw the exception to the calling Python script
        THROW;
    END CATCH 
END

GO

