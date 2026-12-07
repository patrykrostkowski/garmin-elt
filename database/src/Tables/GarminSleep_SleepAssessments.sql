CREATE TABLE [src].[GarminSleep_SleepAssessments] (
    [day]                      DATE NOT NULL,
    [combined_awake_score]     INT  NULL,
    [awake_time_score]         INT  NULL,
    [awakenings_count_score]   INT  NULL,
    [sleep_duration_score]     INT  NULL,
    [light_sleep_score]        INT  NULL,
    [overall_sleep_score]      INT  NULL,
    [sleep_quality_score]      INT  NULL,
    [sleep_recovery_score]     INT  NULL,
    [rem_sleep_score]          INT  NULL,
    [sleep_restlessness_score] INT  NULL,
    [awakenings_count]         INT  NULL
);


GO

CREATE UNIQUE CLUSTERED INDEX [UCX_GarminSleep_SleepAssessments]
    ON [src].[GarminSleep_SleepAssessments]([day] ASC);


GO

