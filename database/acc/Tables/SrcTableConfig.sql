CREATE TABLE [acc].[SrcTableConfig] (
    [ID]              INT           IDENTITY (1, 1) NOT NULL,
    [SourceDB]        VARCHAR (100) NOT NULL,
    [SourceTableName] VARCHAR (100) NOT NULL,
    [StageSchema]     VARCHAR (50)  NOT NULL,
    [StageTableName]  VARCHAR (150) NOT NULL,
    [TargetSchema]    VARCHAR (50)  NOT NULL,
    [TargetTableName] VARCHAR (150) NOT NULL,
    [LoadType]        VARCHAR (50)  NOT NULL,
    [MergeKey]        VARCHAR (250) NULL,
    [ActiveInd]       BIT           DEFAULT ((1)) NOT NULL,
    [WatermarkColumn] VARCHAR (100) NULL,
    [WatermarkType]   VARCHAR (20)  NULL,
    PRIMARY KEY CLUSTERED ([ID] ASC)
);


GO

