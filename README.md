# NYC 311 Service Requests: an Operational Dashboard in Power BI

A three-page Power BI report on live NYC 311 data from NYC Open Data. It asks one operational question: how many 311 requests are waiting for a response right now, how overdue are they, and where is the backlog building up? The reader I had in mind is an operations lead overseeing 311 handling.

**Tools:** BigQuery SQL · Power BI Desktop (Import mode, DAX) · Python (data export) · Claude (Anthropic) as an AI collaborator throughout
**Dashboard type:** Operational (one in a planned series covering strategic, operational, analytical and tactical dashboards)
**Data:** NYC Open Data dataset `erm2-nwe9`, exported on 27 November 2026. Requests created up to 25 November 2026; backlog tracked daily from 26 May to 25 November 2026
**Last updated:** November 2026

> This is real city data, but a frozen copy. The dataset updates every day, so a fresh export gives slightly different counts than the ones below.

> **This project relied on AI much more heavily than my analytical dashboard did, and I want that to be visible.** Section 2 explains what Claude did, what I did, and where the SQL went beyond my level.

---

## Contents

1. [Headline findings](#1-headline-findings)
2. [How AI was used in this project](#2-how-ai-was-used-in-this-project)
3. [Dashboard preview](#3-dashboard-preview)
4. [The business question, and what changed](#4-the-business-question-and-what-changed)
5. [Data, quality issues and cleaning](#5-data-quality-issues-and-cleaning)
6. [Definitions](#6-definitions)
7. [Design decisions](#7-design-decisions)
8. [Data model](#8-data-model)
9. [Dashboard pages and findings](#9-dashboard-pages-and-findings)
10. [Validation](#10-validation)
11. [Limitations](#11-limitations)
12. [What I would do with this in a real operation](#12-what-i-would-do-with-this-in-a-real-operation)
13. [Challenges and what went wrong](#13-challenges-and-what-went-wrong)
14. [Repository structure and how to reproduce](#14-repository-structure-and-how-to-reproduce)
15. [Appendix A: SQL](#appendix-a-sql)
16. [Appendix B: DAX](#appendix-b-dax)

---

## 1. Headline findings

- **410,462 requests were open at the end of 25 November 2026.** That is 45,848 (12.6%) more than on 27 May, when the series starts at 364,614. The last week brought a small drop of 777.
- **The backlog is old rather than new.** 311,568 open requests (75.9%) have waited more than 90 days, and 214,587 of those more than a year. Only 58,751 (14.3%) are within 30 days, and 40,143 (9.8%) sit in the 31 to 90 day window I call Overdue.
- **Two agencies hold nearly half of it, and they are different problems.** DPR (119,721) and HPD (78,830) account for 48.4% of everything open. DPR's pile is 85.5% Stale. HPD's is 42.2% Stale and it carries 34,107 of the 58,751 requests that are still inside 30 days, so HPD is where the live workload is.
- **The borough barely matters; the agency does.** Every borough has between 66% and 81% of its backlog past 90 days (Bronx 66.5%, Queens 80.8%).
- **90.07% of requests created 26 May to 26 October closed within 30 days.** The median took 6.2 hours and 9 in 10 closed within 16.6 days.
- **That headline is mostly NYPD.** NYPD is 46% of the closure cohort and closes 99.94% of its requests within 30 days. Without NYPD, 81.5% close in time, the median is 84.6 hours (3.5 days) and the 90th percentile is 30.4 days.
- **Closure speed differs sharply by agency.** TLC closes 22.0% within 30 days, DCWP 48.4% and DPR 48.6%. EDC has no recorded closures among its 2,186 requests, which points to missing close dates more than slow work.
- **1,225 requests carry impossible close dates** (closed before they were created, or in the future). They are kept in the data and left out of the time-to-close measures.

---

## 2. How AI was used in this project

I used AI far more heavily on this project than on the analytical dashboard, and I want anyone reading this repository or the LinkedIn post about it to know that.

Claude (Anthropic's model, through Claude Code and claude.ai) wrote most of the technical material: the export script, the snapshot SQL, the validation queries, the DAX, the layout and settings of the three report pages, and the first drafts of the definitions, the documents in `docs/` and the written takeaways. I followed the same eight-stage workflow I use for every dashboard, with Claude using written skills for profiling, query review and dashboard specification. In the later stages Claude was also connected to the open Power BI model and ran its own check queries against it. The BigQuery side stayed manual: I ran every query myself and pasted the results back.

My part was the direction and the judgement. I picked the dashboard type and the question, ran everything in BigQuery, and looked at every page in Power BI before accepting it. When Claude offered options I chose between them: the 30-day target, using the close date rather than the status to decide what counts as open, the navy and orange colour scheme, and how much space the takeaways get. Every measure was checked against a number produced by a separate calculation before it went into a visual (section 10). That checking is the part of the process I trust most.

Working this way paid off in the result. I think the finished report is very good: the numbers reconcile, the definitions are written down, and each page answers a question an operations lead would ask.

It cost me something on the SQL side. During the SQL stage I lost the thread. Some of the queries were too complicated for me, and their level was far above my own. The daily backlog table, which pairs every request with every day it was open and counts them, and the handling of missing values in the open flag are the clearest examples. I understood what each table was for and I could check what came out of it, but I could not have written those queries myself and I could not debug them without help. Anyone asking me about this repository should hear that from me first.

On the next dashboard I want to keep the SQL at a level I can write and explain line by line, and use AI to review it instead of writing it.

`CLAUDE.md` in the repository is the instruction file the AI worked from. I left it in on purpose, so the working rules are visible too.

---

## 3. Dashboard preview

| Page | Question it answers |
|---|---|
| **1. Current load** | How many requests are open, how old are they, and is the backlog growing? |
| **2. Speed to close** | How fast do requests close against the 30-day target? |
| **3. Exceptions** | Which requests need chasing, and which records look broken? |

[Page 1: Current load] <img width="1920" height="1080" alt="Operational Dashboard Current Load" src="https://github.com/user-attachments/assets/b603d464-0f5d-4ce6-961f-52c1592e4237" />
[Page 2: Speed to close] <img width="1920" height="1080" alt="Operational Dashboard Speed to close" src="https://github.com/user-attachments/assets/6b64cefc-8244-41e6-8e6e-769407a56720" />
[Page 3: Exceptions]<img width="1920" height="1080" alt="Operational Dashboard Exceptions" src="https://github.com/user-attachments/assets/528eccf9-9730-4b56-9c2f-b7dfabdf8a05" />


Every page has an Agency and a Borough slicer (synced across pages). A date range slicer on page 1 controls the trend chart only, because the cards describe the latest day, not a chosen range.

---

## 4. The business question, and what changed

The question stayed the same from the first draft to the end:

> *How many 311 requests are waiting for a response right now, how overdue are they, and where is the backlog building up?*

What changed was how I could answer it. Everything that moved is in the change log of [`docs/nyc311-stage3-freeze.md`](docs/nyc311-stage3-freeze.md). The main points:

1. **The data source.** I planned to use the public BigQuery 311 table. It was frozen on 9 November 2021, so it cannot say anything about requests waiting now. I switched to the live NYC Open Data dataset and exported it into my own BigQuery dataset.
2. **What counts as open.** Status alone would give 427,023 open requests, and an empty close date alone would give 463,999. 70,898 rows (2.9%) disagree. Status is today's state and cannot rebuild a past day, so the close date decides and the status is used only when there is no close date. That removes 53,937 requests that are marked Closed but have no close date (99.97% of them over a year old).
3. **A single total would hide the story.** 52.3% of open requests are over a year old, so the open stock is split into Normal, Overdue and Stale and the weekly movement stays visible.
4. **The target is my own.** The city's `due_date` is empty on 99.6% of rows (9,360 of 2,447,119), so I set a 30-day target myself and label it as my assumption throughout. In the first cohort I looked at (26 May to 25 Aug) 89.5% of requests had closed within 30 days, which made it a reasonable line.
5. **The worklist covers Overdue only.** A worklist of 311,568 Stale requests is not workable, so the Stale band is shown as counts by agency and borough.
6. **Arrival patterns stayed out of scope.** My draft had a fourth sub-question about when requests arrive. I dropped it to keep three pages.
7. **The median changed at the modelling stage.** I first defined it over every request with a valid close date. That mixes old requests that happened to close after 26 May with very recent ones, so I moved it to the closure cohort, showed it in hours, and added the 90th percentile in days. Over all valid closes the figures would have been 0.308 days and 21.5 days.
8. **A takeaway was rewritten after the final check.** The page 2 text first said the median took 6.2 hours as if it described all requests. The audit showed that NYPD sets that number. The sentence now says so and gives the figures without NYPD (see section 10).

---

## 5. Data, quality issues and cleaning

### Source and extraction

NYC Open Data, dataset `erm2-nwe9` (311 Service Requests from 2010 to present). I extracted every request created before 26 November 2026 00:00 that either has no close date or was closed on or after 26 May 2026. In other words, every request that was open at any moment from 26 May onward. [`scripts/export_311_fast.py`](scripts/export_311_fast.py) pulls it from the API in slices (one per month before the window, one per day inside it), checks each slice against a count query, and stops if the slices do not add up to the total. I ran it in Google Cloud Shell and loaded the CSV with [`scripts/load_to_bigquery.sh`](scripts/load_to_bigquery.sh).

Timestamps in the source carry no time zone. I assumed New York local time. That is an inference I could not verify.

### Tables

| Table | Rows | Grain |
|---|---|---|
| `raw_requests` | 2,447,119 | One row per request. 15 text columns plus 4 date-time columns, loaded as exported |
| `fact_requests` | 2,447,119 | One row per request, with derived flags and bands |
| `fact_daily_backlog` | 53,983 | Snapshot date × agency × borough × age band (184 days, 26 May to 25 Nov) |
| `dim_agency` / `dim_borough` / `dim_age_band` | 16 / 6 / 4 | One row per member |

### What the raw data showed and what I did about it

Full profile: [`docs/nyc311-stage2-eda-findings.md`](docs/nyc311-stage2-eda-findings.md).

| Issue | What I found | What I did |
|---|---|---|
| Status and close date disagree | 53,937 rows are Closed with no close date; 16,961 have a close date but a status other than Closed (DOB 13,945, DEP 2,087, DOT 880, others 49) | Close date decides. Status is used only for requests without a close date. The 53,937 never count as open. The 16,961 stay a stated limitation |
| A very old unclosed tail | Of 463,999 rows without a close date, 268,508 (57.9%) were created over a year before the cutoff. 180,141 of those are In Progress | Kept, and shown separately as the Stale band. Whether they are real waiting work cannot be settled from this table |
| `due_date` almost empty | 99.6% empty | Not used. A 30-day target of my own replaces it |
| Impossible close dates | 1,223 rows closed before creation (DEP 1,021, DOT 199, NYPD 3); 2 closed in the future; 30,656 closed at exactly their creation time | A date-issue flag (1,225 rows) removes the first two kinds from time-to-close. Rows closed at exactly creation time are kept: they are 1.5% of valid cohort closes and do not move the headline |
| Missing and placeholder boroughs | 107 NULL and 4,634 "Unspecified" (0.19% together) | NULL mapped to "Unspecified", so boroughs show as one extra label |
| Unneeded columns | Descriptor text, address fields, channel and others | Left out of the snapshot tables, see the mapping below |

### Column mapping, raw to snapshot

| Raw column | In `fact_requests` | Transformation |
|---|---|---|
| `unique_key`, `created_date`, `closed_date`, `agency`, `complaint_type`, `status` | same names | Direct |
| `created_date` | `created_day` | Derived: the date part, for the date relationship |
| `borough` | `borough` | `INITCAP`, NULL becomes "Unspecified" |
| (derived) | `date_issue_flag` | Closed before created, or on/after 28 Nov 2026 |
| (derived) | `open_at_cutoff`, `age_days_at_cutoff`, `age_band_at_cutoff` | Open rule at 26 Nov 00:00, age in day boundaries, band label |
| (derived) | `days_to_close` | Seconds from created to closed ÷ 86,400, only when a close date exists and there is no date issue |
| (derived) | `closure_cohort_flag`, `closed_within_30d` | Created 26 May to 26 Oct without date issue; and closed within 30 days |
| `agency_name` | `dim_agency.agency_name` | Moved to the dimension |
| `descriptor`, `due_date`, `resolution_action_updated_date`, `incident_zip`, `community_board`, `open_data_channel_type`, `location_type` | dropped | Not needed for this question (`due_date` is 99.6% empty) |

---

## 6. Definitions

| Term | Definition |
|---|---|
| **Request** | One row of the table, identified by `unique_key` |
| **End of day D** | Midnight that starts the next day. For 25 Nov, that is 26 Nov 00:00:00 |
| **Open at end of D** | Created before the end of D, and either has a close date on or after the end of D, or has no close date and a status other than Closed or Cancel |
| **Age** | Calendar-day boundaries between the created date and the end of D. A request created on D has age 1 |
| **Normal** | Open, age 30 days or less |
| **Overdue** | Open, age 31 to 90 days. Overdue relative to my 30-day target, not the city's due date |
| **Stale** | Open, age over 90 days. Charts split it into 91 to 365 days and over a year |
| **Stale share** | Stale ÷ Open |
| **Change vs 7 days earlier** | Open at the latest day minus open seven days before |
| **Target** | 30 days to close. My own assumption |
| **Date-issue flag** | Close date before created date, or on or after 28 Nov 2026 |
| **Time to close** | Hours from created to closed ÷ 24, for requests with a close date and no date issue |
| **Closure cohort** | Requests created 26 May to 26 Oct 2026 without a date issue (1,688,079). Each had 30 full days to close |
| **Closed within 30 days (%)** | Cohort requests closed within 30 days ÷ all cohort requests. Requests with no close date count as not closed |
| **Median time to close (hours)** | Median of time to close × 24 over cohort requests that have a valid close date (1,604,529) |
| **90th percentile time to close (days)** | 90th percentile (inclusive) over the same requests |
| **Borough** | NULL mapped to "Unspecified" |

---

## 7. Design decisions

| Decision | Reasoning |
|---|---|
| Close date decides what is open | Status is today's state, so it cannot rebuild any past day. The close date can |
| Normal / Overdue / Stale instead of one total | Over half of the open stock is older than a year, so a single number would be dominated by that tail |
| 30-day target, set by me and labelled as such | The city's own due date is 99.6% empty |
| A pre-aggregated daily table for the hero numbers and trend | The daily table pairs each request with each day it was open: 71,170,084 pairs, aggregated to 53,983 rows. That keeps the model light, at the price that hero numbers always show the latest day and there is no snapshot-day picker |
| Request-level table kept for the worklist and the closure measures | The worklist and the time-to-close figures need individual requests |
| `Open Requests` takes the latest day in the current filter | It is a stock, not a flow: summing it across days would count the same request many times |
| Worklist covers Overdue only | 40,143 requests can be worked. 311,568 cannot |
| Date-issue rows kept, excluded from time-to-close only | Dropping them would change the open counts; keeping them in the durations would give negative times |
| Closure cohort ends 26 October | Every request in it had at least 30 full days to close, so the 30-day rate is not cut short by the export date |
| Median in hours and a 90th percentile next to it | Most requests close within a day, so days would show 0.3. The 90th percentile shows the slow tail the median hides |
| Top 15 complaint types by a rank measure | Keeps the chart readable without hard-coding a list |
| Missing closure rate shown as 0%, not blank | EDC has no closures. A blank measure made the agency disappear from the chart, which hid the finding |
| Date slicer filters the trend only | Cards and bars describe the latest day |
| Dark navy and orange theme | Chosen for a darker operations look. Bands run blue (Normal), amber (Overdue), orange and rust (Stale) |

---

## 8. Data model

A star-style model. All eight relationships are single-direction, many-to-one and active.

```
dim_agency ──────┐
dim_borough ─────┼──< fact_daily_backlog >── Dim_Date  (snapshot_date)
dim_age_band ────┤
                 └──< fact_requests      >── Dim_Date  (created_day)
```

Each dimension feeds both fact tables. `fact_requests` joins `dim_age_band` on `age_band_at_cutoff`.

| From (many) | To (one) |
|---|---|
| `fact_daily_backlog[agency]`, `fact_requests[agency]` | `dim_agency[agency]` |
| `fact_daily_backlog[borough]`, `fact_requests[borough]` | `dim_borough[borough]` |
| `fact_daily_backlog[age_band]`, `fact_requests[age_band_at_cutoff]` | `dim_age_band[age_band]` |
| `fact_daily_backlog[snapshot_date]`, `fact_requests[created_day]` | `Dim_Date[Date]` |

| Table | Role |
|---|---|
| `fact_requests` | One row per request. Worklist, closure measures. Has two calculated columns: `Days to Close Bucket` and its sort column |
| `fact_daily_backlog` | Trend and hero numbers |
| `dim_agency`, `dim_borough`, `dim_age_band` | Slicers, sorting, and the band group (Normal / Overdue / Stale) |
| `Dim_Date` | Calendar 2020-01-01 to 2026-12-31, marked as the date table. Weeks start on Monday |
| `Measure Table` | Holds all 15 measures |

All five data tables load straight from BigQuery in Import mode. Power Query only navigates to the table (project, dataset, table); there are no transformation steps, because the cleaning happens in the SQL.

**Measures** (code in [Appendix B](#appendix-b-dax))

- *Backlog:* Open Requests, Normal Requests, Overdue Requests, Stale Requests, Open Requests 7 Days Earlier, Change vs 7 Days Earlier, Stale Share, Open Requests by Day
- *Speed to close:* Closure Cohort Requests, Closed Within 30 Days, Closed Within 30 Days %, Median Time to Close (hours), P90 Time to Close (days), Complaint Type Rank
- *Exceptions:* Date Issue Requests

---

## 9. Dashboard pages and findings

### Page 1: Current load

Six cards (Open requests as the hero, then Normal, Overdue, Stale, Stale share and the change against 18 November), a stacked area chart of open requests by age band, and stacked bars by agency and by borough.

Open requests have risen from 364,614 on 27 May to 410,462 on 25 November, a 12.6% increase. Across the 184 days the daily count ranged between 359,872 and 412,687, with no day-to-day move above 3,845.

By agency (top eight; the other eight agencies add up to 11,452 open requests, 72% of them Stale):

| Agency | Open | Normal | Overdue | Stale | Stale share |
|---|---|---|---|---|---|
| DPR | 119,721 | 4,395 | 12,968 | 102,358 | 85.5% |
| HPD | 78,830 | 34,107 | 11,454 | 33,269 | 42.2% |
| TLC | 50,911 | 2,824 | 5,136 | 42,951 | 84.4% |
| DOHMH | 41,762 | 4,122 | 3,612 | 34,028 | 81.5% |
| EDC | 37,786 | 391 | 940 | 36,455 | 96.5% |
| DOT | 34,873 | 5,695 | 3,403 | 25,775 | 73.9% |
| DSNY | 19,556 | 2,441 | 913 | 16,202 | 82.8% |
| DEP | 15,571 | 2,542 | 730 | 12,299 | 79.0% |
| Other 8 agencies | 11,452 | 2,234 | 987 | 8,231 | 71.9% |
| **All** | **410,462** | **58,751** | **40,143** | **311,568** | **75.9%** |

By borough:

| Borough | Open | Normal | Overdue | Stale | Stale share |
|---|---|---|---|---|---|
| Brooklyn | 118,460 | 18,224 | 12,522 | 87,714 | 74.0% |
| Queens | 116,624 | 10,823 | 11,550 | 94,251 | 80.8% |
| Manhattan | 99,373 | 14,529 | 9,189 | 75,655 | 76.1% |
| Bronx | 52,207 | 13,193 | 4,309 | 34,705 | 66.5% |
| Staten Island | 20,944 | 1,787 | 2,276 | 16,881 | 80.6% |
| Unspecified | 2,854 | 195 | 297 | 2,362 | 82.8% |

Two readings follow from this. First, DPR and HPD are the two largest piles but not the same kind of problem: HPD has 34,107 requests within 30 days, DPR has 4,395. Second, EDC (96.5% Stale) and OSE (963 open, all Stale) look more like records nobody closes than like waiting work, though the data cannot prove that.

### Page 2: Speed to close

Four cards (Closed within 30 days, median in hours, 90th percentile in days, cohort size), bars for the share closed within 30 days by agency and for the 15 largest complaint types, and a column chart of how long closed requests took.

Time to close for the 1,604,529 cohort requests that have a valid close date:

| Time to close | Requests | Share |
|---|---|---|
| Under 1 day | 993,275 | 61.9% |
| 1 to 7 days | 317,360 | 19.8% |
| 7 to 30 days | 209,753 | 13.1% |
| 30 to 90 days | 76,719 | 4.8% |
| Over 90 days | 7,422 | 0.5% |
| **Closed within 30 days (first three rows)** | **1,520,388** | **94.8%** |

Closed within 30 days, by agency (closure cohort, created 26 May to 26 Oct):

| Agency | Cohort requests | Closed within 30 days | Share |
|---|---|---|---|
| NYPD | 783,320 | 782,831 | 99.9% |
| HPD | 290,358 | 246,094 | 84.8% |
| DSNY | 145,990 | 141,053 | 96.6% |
| DOT | 117,294 | 103,813 | 88.5% |
| DEP | 108,925 | 104,889 | 96.3% |
| DPR | 88,351 | 42,899 | 48.6% |
| DOB | 54,853 | 40,983 | 74.7% |
| DOHMH | 41,265 | 23,926 | 58.0% |
| DHS | 26,383 | 24,445 | 92.7% |
| TLC | 16,700 | 3,680 | 22.0% |
| DCWP | 10,235 | 4,954 | 48.4% |
| OOS | 2,086 | 727 | 34.9% |
| EDC | 2,186 | 0 | 0.0% |
| OTI | 133 | 94 | 70.7% |
| **All** | **1,688,079** | **1,520,388** | **90.07%** |

3-1-1 and OSE have no requests in the cohort.

The cohort total is 1,688,079, of which 1,520,388 closed within 30 days. The other 167,691 were either closed later (84,141 with a close date over 30 days) or have no close date at all (83,550, or 4.95% of the cohort). Among requests that do have a close date, 94.76% closed within 30 days.

The largest complaint types are mostly fast: Illegal Parking (271,059 requests, 99.96% within 30 days), Noise - Residential (163,286, 99.94%) and Blocked Driveway (80,094, 99.93%). The slow ones among the 15 largest are Damaged Tree (29,696 requests, 65.4%), Plumbing (36,494, 83.3%) and Unsanitary Condition (67,938, 84.1%).

One more pattern I could not explain. Requests created in the six weekly cohorts from 6 July to 16 August closed within 30 days at 87.3% to 88.7%, against 90.1% to 91.5% in every other week. HPD drives most of it (76.7% for requests created 6 July to 23 August, against 88.2% in the rest of the window), with DHS (85.1% against 95.0%) and DOB (70.2% against 77.2%) also lower. The data does not say whether that is slower work or later entry of close dates, so I left it off the dashboard and noted it here.

### Page 3: Exceptions

Three cards (Overdue, Stale, date issues), a worklist table of the 40,143 Overdue requests sorted by age (oldest first), Overdue requests by agency and by borough, and a table of Stale counts by agency with totals.

- DPR (12,968) and HPD (11,454) hold 60.8% of the Overdue requests, and the top five agencies (DPR, HPD, TLC, DOHMH, DOT) hold 91%.
- By borough, Overdue splits into Brooklyn 12,522, Queens 11,550, Manhattan 9,189, Bronx 4,309, Staten Island 2,276 and Unspecified 297.
- The worklist starts with requests exactly 90 days old. The first rows are TLC for-hire vehicle complaints still In Progress. They turn Stale the next day and join the 311,568 already there.
- 1,225 requests have impossible close dates (1,223 closed before they were created, 2 in the future). Two of them are among the open requests.

---

## 10. Validation

Every measure was checked against an independent number before it went into a visual, and the expected value was written down before the check ran. The full records are in [`docs/nyc311-stage5-validation.md`](docs/nyc311-stage5-validation.md) (snapshot tables) and [`docs/nyc311-final-validation.md`](docs/nyc311-final-validation.md) (the model and the report).

**Snapshot tables (BigQuery).**

| Check | Expected | Observed |
|---|---|---|
| `fact_requests` rows and distinct keys | 2,447,119 | 2,447,119 and 2,447,119 |
| Open at the cutoff | 410,462 | 410,462 |
| Normal / Overdue / Stale | 58,751 / 40,143 / 311,568 | same |
| Date-issue rows | 1,225 | 1,225 |
| Weekly open series, 27 values | equal to the exploratory query | 27 of 27 |
| 30-day closure from the flags vs a separate raw-table formulation | identical | 1,520,388 of 1,688,079 (90.07%) in both |
| Orphans on six fact-to-dimension joins | 0 | 0 |

The exploratory queries share my open definition, so a match shows the SQL implements the definition, not that the definition is right.

**Power BI model.** All reference measures reproduce the BigQuery numbers: 410,462 open, the three bands, a change of -777 against 411,239 on 18 November, 75.9% Stale, the cohort of 1,688,079, 90.07% closed within 30 days, 1,225 date issues, and a median of 0.2595 days (6.23 hours) with a 90th percentile of 16.625 days, both confirmed in BigQuery.

**Final audit (28 November).**

- I rebuilt the open count from request rows for each of the 184 days and compared it with the daily table. There were 0 mismatches, with a largest difference of 0. The same comparison on all 277 agency × borough × band cells at the cutoff also had 0 mismatches.
- The daily series has all 184 days and no jump above 3,845 in a day.
- All 26 field references in the report files exist in the model, and every measure has a description.
- Requests closed at exactly their creation time (24,658 of 1,604,529 cohort closes, 1.5%) move the median from 6.23 to 6.70 hours and the 90th percentile from 16.62 to 16.86 days. The headline does not change.
- **The audit changed a takeaway.** NYPD closes 782,858 of the 1,604,529 cohort requests, with a median of 1.4 hours, so it sets the overall median and 90th percentile. Without NYPD, the median is 84.55 hours, the 90th percentile 30.45 days, on 821,671 requests. I confirmed those three numbers in BigQuery, and the page 2 text now says it.

**Mistakes caught along the way.**

- The query review found that the open flag would silently be NULL for exactly the 53,937 finished-but-undated requests, because of how SQL treats NULL in an OR. It is wrapped in `COALESCE`. Full review: [`docs/nyc311-query-review.md`](docs/nyc311-query-review.md).
- The closure measure returned blank, not 0%, for EDC. That removed EDC from the agency chart. Fixed with `COALESCE`.
- The time-to-close chart first showed a bar of 83,550 labelled "(Blank)": requests with no close date. I filtered it out and corrected the chart title.
- A visual type I named in the report files did not exist, so Power BI showed an error box instead of the chart. I switched to the correct type.

---

## 11. Limitations

- **Old In Progress records.** 180,141 requests over a year old are marked In Progress. Whether they are real waiting work or unmaintained records cannot be decided from the data. It decides whether the headline backlog is a workload or partly a clean-up job.
- **Status and close date disagree on 16,961 requests** (a close date but a status other than Closed). I trust the close date. If all of them were truly open, the backlog could be at most about 4% higher.
- **Impossible and zero-length close dates.** 1,225 requests have close dates before creation or in the future, and 30,656 closed at exactly their creation time.
- **Some agencies rarely record closures.** In the closure cohort, 100% of EDC requests (2,186) have no close date, as do 75.1% of TLC's (12,547 of 16,700) and 36.6% of DPR's (32,299 of 88,351). Their open counts and closure rates partly reflect missing closures.
- **This is a window, not all 311 traffic.** It holds requests that were open at some point from 26 May onward, so agency shares describe the window only.
- **The closure measures only cover requests that have closed.** They understate the true time for slow requests. Open requests count as not closed within 30 days, which lowers the rate for agencies that rarely record closures.
- **One 30-day target for every complaint type.** It is a simplification of mine, not an agency standard.
- **Timestamps are assumed to be New York local time.** I could not verify it.
- **Static snapshot.** The data was exported on 27 November 2026 and does not refresh. The cards always show the latest day, 25 November, and there is no snapshot-day picker.
- **An unexplained dip.** Closure within 30 days fell for requests created from early July to mid-August, mostly because of HPD (section 9).

---

## 12. What I would do with this in a real operation

These are questions to test, because the data cannot answer them.

1. **Treat HPD and DPR differently.** HPD's 34,107 requests inside 30 days are live work that a team can move. DPR's 102,358 Stale requests need a records review first, to see which are still real.
2. **Audit closure recording at EDC, OSE and TLC before counting them as workload.** EDC has 37,786 open requests and no closure in its cohort at all. OSE has 963 open, all Stale. TLC has 50,911 open, 84.4% Stale, and 75.1% of its cohort has no close date.
3. **Work the Overdue list before it rolls over.** The worklist is sorted oldest first. Requests at exactly 90 days become Stale the next day, so the top of that list is where a day of effort changes the most.
4. **Set targets per complaint type.** A single 30-day line puts a noise complaint and a tree repair on the same scale.
5. **For a daily refresh,** replace the range join in the daily table with a per-request open-interval expansion. The current version is fine for a one-off snapshot but would be slow to rebuild every day.

---

## 13. Challenges and what went wrong

- **The SQL was beyond me.** This is the main one, and it is described in section 2.
- **Deciding what "open" means.** The status column and the close date contradict each other on 2.9% of rows. The decision took longer than any query, and it is the single choice that most changes the headline number.
- **Size.** 2.4 million requests make a 226 MB report file, which is above GitHub's 100 MB limit, so the repository holds the Power BI project folders (report and model definitions) and not the `.pbix`.
- **Building the pages as files.** The three pages were written as report definition files, not dragged together in Power BI. Power BI does not reload those files while it is open, so every round of changes meant closing the report without saving and reopening it. It also meant a few mistakes (a wrong visual type, an extra subtitle on the trend chart, numbers abbreviated to "410K") that I only saw after reopening.
- **A strong headline that was mostly one agency.** The first version of the page 2 takeaway read well and was misleading. The final audit caught it (section 10).

---

## 14. Repository structure and how to reproduce

```
.
├── README.md
├── CLAUDE.md                           # instruction file the AI worked from
├── Operational Dashboard.pbip          # Power BI project (open this)
├── Operational Dashboard.Report/       # report pages and visuals
├── Operational Dashboard.SemanticModel/ # model: tables, relationships, measures
├── docs/
│   ├── nyc311-stage2-eda-findings.md
│   ├── nyc311-stage3-freeze.md         # definitions and change log
│   ├── nyc311-dashboard-specification.md
│   ├── nyc311-query-review.md
│   ├── nyc311-stage5-validation.md
│   └── nyc311-final-validation.md
├── images/                             # page screenshots
├── scripts/
│   ├── export_311_fast.py              # API export, run in Cloud Shell
│   └── load_to_bigquery.sh             # creates the dataset and loads the CSV
└── sql/
    ├── 01_fact_and_dims.sql
    └── 02_fact_daily_backlog.sql
```

**The `.pbip` does not contain the data.** Power BI stores the imported data in a cache that I did not commit, so the report needs the five tables in a BigQuery project you can read. To rebuild from source:

1. In Google Cloud, pick a project with BigQuery enabled and open Cloud Shell. Upload `scripts/export_311_fast.py` and run `python3 export_311_fast.py`. It writes `nyc311_raw.csv` and prints the row count it expects. The API serves live data, so the count will differ slightly from my 2,447,119.
2. Edit the project ID at the top of `scripts/load_to_bigquery.sh` and run it. It creates the dataset `nyc311_operational` in the **US** location and loads the CSV into `raw_requests` with an explicit schema (four DATETIME columns, the rest text).
3. In `sql/01_fact_and_dims.sql` and `sql/02_fact_daily_backlog.sql`, replace `lucky-wonder-509711-c4` with your project ID. Run `01` first, then `02`. The daily table is the heavy one, because it pairs every request with every day it was open.
4. Open `Operational Dashboard.pbip` in Power BI Desktop. In Power Query, change the project name in the first navigation step of each of the five tables (`dim_age_band`, `dim_agency`, `dim_borough`, `fact_daily_backlog`, `fact_requests`) and refresh.
5. Compare against the reference numbers in section 10. They match my export exactly. With a fresh export expect small differences. The cutoff and cohort dates in the SQL are fixed, so only the data underneath moves.

---

## Appendix A: SQL

<details>
<summary>Export and load commands</summary>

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

`scripts/export_311_fast.py` is the Python export (see section 5).

</details>

<details>
<summary><code>sql/01_fact_and_dims.sql</code>: fact_requests and the three dimensions</summary>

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

</details>

<details>
<summary><code>sql/02_fact_daily_backlog.sql</code>: the daily backlog snapshot</summary>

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

</details>

<details>
<summary>Check query: median and 90th percentile without NYPD</summary>

Expected 84.55 hours, 30.45 days and 821,671 rows. Observed: 84.5514 hours, 30.4493 days, 821,671.

```sql
SELECT DISTINCT PERCENTILE_CONT(days_to_close, 0.5) OVER () * 24 AS median_hours, PERCENTILE_CONT(days_to_close, 0.9) OVER () AS p90_days, COUNT(*) OVER () AS n FROM `lucky-wonder-509711-c4.nyc311_operational.fact_requests` WHERE closure_cohort_flag AND days_to_close IS NOT NULL AND agency <> 'NYPD'
```

</details>

---

## Appendix B: DAX

<details>
<summary>All 15 measures</summary>

```dax
// Requests open at the end of the latest snapshot day in the current date filter (semi-additive: never summed across days). Source: fact_daily_backlog.
Open Requests =
VAR LastDay =
    CALCULATE(
        MAX(fact_daily_backlog[snapshot_date]),
        REMOVEFILTERS(dim_agency),
        REMOVEFILTERS(dim_borough),
        REMOVEFILTERS(dim_age_band)
    )
RETURN
    CALCULATE(
        SUM(fact_daily_backlog[open_requests]),
        Dim_Date[Date] = LastDay
    )

// Open requests aged 1-30 days on the latest day in view.
Normal Requests = CALCULATE([Open Requests], dim_age_band[band_group] = "Normal")

// Open requests aged 31-90 days on the latest day in view.
Overdue Requests = CALCULATE([Open Requests], dim_age_band[band_group] = "Overdue")

// Open requests aged over 90 days on the latest day in view.
Stale Requests = CALCULATE([Open Requests], dim_age_band[band_group] = "Stale")

// Open requests at the end of the day 7 days before the latest day in view.
Open Requests 7 Days Earlier =
VAR LastDay =
    CALCULATE(
        MAX(fact_daily_backlog[snapshot_date]),
        REMOVEFILTERS(dim_agency),
        REMOVEFILTERS(dim_borough),
        REMOVEFILTERS(dim_age_band)
    )
RETURN
    IF(
        NOT ISBLANK(LastDay),
        CALCULATE(
            SUM(fact_daily_backlog[open_requests]),
            Dim_Date[Date] = LastDay - 7
        )
    )

// Open requests on the latest day minus 7 days earlier. Negative means the backlog shrank. Blank when the earlier day is outside the snapshot window.
Change vs 7 Days Earlier =
VAR PriorWeek = [Open Requests 7 Days Earlier]
RETURN
    IF(NOT ISBLANK(PriorWeek), [Open Requests] - PriorWeek)

// Stale requests as a share of open requests on the latest day in view.
Stale Share = DIVIDE([Stale Requests], [Open Requests])

// Requests in the closure cohort (created 26 May to 26 Oct 2026, so each had at least 30 days to close).
Closure Cohort Requests = CALCULATE(COUNTROWS(fact_requests), fact_requests[closure_cohort_flag] = TRUE())

// Closure cohort requests closed within 30 days of creation.
Closed Within 30 Days = CALCULATE(COUNTROWS(fact_requests), fact_requests[closure_cohort_flag] = TRUE(), fact_requests[closed_within_30d] = TRUE())

// Share of the closure cohort closed within 30 days (target 30 days is our own assumption).
Closed Within 30 Days % = DIVIDE(COALESCE([Closed Within 30 Days], 0), [Closure Cohort Requests])

// Median days_to_close x 24 over closure cohort requests that have a close date.
Median Time to Close (hours) =
CALCULATE(
    MEDIAN(fact_requests[days_to_close]),
    fact_requests[closure_cohort_flag] = TRUE(),
    NOT ISBLANK(fact_requests[days_to_close])
) * 24

// 90th percentile (inclusive) of days_to_close over closure cohort requests that have a close date.
P90 Time to Close (days) =
CALCULATE(
    PERCENTILE.INC(fact_requests[days_to_close], 0.9),
    fact_requests[closure_cohort_flag] = TRUE(),
    NOT ISBLANK(fact_requests[days_to_close])
)

// Requests closed before they were created, or closed on/after 28 Nov 2026.
Date Issue Requests = CALCULATE(COUNTROWS(fact_requests), fact_requests[date_issue_flag] = TRUE())

// Requests open at the end of each day on the axis. Use on trend charts only: it is not meant to be summed across days (the daily table repeats each open request once per day it was open). Source: fact_daily_backlog.
Open Requests by Day = SUM(fact_daily_backlog[open_requests])

// Rank of a complaint type by number of closure cohort requests within the current filters (1 = most requests). Used only to keep the 15 largest complaint types on the page 2 chart.
Complaint Type Rank =
IF(
    NOT ISBLANK([Closure Cohort Requests]),
    RANKX(
        ALLSELECTED(fact_requests[complaint_type]),
        [Closure Cohort Requests],
        ,
        DESC,
        Dense
    )
)
```

</details>

<details>
<summary>Calculated columns and the date table</summary>

On `fact_requests`:

```dax
Days to Close Bucket Order =
VAR d = fact_requests[days_to_close]
RETURN IF(ISBLANK(d), BLANK(), SWITCH(TRUE(), d < 1, 1, d < 7, 2, d <= 30, 3, d <= 90, 4, 5))

Days to Close Bucket =
VAR d = fact_requests[days_to_close]
RETURN IF(ISBLANK(d), BLANK(), SWITCH(TRUE(), d < 1, "Under 1 day", d < 7, "1 to 7 days", d <= 30, "7 to 30 days", d <= 90, "30 to 90 days", "Over 90 days"))
```

`Days to Close Bucket` is sorted by `Days to Close Bucket Order`.

The date table, `Dim_Date`:

```dax
Dim_Date =
ADDCOLUMNS(
    CALENDAR(DATE(2020,1,1), DATE(2026,12,31)),
    "Year", YEAR([Date]),
    "Month Number", MONTH([Date]),
    "Month Name", FORMAT([Date], "MMM"),
    "Year-Month", FORMAT([Date], "YYYY-MM"),
    "Week Start", [Date] - WEEKDAY([Date], 2) + 1,
    "Day of Week Number", WEEKDAY([Date], 2),
    "Day of Week", FORMAT([Date], "ddd"),
    "Is Weekend", IF(WEEKDAY([Date], 2) >= 6, "Weekend", "Weekday")
)
```

</details>

---

## Author

**Jan Pruszczyński**, Warsaw · [LinkedIn](https://www.linkedin.com/in/jan-pruszczynski) · [GitHub](https://github.com/JanPruszczynski)
