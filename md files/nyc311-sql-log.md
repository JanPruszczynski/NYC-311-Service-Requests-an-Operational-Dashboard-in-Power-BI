# NYC 311 operational dashboard: SQL and command log (chronological)

Every query and command that ran against the data, in the order they were run, with a name for each. Entries marked **verbatim** are the exact text; entries marked **not preserved** ran in an earlier working session, and only their purpose and recorded result survive in the project documents.

**Project:** `lucky-wonder-509711-c4`, dataset `nyc311_operational`, location US. **Engine:** BigQuery standard SQL, except entries 1 and 2.

| # | Name | Date | Stage | Text |
|---|---|---|---|---|
| 1 | Extraction rule (SoQL) | 27 Nov 2026 | 2 | verbatim (from the script) |
| 2 | Dataset creation and load | 27 Nov 2026 | 2 | verbatim |
| 3 | Raw table profile | 27 Nov 2026 | 2 | not preserved |
| 4 | Freeze exploration (Queries 1 to 5) | 28 Nov 2026 | 3 | not preserved |
| 5 | Snapshot tables: `01_fact_and_dims.sql` | 28 Nov 2026 | 4 | verbatim |
| 6 | Daily backlog: `02_fact_daily_backlog.sql` | 28 Nov 2026 | 4 | verbatim |
| 7 | Snapshot reconciliation checks | 28 Nov 2026 | 5 | not preserved |
| 8 | Median and 90th percentile, closure cohort | 28 Nov 2026 | 6 | verbatim |
| 9 | Median and 90th percentile without NYPD | 28 Nov 2026 | final audit | verbatim |

---

## 1. Extraction rule (SoQL)

Not BigQuery SQL. These are the two filters the export script sends to the NYC Open Data API (dataset `erm2-nwe9`), taken from `scripts/export_311_fast.py`. The script counts every slice with the first form, downloads it with the second, and stops if the slice counts do not add up to the count of the full rule.

```
-- count of the full rule, and per slice
$select=count(*) AS n
$where=created_date < '2026-11-26T00:00:00' AND (closed_date IS NULL OR closed_date >= '2026-05-26T00:00:00')

-- one slice per month before 26 May 2026, one per day from 26 May; a slice adds
--   created_date >= '<slice start>' AND created_date < '<slice end>'
-- to the rule above, and a slice over 45,000 rows is halved until it fits
$select=unique_key,created_date,closed_date,agency,agency_name,complaint_type,descriptor,status,due_date,resolution_action_updated_date,borough,incident_zip,community_board,open_data_channel_type,location_type
$order=unique_key
```

Result: 2,447,119 rows, equal to the API count and to the dataset page's filtered count.

## 2. Dataset creation and load

Cloud Shell, `scripts/load_to_bigquery.sh`. It creates the dataset and loads `nyc311_raw.csv` into `raw_requests`.

```bash
#!/usr/bin/env bash
# Creates the BigQuery dataset and loads the exported 311 CSV as raw_requests.
# Run in Google Cloud Shell, in the folder that holds nyc311_raw.csv (output of export_311_fast.py).
# Replace PROJECT with your own Google Cloud project ID.
set -euo pipefail

PROJECT="lucky-wonder-509711-c4"
DATASET="nyc311_operational"

bq --location=US mk --dataset "${PROJECT}:${DATASET}"

bq load --source_format=CSV --skip_leading_rows=1 --allow_quoted_newlines --max_bad_records=0 --replace \
  "${PROJECT}:${DATASET}.raw_requests" ./nyc311_raw.csv \
  unique_key:STRING,created_date:DATETIME,closed_date:DATETIME,agency:STRING,agency_name:STRING,complaint_type:STRING,descriptor:STRING,status:STRING,due_date:DATETIME,resolution_action_updated_date:DATETIME,borough:STRING,incident_zip:STRING,community_board:STRING,open_data_channel_type:STRING,location_type:STRING
```

Result: `raw_requests` with 2,447,119 rows.

## 3. Raw table profile (stage 2)

**Not preserved.** The queries ran in SQL against `raw_requests` following the programmatic-eda checklist. The findings are in `nyc311-stage2-eda-findings.md`. The checks, with what they returned:

| Check | Result |
|---|---|
| Row count and distinct `unique_key` | 2,447,119 and 2,447,119, no NULL keys |
| Created date range | 2020-01-01 04:12:00 to 2026-11-25 23:59:32 |
| Daily intake, 26 May to 25 Nov | All 184 days present, 7,981 to 14,141 per day; 25 Nov = 11,311 |
| Rule check: any close date before 26 May 2026 | None |
| Status against close date | 53,937 Closed without a close date; 16,961 with a close date and a status other than Closed (Open 8,227, Assigned 6,423, In Progress 2,034, Pending 193, Unspecified 84) |
| Open by status alone vs by empty close date | 427,023 vs 463,999 |
| Age of the unclosed rows | 268,508 (57.9%) over a year old; 365,498 (78.8%) over 90 days; of the over-a-year group 180,141 In Progress and 53,921 Closed |
| `due_date` | 2,437,759 of 2,447,119 empty (99.6%) |
| Impossible close dates | 1,223 before creation (DEP 1,021, DOT 199, NYPD 3); 2 in the future; 30,656 at exactly the creation time |
| Borough and status values | 107 NULL and 4,634 "Unspecified" boroughs; 8 status values; 5 real boroughs |
| Agency against agency name | 16 codes, 16 code-and-name pairs |
| Closed on or after the cutoff | 401 requests |

## 4. Freeze exploration (stage 3)

**Not preserved.** The freeze document refers to these as "the freeze session Queries 4 and 5" and the stage 5 record uses them as the independent reference. Recorded results:

| Name | Purpose | Result |
|---|---|---|
| Query 4 | Open requests at the end of 25 Nov by band, from the raw table | 410,462 open: Normal 58,751, Overdue 40,143, Stale 311,568 (91-365 days 96,981; over 365 days 214,587) |
| Query 5 | Open requests at the end of each Wednesday, 27 May to 25 Nov | 27 values, from 364,614 to 410,462 |
| Cohort closure rates | Requests created 26 May to 25 Aug (1,012,568) closed within 1, 7, 30 and 90 days | 59.3%, 77.5%, 89.5%, 95.1%; 4.2% with no close date |
| 30-day closure by agency | Same cohort | NYPD 99.9%, HPD 82.4%, DPR 49.9%, TLC 23.8% |

The numbers for Queries 1 to 3 were not recorded under those names.

## 5. Snapshot tables: `sql/01_fact_and_dims.sql` (stage 4)

**Verbatim.** Creates `fact_requests`, `dim_agency`, `dim_borough` and `dim_age_band`. Reviewed by hand against `references/sql_anti_patterns.md` before it ran: `nyc311-query-review.md`. Results: `fact_requests` 2,447,119 rows; dimensions 16, 6 and 4 rows.

```sql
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
```

## 6. Daily backlog: `sql/02_fact_daily_backlog.sql` (stage 4)

**Verbatim.** Creates `fact_daily_backlog`. It pairs every request with every day it was open (71,170,084 pairs) and aggregates to 53,983 rows. This is the query that is the hardest to read; the comment in the file explains that the range join is intended.

```sql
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
```

## 7. Snapshot reconciliation checks (stage 5)

**Not preserved.** The checks and the expected values written down before running them are in `nyc311-stage5-validation.md`. All passed:

| Check | Expected | Observed |
|---|---|---|
| `fact_requests` rows and distinct keys | 2,447,119 | 2,447,119 and 2,447,119 |
| Open at the cutoff | 410,462 | 410,462 |
| Normal / Overdue / Stale | 58,751 / 40,143 / 311,568 | same |
| Date-issue rows | 1,225 | 1,225 |
| Open rows without a band | 0 | 0 |
| Dimension rows (agency, borough, age band) | 16, 6, 4, keys unique | same |
| 30-day closure: flags vs a separate raw formulation | identical | 1,520,388 of 1,688,079 (90.07%) in both |
| Days in `fact_daily_backlog` | 184 | 184 (53,983 rows; 71,170,084 open-day pairs) |
| Weekly open series | equal to Query 5 | 27 of 27 |
| Cutoff day by band in `fact_daily_backlog` | 58,751 / 40,143 / 96,981 / 214,587 | same |
| Orphans on six fact-to-dimension joins | 0 | 0 |
| Cutoff-day open count by agency and by borough, `fact_requests` vs `fact_daily_backlog` | 0 mismatches | 0 of 16 and 0 of 6 |
| Nulls in agency, complaint type, status, borough; negative days to close | 0 | 0 |
| Valid close dates | 1,983,120 minus 1,225 = 1,981,895 | 1,981,895 |
| Age at the cutoff, open requests | minimum 1 | minimum 1, maximum 2,521 days |

## 8. Median and 90th percentile, closure cohort (stage 6)

**Verbatim.** Run to check the two Power BI measures. Expected values written down before it ran: n = 1,604,529, median about 0.2595 days (6.23 hours), 90th percentile about 16.62 days. Same method as the DAX measures (linear interpolation between ranks).

```sql
SELECT DISTINCT PERCENTILE_CONT(days_to_close, 0.5) OVER () AS median_days, PERCENTILE_CONT(days_to_close, 0.9) OVER () AS p90_days, COUNT(*) OVER () AS n FROM `lucky-wonder-509711-c4.nyc311_operational.fact_requests` WHERE closure_cohort_flag AND days_to_close IS NOT NULL
```

Result: median 0.2595486111111111 days, 90th percentile 16.62499768518519 days, n = 1,604,529. The Power BI measures match.

## 9. Median and 90th percentile without NYPD (final audit)

**Verbatim.** Run after the audit showed that NYPD, 46% of the cohort, sets the overall median. Expected: median 84.55 hours, 90th percentile 30.45 days, n = 821,671.

```sql
SELECT DISTINCT PERCENTILE_CONT(days_to_close, 0.5) OVER () * 24 AS median_hours, PERCENTILE_CONT(days_to_close, 0.9) OVER () AS p90_days, COUNT(*) OVER () AS n FROM `lucky-wonder-509711-c4.nyc311_operational.fact_requests` WHERE closure_cohort_flag AND days_to_close IS NOT NULL AND agency <> 'NYPD'
```

Result: median 84.5513888888889 hours, 90th percentile 30.449305555555558 days, n = 821,671.

---

## Not in this log

- **DAX checks.** The audit in `nyc311-final-validation.md` (184-day rebuild of the open count, 277-cell comparison, daily-series scan, zero-length closes, weekly closure rates) ran as DAX against the Power BI model, not as SQL.
- **The text of entries 3, 4 and 7.** Those queries ran in earlier working sessions and were not saved to the repository. Their recorded results are above and in the documents named in each entry. If you still have the query text, paste it into those entries.
