# Dashboard Specification: NYC 311 Operational Dashboard

**Owner:** Jan
**Date:** 2026-11-28 (updated after the final validation)
**Status:** Approved (stage 3 freeze); metric 9 added and the median redefined at stage 6, see the change log in `nyc311-stage3-freeze.md`
**Related docs:** `nyc311-stage2-eda-findings.md`, `nyc311-stage3-freeze.md` (definitions and change log), `nyc311-final-validation.md`

## Purpose

**Primary question:** How many 311 requests are waiting for a response, how overdue are they, and where does the backlog build up?
**Primary audience:** Operations lead overseeing 311 handling; moderate technical comfort.
**Usage frequency:** Designed for daily use. This portfolio version is a static snapshot as of the end of 25 Nov 2026 (no refresh).

## Metrics (9)

| Level | Metric | Definition | Source | Reference value at the cutoff |
|---|---|---|---|---|
| 1 | Open requests | Open at end of the latest day (see freeze definitions) | fact_daily_backlog | 410,462 |
| 1 | Overdue | Open, age 31 to 90 days | fact_daily_backlog, fact_requests | 40,143 |
| 1 | Stale | Open, age over 90 days | fact_daily_backlog | 311,568 |
| 1 | Closed within 30 days (%) | Requests created 26 May to 26 Oct, no date issue, closed within 30 days / all such requests | fact_requests | 90.07% (1,520,388 of 1,688,079) |
| 2 | Normal | Open, age up to 30 days | fact_daily_backlog | 58,751 |
| 2 | Change vs 7 days earlier | Open at latest day minus open 7 days earlier | fact_daily_backlog | -777 (411,239 on 18 Nov) |
| 2 | Stale share of open | Stale / Open | fact_daily_backlog | 75.9% |
| 3 | Median time to close (hours) | Median of days to close times 24, over closure cohort requests that have a valid close date (created 26 May to 26 Oct, no date issue) | fact_requests | 6.23 hours (0.2595 days; 1,604,529 requests) |
| 3 | 90th percentile time to close (days) | 90th percentile (inclusive) of days to close, same requests as the median | fact_requests | 16.6 days (16.625) |

## Layout

### Page 1: Current load
Question: how many requests are open, and is the backlog growing?
Top-left hero: Open requests. Next to it: Normal, Overdue, Stale cards and Change vs 7 days. Centre: area chart of open requests over time by age band. Bottom: bar of open requests by agency (stacked by band) and by borough.

### Page 2: Speed to close
Question: how fast do requests close against our 30-day target?
Top: Closed within 30 days (%), Median time to close (hours), 90th percentile (days) and the cohort size. Bars: closure % by agency; closure % for the 15 biggest complaint types. Column chart: requests by days-to-close bucket.

### Page 3: Exceptions
Question: which requests need chasing?
Top: Overdue and Stale cards. Worklist table of the Overdue requests (unique key, agency, complaint type, borough, created date, age in days, status), sortable by age, fixed at the cutoff. Bars: Overdue by agency and by borough. Small table: Stale counts by agency.

## Interactivity

| Feature | Required | Notes |
|---|---|---|
| Agency slicer | Yes | Multi-select, synced across all pages |
| Borough slicer | Yes | Multi-select, synced across all pages |
| Date range | Yes | Page 1 trend only |
| Snapshot-day picker | No | Hero numbers always show the latest day (25 Nov); picker would require request-level history |
| Drill-through, alerts, export | No | Not needed for the portfolio |

## Data requirements (snapshot tables, Import mode)

| Table | Grain | Purpose |
|---|---|---|
| fact_requests | one row per request (2,447,119 rows) | Worklist, closure %, median days to close. No descriptor text, no address or coordinates |
| fact_daily_backlog | day x agency x borough x age band | Trend and hero numbers, pre-aggregated in SQL |
| dim_date, dim_agency, dim_borough, dim_age_band | small | Star schema, sorting |

## Additions made while building (stage 6 and 7)

| Item | Why it exists |
|---|---|
| Measure `Open Requests by Day` | Plain sum of the daily table, used only on the trend chart, where each day is its own point |
| Measure `Complaint Type Rank` | Keeps the 15 largest complaint types on the page 2 chart |
| Columns `Days to Close Bucket` and `Days to Close Bucket Order` on fact_requests | Five time-to-close bands for the page 2 column chart; the order column sorts them |
| `COALESCE` in `Closed Within 30 Days %` | EDC has no closures in the cohort, so the numerator was blank and the agency vanished from the bar chart instead of showing 0% |
| Date range slicer switched off for every visual except the trend | The cards describe the latest day, not a selected range |

## Acceptance criteria

- [x] Open at the cutoff reproduces 410,462 (Normal 58,751, Overdue 40,143, Stale 311,568)
- [x] Weekly open series reproduces the 27 values of the freeze session (364,614 on 27 May to 410,462 on 25 Nov)
- [x] Closed within 30 days (%) checked against a separate SQL query at stage 5
- [x] fact_requests row count equals 2,447,119
- [x] Every written takeaway carries a number
- [x] Limitations from the freeze document appear in the README
