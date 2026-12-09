CREATE TABLE [acc].[AnalyticsWeights] (
    [Weight_Sleep]  DECIMAL (4, 2) DEFAULT ((0.40)) NULL,
    [Weight_Stress] DECIMAL (4, 2) DEFAULT ((0.30)) NULL,
    [Weight_RHR]    DECIMAL (4, 2) DEFAULT ((0.30)) NULL,
    [CTL_Days]      INT            DEFAULT ((42)) NULL,
    [ATL_Days]      INT            DEFAULT ((7)) NULL
);


GO

