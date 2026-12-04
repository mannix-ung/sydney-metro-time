# Sydney Metro Punctuality
**Dashboard:** [Sydney Metro Reliability on Tableau Public](https://public.tableau.com:9443/views/SydneyMetropunctuality/SydneyMetropunctuality?:language=en-GB&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link)
How punctual is Sydney Metro, and when and where do delays happen?

This project analyses three months of real-time Sydney Metro North West Line data
(April–June 2022, Tallawong to Chatswood) published by Transport for NSW.

> **Status: v2 complete:** SQL analysis and Tableau dashboard.

## v2: SQL analysis (Dec 2026)
v2 rebuilds the analysis in a SQLite database. Cleaning is done with SQL views, the analysis uses joins, CTEs and window functions (LAG, RANK, rolling averages), and the results are exported to CSV for a Tableau dashboard.

After cleaning and removing suspect days: 274,048 arrivals over 77 days, **92.7%** within 1 minute of the timetable, **97.9%** within 5 minutes, and only **1.6%** more than a minute late.

### Findings for operations
1. **Epping northbound trains arrive early and wait.** Going towards Tallawong, only 15.7% of trains arrive at Epping on time and 82.4% arrive more than a minute early. But 96.7% depart on time, so Epping is working as a timing point: trains get there early and wait for their departure time. Operations could review whether this buffer is needed. Cutting it would speed up northbound journeys, and if it stays, the timetable could show the real arrival time.
2. **Weekday evenings are the least reliable time.** On weekdays, on-time drops from 93.6% at 7pm to 88.9% at 8pm and 86.9% at 11pm, while Friday and Sunday evenings stay around 95–96%. The data doesn't show why, so I'd compare this against evening incident or maintenance logs.
3. **A few bad data days can change the conclusion.** 20 June has no arrival or departure times, and 10 days look like they were compared against the wrong timetable (the whole day is shifted by more than 90 seconds). Before I removed them, Saturday looked like the worst day (80.5% on time); after, it was 90.9% and every day type was 91–96%. Any reliability report should check the feed against the timetable that was actually running.

## Data

- **Source:** [Transport for NSW Open Data Hub](https://opendata.transport.nsw.gov.au/),
  *Historical GTFS and GTFS Realtime* dataset (Creative Commons Attribution licence).
- **Period:** 1 April – 30 June 2022. No data was available for 9–10 April and 26 June.
- **Size:** each raw day is about 2.6 million rows (~100 MB zipped), because the feed
  records a fresh prediction for every upcoming stop every few seconds. The download
  script keeps only the **last prediction for each trip at each stop**, which shrinks a
  day to about 4,500 rows (~360,000 rows for the whole period).

## v1 findings (pandas)

Based on 89 days of real-time data (1 Apr – 30 Jun 2022): about 26,500 trips and 297,000 arrivals after cleaning.

- **Metro is very punctual.** After cleaning, **89.6%** of arrivals are within 1 minute of the timetable
  and **95.0%** within 5 minutes. When trains are off, they're about twice as likely to be early
  (6.8% by more than a minute) as late (3.6%).
- **Trains generally run slightly early.** The median arrival is about **25 seconds ahead of schedule**,
  and this barely ever changes through the day.

  ![Median delay by hour](figures/median_delay_by_hour.png)

- **Stationary time is fixed.** Doors stay open for about **56 seconds** at every station, so Stationary
  time doesn't explain delays.
- **6.4% of trips were mis-matched in the feed.** 1,699 trips were shifted by about 4 minutes
  (one peak-hour headway) with almost no variation between stops. This is trains being matched to the incorrect timetable 
  slot and is not actually a delay. These cluster on a few days (up to about half of all trips on 7 April) 
  and were removed before calculating punctuality. Almost all are on weekdays, when peak trains run every 4 
  minutes (Fridays worst, weekends almost none), which supports the headway explanation.

  ![Delay distribution showing ±4 minute bumps](figures/delay_distribution.png)

- **Real disruptions are rare but severe.** On the evening of 19 April, four trips ran about
  1–2 hours late, with the same delay at every stop, which means the trains were held.
- **Trip counts depend on the day type:** about 346 trips on weekdays, 375 on Fridays,
  fewer on weekends, and public holidays run a Sunday timetable.

## Limitations

- **One line, one season.** The data covers only the Metro North West Line (Tallawong to
  Chatswood) for April–June 2022, the last period the historical archive holds for Metro.
- **Predictions, not confirmed arrivals.** The feed records predictions, not actual arrival
  times. I use the last prediction for each stop as the best available estimate.
- **The mis-match filter is a judgement call.** Trips are flagged when their average delay is
  150–300 seconds (early or late) with a standard deviation under 60 seconds. These thresholds
  come from the histogram and the 4-minute peak headway, not from an official definition.
- **Missing days.** 9–10 April and 26 June had no usable data.
- **Suspect days (v2).** 20 June (no times) and 10 days with a whole-day shift of more than 
    90 seconds were excluded. I couldn't confirm trackwork or special timetables on those dates, 
    so they're "suspected" timetable mismatches.

## What I'd do next

- Test how sensitive the punctuality figures are to the mis-match thresholds (e.g. 120–360 seconds).
- Find out what caused the disruption days (19 April evening, mid-May, 1 June, 24 June).
- Compare Metro with Sydney Ferries, which the same archive also covers.

## How this was built

 I chose the questions, ran and checked every step, and then rewrote the core functions (the daily reduction
and the mis-matched trip detection) myself so that I can explain all of the code.
I used Claude (an AI assistant) as a coding assistant and tutor on this project.

## How to run it

1. Install the requirements: `pip install -r requirements.txt`
2. Get a free API key from the [Transport for NSW Open Data Hub](https://opendata.transport.nsw.gov.au/)
   and put it in a file called `.env`:
   ```
   TFNSW_API_KEY=your_key_here
   ```
3. Download and reduce the data: `python download_metro.py`
   (takes a while; it's safe to stop and re-run)
4. Open `table.ipynb` to see the v1 analysis.
5. Build the database: `python build.py`
6. Export the SQL results: `python export.py`
7. Open `analysis.ipynb` to see the v2 checks and findings.
   
## Files

| File | What it does |
|---|---|
| `probe_historical.py` | Checks which dates in the archive actually contain data |
| `download_metro.py` | Downloads April–June 2022 and shrinks each day to one row per trip per stop |
| `table.ipynb` | v1: cleaning, exploration and charts (pandas) |
| `figures/` | Charts used in this README |
| `build.py` | v2: loads the daily CSVs and the timetable into `data/metro.db` and creates the views |
| `sql/views.sql` | Cleaning views: removes outliers and mis-matched trips, adds direction and day quality |
| `sql/00–07_*.sql` | Analysis queries (KPIs, by hour, day type, station, direction, heatmap, delay gained, worst days) |
| `export.py` | Runs each query and saves the result to `exports/` |
| `exports/` | CSV results used by the Tableau dashboard |
| `analysis.ipynb` | v2: data checks and findings for each query |
