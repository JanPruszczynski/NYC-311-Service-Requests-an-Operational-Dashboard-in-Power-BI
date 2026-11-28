# EDA Findings Summary: NYC 311 raw_requests (operational dashboard)

**Date:** 2026-11-27
**Analyst:** Jan
**Source:** NYC Open Data, dataset erm2-nwe9, exported 27 Nov 2026 (about 19:57 UTC) and loaded to BigQuery as `lucky-wonder-509711-c4.nyc311_operational.raw_requests` (15 columns; the four dates as DATETIME, everything else as text).
**Skill used:** programmatic-eda (checklist sections 1-4 and 7 done in SQL; sections 5-6 not applicable, no numeric columns yet).

---

## Dataset at a Glance

The table holds 2,447,119 rows, one row per 311 service request, keyed by `unique_key` (2,447,119 distinct, no NULLs). The extraction rule keeps every request created before 26 Nov 2026 00:00 that is either still without a close date or was closed on or after 26 May 2026. Created dates run from 2020-01-01 04:12:00 to 2026-11-25 23:59:32. Quality is acceptable: keys and daily intake are clean, but the close date, status and due date each need a defined treatment before any backlog figure is built.

Reconciliation: the row count equals the API count and the dataset page's filtered count (2,447,119). No row has a close date before 26 May 2026 (rule check passed). All 184 days from 26 May to 25 Nov have requests (daily intake 7,981 to 14,141; 25 Nov = 11,311, in line with the previous six days).

---

## Top Quality Issues

### Issue 1: Status and close date disagree on 70,898 rows (2.9%)
- **What:** 53,937 rows have status Closed but no close date (53,921 of them created over a year before the cutoff); 16,961 rows have a status other than Closed (Open 8,227, Assigned 6,423, In Progress 2,034, Pending 193, Unspecified 84) but do have a close date.
- **Impact:** Counting "open" by status gives 427,023 rows; counting by empty close date gives 463,999. The 36,976 gap equals 53,937 - 16,961.
- **Recommended action:** Define open as no close date or close date after day D, and status not Closed. Status is today's state and cannot rebuild a past day; close date can. Rows with status Closed and no close date leave the backlog and the time-to-close measures. Document the 16,961 as a limitation.
- **Owner:** Analyst (definition at the freeze stage).

### Issue 2: The unclosed tail is mostly very old
- **What:** Of 463,999 rows with no close date, 268,508 (57.9%) were created over a year before the cutoff and 365,498 (78.8%) over 90 days. Within the over-1-year group, 180,141 have status In Progress and 53,921 have status Closed.
- **Impact:** A headline open-request count describes a stale tail more than current workload. Excluding the Closed-status rows brings the unclosed total to 410,062 and the over-1-year group to 214,587. Whether the rest is real waiting work or unmaintained records cannot be decided from this table.
- **Recommended action:** Separate active backlog from the stale tail, with the age cut-offs as explicit, labelled choices. State the open-versus-stale uncertainty in the README.
- **Owner:** Analyst.

### Issue 3: `due_date` is 99.6% empty
- **What:** 2,437,759 of 2,447,119 rows have no due date (9,360 filled).
- **Impact:** The city's own due date cannot serve as the target for sub-question 2.
- **Recommended action:** Define our own target threshold and label it as our assumption.
- **Owner:** Analyst.

### Issue 4: Impossible close dates
- **What:** 1,223 rows closed before they were created (DEP 1,021, DOT 199, NYPD 3); 2 rows closed in the future (DOT 1, DSNY 1; latest 2033-03-01); 30,656 rows closed at exactly the creation time (1.55% of rows with a close date).
- **Impact:** Negative or zero durations distort time-to-close.
- **Recommended action:** Keep the rows, add a date-issue flag, exclude flagged rows from time-to-close only. Count them in the README. Check their status before finalising.
- **Owner:** Analyst.

### Issue 5: Missing and placeholder categories
- **What:** Borough is NULL on 107 rows and "Unspecified" on 4,634 (0.19% together); status has 8 values including Cancel (1 row) and Unspecified (191 rows); `location_type` is 10.9% NULL, `resolution_action_updated_date` 6.6% NULL.
- **Impact:** Minor. Borough charts need one Unspecified label.
- **Recommended action:** Map NULL borough to Unspecified in the snapshot; leave the other two columns out unless needed.
- **Owner:** Analyst.

---

## What Looks Good

- `unique_key` is complete and unique; no row-level duplicates are possible.
- Agency and agency name map one to one (16 values); five channel values; five real boroughs.
- Daily intake is continuous across all 184 days of the window with no drop at the end.
- Only 401 requests (0.02%) were closed on or after the cutoff date, so the effect of using close date instead of status for the 25 Nov backlog is small and now measured.

---

## Next Step

[x] Data is ready for the freeze stage: fix the definitions (open, backlog on a day, time to close, exception threshold, target) and write down what changed in the question and why.
[ ] Not yet resolved: whether the old In Progress records are real waiting work. State it as a limitation.
