CREATE TABLE [acc].[LogTable] (
    [LogID]           INT            IDENTITY (1, 1) NOT NULL,
    [ProcessType]     NVARCHAR (100) NULL,
    [LoadStart]       DATETIME       DEFAULT (getdate()) NULL,
    [LoadEnd]         DATETIME       NULL,
    [PriorCutOffDate] DATE           NULL,
    [CutOffDate]      DATE           NULL,
    [Status]          NVARCHAR (50)  NULL,
    [ErrorMessage]    NVARCHAR (MAX) NULL,
    PRIMARY KEY CLUSTERED ([LogID] ASC)
);


GO

