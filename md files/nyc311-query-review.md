# Query Review: NYC 311 snapshot SQL (01_fact_and_dims.sql, 02_fact_daily_backlog.sql)

**Reviewer:** Claude (reviewed by hand against references/sql_anti_patterns.md; sql_lint.py used for syntax and style only)
**Date:** 2026-11-28
**Engine:** BigQuery (standard SQL, scripting with DECLARE)
**Tables built:** fact_requests, dim_agency, dim_borough, dim_age_band, fact_daily_backlog

## Correctness

| # | Finding | Severity | Location | Resolution |
|---|---|---|---|---|
| 1 | Three-valued logic: for a request with no close date and status Closed, `(closed_date IS NULL AND status NOT IN (...)) OR closed_date >= cutoff` evaluates to FALSE OR NULL = NULL, not FALSE. The flag would silently be NULL for exactly the 53,937 finished-but-undated requests | HIGH | open_at_cutoff in fact_requests | Wrapped in COALESCE(..., FALSE). Same wrapping on date_issue_flag and closed_within_30d |
| 2 | DATETIME_DIFF(unit DAY) counts day boundaries, so a request created on 25 Nov has age 1 at the cutoff | LOW | age_days_at_cutoff, age_days | Intended and documented in the freeze definitions; matches the exploratory Query 4 |
| 3 | In fact_daily_backlog the open test is inside the JOIN condition; in the join, a NULL closed_date makes the first OR branch NULL, which is treated as not true, and the second branch carries the case | LOW | open_pairs | Correct as written, no change |
| 4 | Status is today's state. It is used only for requests with no close date | LOW | both scripts | Documented in the freeze log |

**Overall correctness verdict:** PASS, pending the reconciliation checks (row counts and the 410,462 reference).

## Performance

| # | Finding | Severity | Estimated impact | Recommendation |
|---|---|---|---|---|
| 1 | Range join of 184 days against 2,447,119 requests (about 450 million comparisons, 70 million or so matching pairs before aggregation) | MED | One run of a few minutes at most in BigQuery; nothing to tune for a one-off snapshot | Keep; if it ever needs to refresh daily, switch to a per-request open-interval expansion |
| 2 | Raw table has no partitioning or clustering | LOW | Every script scans the referenced columns in full | Not worth changing for a 500 MB table |

**EXPLAIN / profile reviewed?** No (not available to the reviewer; the BigQuery job details can be read after the run).
**Estimated scan size:** not measured. The raw table is a few hundred MB; the scripts read only 5 to 10 of its 15 columns.

## Style and maintainability

| # | Finding | Severity | Resolution |
|---|---|---|---|
| 1 | `SELECT *` in the age-band dimension and `base.*` in a CTE | LOW | Replaced with explicit column lists |
| 2 | Band thresholds (30, 90, 365) appear in three places | LOW | Commented; a stage 5 check compares the bands in fact_requests, fact_daily_backlog and dim_age_band |
| 3 | The alias `day` collided visually with the DAY keyword | LOW | Renamed to snapshot_date |
| 4 | Frozen constants repeated as literals | LOW | Moved to DECLARE variables at the top of each script |

## Anti-patterns checked (references/sql_anti_patterns.md)

- [ ] Implicit type conversion: none (DATETIME compared with DATETIME)
- [ ] NULL comparison error: none; COALESCE added where three-valued logic mattered (see correctness 1)
- [ ] Aggregate without GROUP BY: none
- [x] Fan-out join: present in fact_daily_backlog by design. It is a range join counted per (day, request), not a key join, and the result is aggregated. No dimension joins exist in the SQL
- [ ] NOT IN with a subquery: none (literal list; status has no NULLs)
- [ ] USING, SELECT * (fixed), function on a filtered column, correlated subquery, unbounded cross join, ORDER BY in a CTE: none
- [x] DISTINCT: used in dim_agency and dim_borough on purpose. dim_agency would produce duplicate agency rows if one agency had two names; stage 2 showed 16 agency codes and 16 code-and-name pairs
- [ ] Nested subqueries over 3 levels: none
