CREATE TABLE [acc].[SportCategoryMap] (
    [Sport]      NVARCHAR (100) NOT NULL,
    [SubSport]   NVARCHAR (100) NOT NULL,
    [Category]   NVARCHAR (50)  NOT NULL,
    [MacroGroup] NVARCHAR (30)  NOT NULL,
    [FootImpact] VARCHAR (10)   NOT NULL,
    [IsExcluded] BIT            CONSTRAINT [DF_SportCategoryMap_IsExcluded] DEFAULT ((0)) NOT NULL,
    CONSTRAINT [PK_acc_SportCategoryMap] PRIMARY KEY CLUSTERED ([Sport] ASC, [SubSport] ASC)
);


GO

