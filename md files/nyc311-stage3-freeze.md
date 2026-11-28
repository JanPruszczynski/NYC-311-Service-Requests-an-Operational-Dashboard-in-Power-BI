# NYC 311 Operational Dashboard: Stage 3 freeze (definitions and change log)

**Date:** 2026-11-28
**Skill used:** dashboard-specification (definitions first, specification next)
**Source table:** `lucky-wonder-509711-c4.nyc311_operational.raw_requests` (2,447,119 rows, one row per 311 request, key `unique_key`)

## Main question (unchanged)

How many 311 requests are waiting for a response right now, how overdue are they, and where is the backlog building up? Audience: an operations lead overseeing 311 handling.

## Frozen scope

- Cutoff: end of 25 Nov 2026 (26 Nov 2026 00:00:00). Data exported 27 Nov 2026 (about 19:57 UTC).
- Window: requests created before the cutoff that are either without a close date or were closed on or after 26 May 2026. Every request open at any moment from 26 May onward is therefore in the table.
- Timestamps are timezone-less. Assumed to be New York clock time (inference, not verified).

## Definitions

| Term | Definition |
|---|---|
| Request | One row of the table, identified by `unique_key` |
| End of day D | Midnight starting the next day (for 25 Nov, 26 Nov 00:00:00) |
| Open at end of D | Created before the end of D, and either (a) has a close date on or after the end of D, or (b) has no close date and status is not Closed or Cancel |
| Age at D (days) | Calendar-day boundaries between created_date and the end of D. A request created on D has age 1 |
| Normal | Open, age 30 days or less |
| Overdue | Open, age 31 to 90 days. Overdue is relative to our own 30-day target, not the city's due date |
| Stale | Open, age over 90 days (split in charts into 91-365 days and over 1 year) |
| Active backlog | Normal plus Overdue (open, 90 days or less) |
| Target | 30 days to close. Our assumption: the city's `due_date` is empty on 99.6% of rows (9,360 of 2,447,119) |
| Date-issue flag | close date before created date, or on or after 28 Nov 2026 00:00:00 |
| Time to close (days) | Hours from created to closed divided by 24, for requests with a close date and no date-issue flag |
| Closure cohort | Requests created 26 May to 26 Oct 2026 without a date-issue flag (each had 30 full days to close) |
| Median time to close (hours) | Median of time to close times 24, over closure cohort requests that have a valid close date. Changed at stage 6, see change log item 7 |
| 90th percentile time to close (days) | 90th percentile (inclusive) of time to close over the same requests |
| Closed within 30 days (%) | Among requests created 26 May to 26 Oct 2026 (each had 30 full days to close) and without a date-issue flag: those closed within 30 days divided by all of them. Open requests count as not closed |
| Borough | NULL mapped to "Unspecified" |

Not removed from the snapshot: requests with status Closed but no close date (53,937; never counted as open), and date-issue rows (kept, excluded from time-to-close only).

## Reference numbers at the cutoff (to reconcile the Power BI measures against)

- Open at end of 25 Nov: 410,462 (Normal 58,751; Overdue 40,143; Stale 311,568, of which 91-365 days 96,981 and over 1 year 214,587).
- Open at end of 27 May: 364,614. Weekly series in between: Query 5 of the freeze session (27 values, Wednesdays).
- Cohort created 26 May to 25 Aug (1,012,568 requests): 59.3% closed within 1 day, 77.5% within 7, 89.5% within 30, 95.1% within 90; 4.2% have no close date.

## Change log: what changed and why

1. **Data source.** The public BigQuery 311 table was frozen on 9 Nov 2021, so the live NYC Open Data dataset (erm2-nwe9) replaced it. Exported through a filtered CSV and loaded into the project's own BigQuery dataset.
2. **Open definition.** Status alone would have counted 427,023 open requests and an empty close date 463,999 (70,898 rows disagree, 2.9%). Status is today's state and cannot rebuild a past day, so close date decides; status is used only for requests with no close date. This removes 53,937 finished-but-undated requests (99.97% of them over a year old). Only 401 requests were closed after the cutoff, so using close date instead of status shifts the 25 Nov count by 401.
3. **Sub-question 1 (load).** The open stock is split into Normal, Overdue and Stale. 52.3% of open requests (214,587 of 410,462) are over a year old, so a single total would be dominated by the tail and weekly movements would be invisible.
4. **Sub-question 2 (speed).** The target is our own 30 days instead of the city's due date (99.6% empty). 30 days is where 89.5% of requests in the 26 May to 25 Aug cohort were already closed. Agencies differ widely (30-day closure: NYPD 99.9%, HPD 82.4%, DPR 49.9%, TLC 23.8%), so one global target is deliberately kept and the spread is the finding.
5. **Sub-question 3 (exceptions).** The worklist covers the Overdue band only (40,143 requests). The 311,568 Stale requests are shown as counts by agency and borough, not as a worklist. Reason: a worklist of 311,568 is not workable, and 90 days is where 95.1% of the cohort is done.
6. **Sub-question 4 (arrival patterns)** stays out of scope.
7. **Median time to close (changed at stage 6).** The freeze first defined the median over every request with a valid close date. That mixes in old requests that happened to close after 26 May and very recent ones that had little time to close. It is now computed on the closure cohort only, shown in hours, and the 90th percentile in days is added as a ninth metric. Exact values from BigQuery: median 0.2595486 days (6.23 hours), 90th percentile 16.625 days, 1,604,529 requests. Over all valid closes the figures would be 0.308 days and 21.5 days (1,981,895 requests), so the choice matters.
8. **Takeaway on the median (changed after the final validation).** NYPD is 46% of the cohort and has a median of 1.4 hours, so the overall median and 90th percentile are mostly an NYPD result. Without NYPD the median is 84.6 hours and the 90th percentile 30.4 days (confirmed in BigQuery). The page 2 takeaway says so. See `nyc311-final-validation.md`.

## Known limitations to carry into the README

- Whether old In Progress records (180,141 over a year old) are real waiting work or unmaintained records cannot be decided from the data.
- 16,961 requests have a close date but a status other than Closed (DOB 13,945, DEP 2,087, DOT 880, others 49). We trust the close date. If all were truly open, the backlog could be at most about 4% higher.
- 1,225 requests have impossible close dates (1,223 before creation, 2 in the future); 30,656 closed at exactly their creation time.
- Some agencies rarely record closures, so their open counts may reflect missing closures. In the final closure cohort (created 26 May to 26 Oct): EDC 100% without a close date (2,186 of 2,186), TLC 75.1% (12,547 of 16,700), DPR 36.6% (32,299 of 88,351). The earlier figures of 73% and 32% came from the shorter cohort of the freeze session (26 May to 25 Aug).
- The table is a window, not all 311 traffic; agency shares describe the window only.
- Timestamps assumed to be New York local time.
