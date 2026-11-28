-- NYC 311 operational dashboard: snapshot tables (stage 4)
-- Source: lucky-wonder-509711-c4.nyc311_operational.raw_requests (2,447,119 rows)
-- Frozen constants and definitions: nyc311-stage3-freeze.md
DECLARE cutoff DATETIME DEFAULT DATETIME '2026-11-26 00:00:00';       -- end of 25 Nov 2026
DECLARE window_start DATETIME DEFAULT DATETIME '2026-05-26 00:00:00';
DECLARE export_end DATETIME DEFAULT DATETIME '2026-11-28 00:00:00';   -- close dates on/after this are impossible
DECLARE cohort_end DATETIME DEFAULT DATETIME '2026-10-27 00:00:00';   -- created before this had 30 full days to close

CREATE OR REPLACE TABLE `lucky-wonder-509711-c4.nyc311_operational.fact_requests` AS
WITH base AS (
  SELECT
    unique_key,
    created_date,
    DATE(created_date) AS created_day,
    closed_date,
    agency,
    complaint_type,
    status,
    COALESCE(INITCAP(borough), 'Unspecified') AS borough,
    COALESCE(closed_date < created_date OR closed_date >= export_end, FALSE) AS date_issue_flag,
    -- open rule: a close date after the cutoff, or no close date and a status that is not finished
    COALESCE(
      (closed_date IS NULL AND status NOT IN ('Closed', 'Cancel')) OR closed_date >= cutoff,
      FALSE
    ) AS open_at_cutoff
  FROM `lucky-wonder-509711-c4.nyc311_operational.raw_requests`
),
aged AS (
  SELECT
    base.unique_key,
    base.created_date,
    base.created_day,
    base.closed_date,
    base.agency,
    base.complaint_type,
    base.status,
    base.borough,
    base.date_issue_flag,
    base.open_at_cutoff,
    IF(base.open_at_cutoff, DATETIME_DIFF(cutoff, base.created_date, DAY), NULL) AS age_days_at_cutoff,
    IF(
      base.closed_date IS NOT NULL AND NOT base.date_issue_flag,
      DATETIME_DIFF(base.closed_date, base.created_date, SECOND) / 86400.0,
      NULL
    ) AS days_to_close,
    (base.created_date >= window_start AND base.created_date < cohort_end AND NOT base.date_issue_flag) AS closure_cohort_flag
  FROM base
)
SELECT
  aged.unique_key,
  aged.created_date,
  aged.created_day,
  aged.closed_date,
  aged.agency,
  aged.complaint_type,
  aged.status,
  aged.borough,
  aged.date_issue_flag,
  aged.open_at_cutoff,
  aged.age_days_at_cutoff,
  -- band thresholds (30, 90, 365 days) are frozen; they also appear in dim_age_band and 02_fact_daily_backlog.sql
  CASE
    WHEN aged.age_days_at_cutoff IS NULL THEN NULL
    WHEN aged.age_days_at_cutoff <= 30 THEN 'Normal (1-30 d)'
    WHEN aged.age_days_at_cutoff <= 90 THEN 'Overdue (31-90 d)'
    WHEN aged.age_days_at_cutoff <= 365 THEN 'Stale (91-365 d)'
    ELSE 'Stale (over 365 d)'
  END AS age_band_at_cutoff,
  aged.days_to_close,
  aged.closure_cohort_flag,
  COALESCE(aged.closure_cohort_flag AND aged.days_to_close <= 30, FALSE) AS closed_within_30d
FROM aged;

CREATE OR REPLACE TABLE `lucky-wonder-509711-c4.nyc311_operational.dim_agency` AS
SELECT DISTINCT
  agency,
  agency_name
FROM `lucky-wonder-509711-c4.nyc311_operational.raw_requests`;

CREATE OR REPLACE TABLE `lucky-wonder-509711-c4.nyc311_operational.dim_borough` AS
SELECT DISTINCT
  COALESCE(INITCAP(borough), 'Unspecified') AS borough
FROM `lucky-wonder-509711-c4.nyc311_operational.raw_requests`;

CREATE OR REPLACE TABLE `lucky-wonder-509711-c4.nyc311_operational.dim_age_band` AS
SELECT
  bands.age_band,
  bands.band_group,
  bands.sort_order,
  bands.min_age_days,
  bands.max_age_days
FROM UNNEST([
  STRUCT('Normal (1-30 d)' AS age_band, 'Normal' AS band_group, 1 AS sort_order, 1 AS min_age_days, 30 AS max_age_days),
  STRUCT('Overdue (31-90 d)', 'Overdue', 2, 31, 90),
  STRUCT('Stale (91-365 d)', 'Stale', 3, 91, 365),
  STRUCT('Stale (over 365 d)', 'Stale', 4, 366, NULL)
]) AS bands;
