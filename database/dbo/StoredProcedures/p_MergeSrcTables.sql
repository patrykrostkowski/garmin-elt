CREATE PROCEDURE [dbo].[p_MergeSrcTables] 
AS
BEGIN
  
/*
EXEC [dbo].[p_MergeSrcTables]
*/						 
  

    SET NOCOUNT ON;

    DECLARE 
        @StageSchema NVARCHAR(128), 
        @StageTableName NVARCHAR(128), 
        @TargetSchema NVARCHAR(128),  
        @TargetTableName NVARCHAR(128),
        @LoadType NVARCHAR(50), 
        @MergeKey NVARCHAR(500),
        @SQL NVARCHAR(MAX),
        @ColumnList NVARCHAR(MAX),
        @MatchedColumnList NVARCHAR(MAX),
        @MergeCondition NVARCHAR(MAX),
        @TargetRowCount BIGINT,
        @CheckSQL NVARCHAR(MAX);

													
    DECLARE config_cursor CURSOR FOR
        SELECT 
            StageSchema, 
            StageTableName, 
            TargetSchema,       
            TargetTableName, 
            LoadType, 
            MergeKey
        FROM [acc].[SrcTableConfig]
        WHERE ActiveInd = 1;

    OPEN config_cursor;
    FETCH NEXT FROM config_cursor INTO @StageSchema, @StageTableName, @TargetSchema, @TargetTableName, @LoadType, @MergeKey;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        DECLARE @FullStageName NVARCHAR(256) = QUOTENAME(@StageSchema) + '.' + QUOTENAME(@StageTableName);
        DECLARE @FullTargetName NVARCHAR(256) = QUOTENAME(@TargetSchema) + '.' + QUOTENAME(@TargetTableName);

        PRINT 'Processing: ' + @FullStageName + ' -> ' + @FullTargetName;

														   
        SET @ColumnList = (
            SELECT STRING_AGG(QUOTENAME(COLUMN_NAME), ', ') WITHIN GROUP (ORDER BY ORDINAL_POSITION ASC) 
            FROM INFORMATION_SCHEMA.COLUMNS
            WHERE TABLE_SCHEMA = @StageSchema AND TABLE_NAME = @StageTableName
        );

        -- CHECK ROW COUNT IN TARGET TABLE
        SET @CheckSQL = N'SELECT @cnt = COUNT_BIG(1) FROM ' + @FullTargetName;
        EXEC sp_executesql @CheckSQL, N'@cnt BIGINT OUTPUT', @cnt = @TargetRowCount OUTPUT;

        --------------------------------------------------------------------------
        -- TRYB FULL (TRUNCATE + INSERT)
        --------------------------------------------------------------------------
        IF UPPER(@LoadType) = 'TRUNCATE' OR UPPER(@LoadType) = 'FULL'
        BEGIN
																		   
            SET @SQL = 	N'TRUNCATE TABLE ' + @FullTargetName + N'; ' +
                        N'INSERT INTO ' + @FullTargetName + N' WITH (TABLOCK) (' + @ColumnList + N') ' +
                        N'SELECT ' + @ColumnList + N' FROM ' + @FullStageName + N';';
																				  
						 
            
            EXEC sp_executesql @SQL;
            PRINT '  -> FULL LOAD executed (TRUNCATE + INSERT).';
        END

        --------------------------------------------------------------------------
        -- TRYB INCREMENTAL (MERGE)
        --------------------------------------------------------------------------
        ELSE IF UPPER(@LoadType) = 'MERGE' OR UPPER(@LoadType) = 'INCREMENTAL'
        BEGIN
            -- BYPASS: If target is empty, force Direct Insert.
            IF @TargetRowCount = 0
            BEGIN
                PRINT '  -> Target is empty. Bypassing MERGE logic for bulk INSERT.';
                SET @SQL = N'INSERT INTO ' + @FullTargetName + N' WITH (TABLOCK) (' + @ColumnList + N') ' +
                           N'SELECT ' + @ColumnList + N' FROM ' + @FullStageName + N';';
                EXEC sp_executesql @SQL;
            END
            ELSE
            BEGIN
                IF COALESCE(@MergeKey, '') = ''
                BEGIN
                    PRINT '[!] ERROR: Missing MergeKey for INCREMENTAL load.';
                    GOTO NextIteration;
                END

										 
                SET @MergeCondition = (
                    SELECT STRING_AGG(CONCAT('Target.', QUOTENAME(TRIM(value)), ' = Source.', QUOTENAME(TRIM(value))), ' AND ')
                    FROM STRING_SPLIT(@MergeKey, ',')
                );

																		   
                SET @MatchedColumnList = (
                    SELECT STRING_AGG(CONCAT('Target.', QUOTENAME(COLUMN_NAME), ' = Source.', QUOTENAME(COLUMN_NAME)), ', ')
                    FROM INFORMATION_SCHEMA.COLUMNS
                    WHERE TABLE_SCHEMA = @StageSchema 
                      AND TABLE_NAME = @StageTableName 
                      AND COLUMN_NAME NOT IN (SELECT TRIM(value) FROM STRING_SPLIT(@MergeKey, ','))
                );

                SET @SQL = N'
                MERGE INTO ' + @FullTargetName + N' AS Target
                USING ' + @FullStageName + N' AS Source
                ON ' + @MergeCondition + N'
                WHEN MATCHED THEN
                    UPDATE SET ' + @MatchedColumnList + N'
                WHEN NOT MATCHED THEN
                    INSERT (' + @ColumnList + N')
                    VALUES (' + REPLACE(@ColumnList, '[', 'Source.[') + N');';

                EXEC sp_executesql @SQL;
                PRINT '  -> MERGE executed.';
            END
        END

NextIteration:
        FETCH NEXT FROM config_cursor INTO @StageSchema, @StageTableName, @TargetSchema, @TargetTableName, @LoadType, @MergeKey;
    END

    CLOSE config_cursor;
    DEALLOCATE config_cursor;
END

GO

