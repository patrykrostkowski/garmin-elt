CREATE VIEW [dbo].[v_GetDbSchema]
AS
SELECT s.name AS SchemaName,
	o.name AS ObjectName,
	CASE o.[type]
		WHEN 'U'
			THEN 'TABLE'
		WHEN 'V'
			THEN 'VIEW'
		END AS ObjectType,
	c.column_id AS ColId,
	c.name AS ColumnName,
	CASE 
		WHEN ty.name IN (N'nvarchar', N'nchar')
			THEN CONCAT (
					ty.name,
					'(',
					CASE 
						WHEN c.max_length = - 1
							THEN 'max'
						ELSE CAST(c.max_length / 2 AS VARCHAR(10))
						END,
					')'
					)
		WHEN ty.name IN (N'varchar', N'char', N'varbinary', N'binary')
			THEN CONCAT (
					ty.name,
					'(',
					CASE 
						WHEN c.max_length = - 1
							THEN 'max'
						ELSE CAST(c.max_length AS VARCHAR(10))
						END,
					')'
					)
		WHEN ty.name IN (N'decimal', N'numeric')
			THEN CONCAT (
					ty.name,
					'(',
					c.[precision],
					',',
					c.scale,
					')'
					)
		WHEN ty.name IN (N'time', N'datetime2', N'datetimeoffset')
			THEN CONCAT (
					ty.name,
					'(',
					c.scale,
					')'
					)
		ELSE ty.name
		END AS FullDataType,
	c.is_nullable AS IsNullable,
	c.is_identity AS IsIdentity,
	ix.IndexUsage
FROM sys.objects AS o
JOIN sys.schemas AS s ON s.schema_id = o.schema_id
JOIN sys.columns AS c ON c.object_id = o.object_id
JOIN sys.types AS ty ON ty.user_type_id = c.user_type_id
OUTER APPLY (
	SELECT STRING_AGG(CONCAT (
				i.name COLLATE DATABASE_DEFAULT,
				' [',
				CASE 
					WHEN i.is_primary_key = 1
						THEN 'PK '
					ELSE ''
					END,
				CASE 
					WHEN i.is_unique = 1
						AND i.is_primary_key = 0
						THEN 'UQ '
					ELSE ''
					END,
				CASE i.[type]
					WHEN 1
						THEN 'CIX'
					WHEN 2
						THEN 'NCIX'
					ELSE i.type_desc
					END,
				CASE 
					WHEN ic.is_included_column = 1
						THEN ' INC'
					ELSE CONCAT (
							' #',
							ic.key_ordinal,
							CASE 
								WHEN ic.is_descending_key = 1
									THEN ' DESC'
								ELSE ''
								END
							)
					END,
				CASE 
					WHEN i.has_filter = 1
						THEN ' FILTERED'
					ELSE ''
					END,
				']'
				), '; ') WITHIN
	GROUP (
			ORDER BY i.index_id
			) AS IndexUsage
	FROM sys.index_columns AS ic
	JOIN sys.indexes AS i ON i.object_id = ic.object_id
		AND i.index_id = ic.index_id
	WHERE ic.object_id = c.object_id
		AND ic.column_id = c.column_id
		AND i.index_id > 0
		AND i.is_disabled = 0
	) AS ix
WHERE o.[type] IN ('U', 'V')
	AND o.is_ms_shipped = 0
	AND s.name IN (N'acc', N'dbo', N'dim', N'src')
	--ORDER BY
	--    s.name,
	--    o.[type],
	--    o.name,
	--    c.column_id;
--ORDER BY
--    s.name,
--    o.[type],
--    o.name,
--    c.column_id;

GO

