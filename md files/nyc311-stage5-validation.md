# NYC 311 operational dashboard: stage 5 validation record (snapshot tables)

**Date:** 2026-11-28
**Tables:** fact_requests, fact_daily_backlog, dim_agency, dim_borough, dim_age_band in `lucky-wonder-509711-c4.nyc311_operational`
**Method:** Expected values were written down before running the checks. The reference numbers come from exploratory queries written separately from the snapshot SQL (freeze session Queries 4 and 5) and from the raw-table profile. The exploratory queries share the open definition, so a match shows the SQL implements the definition, not that the definition is right.

| Check | Expected | Observed | Result |
|---|---|---|---|
| fact_requests rows / distinct keys | 2,447,119 / 2,447,119 | 2,447,119 / 2,447,119 | Pass |
| Open at the cutoff (25 Nov 2026) | 410,462 | 410,462 | Pass |
| Band split Normal / Overdue / Stale | 58,751 / 40,143 / 311,568 | 58,751 / 40,143 / 311,568 | Pass |
| Date-issue rows | 1,225 | 1,225 | Pass |
| Open rows without a band | 0 | 0 | Pass |
| Dimension rows (agency, borough, age band) | 16, 6, 4, keys unique | 16, 6, 4, keys unique | Pass |
| 30-day closure: flags vs separate raw formulation | identical | cohort 1,688,079; closed within 30 days 1,520,388 (90.07%) in both | Pass |
| fact_daily_backlog days | 184 | 184 (53,983 rows; 71,170,084 open-day pairs) | Pass |
| Weekly open series, 27 values (27 May to 25 Nov) | equal to Query 5 | 27 of 27 equal (compared in code) | Pass |
| Cutoff day by band in fact_daily_backlog | 58,751 / 40,143 / 96,981 / 214,587 | same | Pass |
| Orphans, 6 fact-to-dimension joins | 0 | 0 on all six | Pass |
| Cutoff-day open count by agency and by borough, fact_requests vs fact_daily_backlog | 0 mismatches | 0 of 16 and 0 of 6 | Pass |
| Nulls in agency, complaint_type, status, borough; negative days to close | 0 | 0 | Pass |
| Valid close dates | 1,983,120 with a close date minus 1,225 flagged = 1,981,895 | 1,981,895 | Pass |
| Age at the cutoff, open requests | minimum 1 | minimum 1, maximum 2,521 days | Pass |
| Created date range | ends 2026-11-25 23:59:32 | 2020-01-01 04:12:00 to 2026-11-25 23:59:32 | Pass |

## Open item

Median days to close: all valid closes give a median of 0.308 days and a 90th percentile of 21.5 days (1,981,895 requests); the closure cohort gives 0.259 days and 16.6 days (1,604,529 requests). Values are approximate quantiles.

**Resolved at stage 6.** Exact BigQuery values for the closure cohort: median 0.2595486111 days (6.23 hours), 90th percentile 16.62499768518519 days, 1,604,529 requests. The Power BI measures return the same numbers. The cohort definition was adopted (see the freeze document, change log item 7).
