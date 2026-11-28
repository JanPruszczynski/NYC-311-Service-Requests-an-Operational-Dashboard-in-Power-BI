-- NYC 311 operational dashboard: daily backlog (stage 4)
-- One row per snapshot_date x agency x borough x age band.
-- Open rule and band thresholds as in nyc311-stage3-freeze.md.
DECLARE first_day DATE DEFAULT DATE '2026-05-26';
DECLARE last_day DATE DEFAULT DATE '2026-11-25';

CREATE OR REPLACE TABLE `lucky-wonder-509711-c4.nyc311_operational.fact_daily_backlog` AS
WITH days AS (
  SELECT
    d AS snapshot_date,
    DATETIME(DATE_ADD(d, INTERVAL 1 DAY)) AS day_end
  FROM UNNEST(GENERATE_DATE_ARRAY(first_day, last_day)) AS d
),
req AS (
  SELECT
    created_date,
    closed_date,
    agency,
    status,
    COALESCE(INITCAP(borough), 'Unspecified') AS borough
  FROM `lucky-wonder-509711-c4.nyc311_operational.raw_requests`
),
-- one row per (day, request open at the end of that day): an intended range join, aggregated below
open_pairs AS (
  SELECT
    days.snapshot_date,
    req.agency,
    req.borough,
    DATETIME_DIFF(days.day_end, req.created_date, DAY) AS age_days
  FROM days
  JOIN req
    ON req.created_date < days.day_end
    AND (
      req.closed_date >= days.day_end
      OR (req.closed_date IS NULL AND req.status NOT IN ('Closed', 'Cancel'))
    )
)
SELECT
  open_pairs.snapshot_date,
  open_pairs.agency,
  open_pairs.borough,
  CASE
    WHEN open_pairs.age_days <= 30 THEN 'Normal (1-30 d)'
    WHEN open_pairs.age_days <= 90 THEN 'Overdue (31-90 d)'
    WHEN open_pairs.age_days <= 365 THEN 'Stale (91-365 d)'
    ELSE 'Stale (over 365 d)'
  END AS age_band,
  COUNT(*) AS open_requests
FROM open_pairs
GROUP BY snapshot_date, agency, borough, age_band;
