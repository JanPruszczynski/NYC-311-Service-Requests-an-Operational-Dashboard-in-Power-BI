# NYC 311 operational dashboard: final validation (28 Nov 2026)

Run against the open model (Import mode, snapshot frozen at the export of 27 Nov 2026, cutoff end of 25 Nov 2026). Every check below was run in the semantic model with DAX, either on the measures or on the request-level rows of `fact_requests`. The one exception is the ex-NYPD median and 90th percentile, which were also confirmed in BigQuery (section 4).

## 1. What was checked and what came out

| Check | Expected | Result |
|---|---|---|
| All reference measures (open, bands, change, stale share, cohort, within 30 days, median, P90, date issues) | The values frozen in stage 5 | All match (410,462; 58,751 / 40,143 / 311,568; -777; 75.9%; 1,688,079; 1,520,388 = 90.07%; 0.2595 d = 6.23 h; 16.625 d; 1,225) |
| Band identity | Normal + Overdue + Stale = Open | 58,751 + 40,143 + 311,568 = 410,462 |
| Daily table vs request level, all 184 days (`created_date < D+1` and closed on/after D+1, or no close date and status not Closed/Cancel, counted from `fact_requests`, compared with `SUM(open_requests)` for the same day) | 0 mismatching days | 184 days tested, 0 mismatches, largest difference 0 |
| Same comparison per agency x borough x band cell at the cutoff | 0 mismatching cells | 277 cells on each side, 0 mismatches, both sum to 410,462 |
| Orphans, duplicate keys, impossible flags | None | None found |
| Daily series scan | No gaps, no jumps | 184 of 184 days present, range 359,872 to 412,687, largest one-day move 3,845 (18 Oct), nothing else above 3,000 |
| Field references in the report files | Every field exists in the model | 26 distinct references, 0 missing |
| Relationships | Single direction, many to one, active | 8 of 8 |
| Measure descriptions and formats | Present | 15 of 15 |

The daily-table and cell-level comparisons are independent of the BigQuery SQL: they rebuild the open count from request rows and compare it with the snapshot table the SQL produced.

## 2. Findings

**Zero-duration closes do not move the headline.** 30,656 requests close at exactly their creation time, 24,658 of them in the valid closure cohort (1.5% of 1,604,529). Without them the median goes from 6.23 to 6.70 hours, the P90 from 16.62 to 16.86 days, and the share closed within 30 days among requests that have a close date from 94.76% to 94.67%.

**The cohort has 83,550 requests with no close date (4.95% of 1,688,079).** They count as not closed within 30 days. That is why the headline is 90.07%, while 94.76% of the requests that do have a close date closed within 30 days. EDC (2,186), TLC (12,547 of 16,700 = 75.1%) and DPR (32,299 of 88,351 = 36.6%) account for most of the gap in relative terms; HPD has 16,335, DOT 7,245 and DOHMH 5,219. The freeze document quoted 73% for TLC and 32% for DPR. Those most likely came from the shorter cohort of the freeze session (26 May to 25 Aug, an inference I did not re-run), so the README uses the final cohort figures and says which population they describe.

**The median and the P90 are mostly an NYPD result.** NYPD is 783,320 of the 1,688,079 cohort requests (46%) and 782,858 of the 1,604,529 valid closes, with a median of 1.4 hours. Without NYPD: median 84.6 hours (3.5 days), P90 30.4 days, 737,557 of 904,759 closed within 30 days = 81.52%. These ex-NYPD figures were computed in DAX on request rows and then confirmed in BigQuery (section 4).

**Closure within 30 days dipped for requests created in July and August.** Six weekly cohorts starting 6 July to 10 August sit between 87.3% and 88.7%, against 90.1% to 91.5% in every other week. The agency split for 6 July to 23 August against the rest of the window: HPD 76.7% vs 88.2%, DHS 85.1% vs 95.0%, DOB 70.2% vs 77.2%, DOT 86.7% vs 89.4%. NYPD, DSNY, DEP and DPR barely move. The data does not say why; it could be real slower work or later close-date entry. It is a limitation to mention, not a defect.

**Windowing does not bias the open series (inferred from the extraction rule).** Requests created before 26 May and closed before 26 May are not in the table, but they would not be open on any day from 26 May either, so the daily open counts are complete.

## 3. Takeaway claims re-checked

Arithmetic verified from model values: 45,848 and 12.6% growth since 27 May (364,614 to 410,462); DPR 119,721 + HPD 78,830 = 198,551 = 48.4% of open (stated as 48%); DPR 12,968 + HPD 11,454 = 60.8% of Overdue (61%) and the top five agencies 91%; NYPD 99.94% (782,831 of 783,320); other agencies 81.5%; 96.5% and 100% stale for EDC and OSE; borough range 66% to 81%.

## 4. BigQuery check of the ex-NYPD median and P90

Expected values were written down before running. In BigQuery:

```sql
SELECT DISTINCT PERCENTILE_CONT(days_to_close, 0.5) OVER () * 24 AS median_hours, PERCENTILE_CONT(days_to_close, 0.9) OVER () AS p90_days, COUNT(*) OVER () AS n FROM `lucky-wonder-509711-c4.nyc311_operational.fact_requests` WHERE closure_cohort_flag AND days_to_close IS NOT NULL AND agency <> 'NYPD'
```

Expected: median 84.55 hours, P90 30.45 days, n = 821,671.

Result (28 Nov 2026): median 84.5513888888889 hours, P90 30.449305555555558 days, n = 821,671. All three match the DAX values, so the sentence on page 2 ("without NYPD the median is 84.6 hours, the 90th percentile 30.4 days") is verified.
