# Seismic Watch: East Africa

Live earthquake analytics for East Africa. A Python pipeline pulls the USGS earthquake feed into MySQL on a daily schedule, and SQL analysis reports on seismic activity across the East African Rift and the Afar triple junction.

**Contributor:** Grege Waren

## Data

- **Source:** USGS Earthquake Hazards Program, FDSN event API (https://earthquake.usgs.gov/fdsnws/event/1/query)
- **Area:** latitude −12 to 15, longitude 22 to 52 (Ethiopia to Mozambique, Somalia to Lake Malawi)
- **Period:** 12 January 2000 to 22 November 2026
- **Size:** 2,647 events
- **Refresh:** Windows Task Scheduler runs `ingest/fetch_usgs.py --days 2` each morning. The upsert on `event_id` means overlapping windows do not create duplicates.

## Repository layout

ingest/fetch_usgs.py Fetch USGS events and load them into MySQL
schema.sql Database and table definitions
sql/01_subregions.sql Sub-region classification and counts
sql/02_gutenberg_richter.sql b-value estimates and sensitivity to threshold
sql/03_rolling_activity.sql Rolling 30-day counts, yearly change, locality breakdown
results/ Query outputs (see note below)


## Setup

1. Install MySQL 8 and Python 3.
2. Run `schema.sql` in MySQL Workbench or the mysql command line.
3. Install the dependencies: `pip install requests mysql-connector-python python-dotenv`
4. Create a `.env` file in the project root (this file is git-ignored):

DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=your_password
DB_NAME=seismic_watch

5. Backfill the history: `python ingest/fetch_usgs.py --start 2000-01-01`
6. Daily update: `python ingest/fetch_usgs.py --days 2`

## Findings

### 1. Where the events are

Using approximate boxes (see `sql/01_subregions.sql`):

| Sub-region | Events | Max magnitude |
|---|---|---|
| Afar and Ethiopian Highlands | 889 | 5.9 |
| Tanzania Rift | 405 | 6.0 |
| Somalia and Horn | 112 | 5.4 |
| Lake Victoria Margin | 35 | 5.9 |
| Kenya Rift | 9 | 5.2 |
| Other | 1,197 | 6.8 |

The boxes are a rough grouping, not geological boundaries, and they overlap, so the order of the `CASE` matters. Nearly half of the events (45%) fall outside every box, which limits how far these counts can be read.

### 2. Gutenberg-Richter b-value

The b-value depends on the completeness threshold, Mc, which is the magnitude above which the catalogue records essentially all events. The maximum-likelihood estimate is b = log10(e) / (mean magnitude − (Mc − 0.05)).

| Mc | Events | Mean M | b-value | Approx. std. error |
|---|---|---|---|---|
| 4.0 | 2,474 | 4.525 | 0.755 | 0.015 |
| 4.5 | 1,268 | 4.778 | 1.322 | 0.037 |
| 5.0 | 290 | 5.261 | 1.396 | 0.082 |

At Mc = 4.0 the estimate is biased low, because the catalogue is incomplete for smaller events in this region. Above about Mc = 4.5 the estimate stabilises at roughly 1.3 to 1.4, which is steeper than the global average of about 1.0. That suggests fewer large events relative to small ones than the global pattern. Because the sample is short and the instrumentation sparse, this is a regional estimate with wide uncertainty, not a definitive value.

Of the 1,268 events at M ≥ 4.5, 78% are `mb` (body-wave) magnitudes and about 21% are moment-based types (`mwc`, `mww`, `mwb`). Mixing magnitude scales can shift the b-value, so this is a further limitation.

### 3. Rolling activity and swarms

- The busiest 30-day window ends on 24 January 2025, with 276 events. The largest single day is 23 January, with 17 events.
- All ten busiest windows fall between 14 and 27 January 2025, which is one sustained burst rather than a steady background rate.
- Yearly counts are irregular: 2025 (319), 2005 (229), 2010 (220) and 2023 (196) are far above the typical 50 to 100 per year. 2026 is a partial year, to 22 November.

### 4. Where the spikes came from

Grouping events by locality (distance and direction removed) shows that the spike years are dominated by one place each:

| Year | Total | Dominant locality | Share |
|---|---|---|---|
| 2005 | 229 | Semera, Ethiopia (122) | 53% |
| 2010 | 220 | Obock, Djibouti (151) | 69% |
| 2023 | 196 | Las Khorey, Somalia (84) | 43% |
| 2025 | 319 | Āwash (144) and Metahāra (78), Ethiopia | 70% |

The January 2025 swarm had about 53 events from 14 to 27 January. Of these, 50 lie within roughly 50 km of Āwash or Metahāra, with magnitudes mostly 4.1 to 5.1. The 2005, 2010 and 2025 clusters all lie in or beside the Afar depression, where the Red Sea, Gulf of Aden and East African Rift meet. The 2023 pattern is more diffuse.

## Limitations

- **Completeness.** Events below about magnitude 4.5 are under-recorded in this region, so counts and rates depend on station coverage as well as seismicity.
- **Detection changes over time.** Temporary or new networks can raise the recorded count in a given area and year. The yearly swings may partly reflect this, and I have not checked the contributing networks for each swarm.
- **Magnitude types are mixed,** which can affect the b-value.
- **Sub-region boxes are approximate** and overlap.
- **Unlocated events.** Some records have only a country name, or a place name that is not a locality. One 2005 record has only "Ethiopia".
- **Encoding.** Some place names have corrupted characters from the feed (for example "Rob?t").

## Not yet built: construction screening

The original scope included a construction-risk screen combining seismic data with elevation, slope, rainfall and distance to water bodies (Open-Meteo and OpenStreetMap). That layer has not been built, so this repository makes no claims about construction suitability. It is planned as future work.

## Future work

- Construction screening layer: elevation, slope, rainfall and water proximity on a grid, with a stated and justified weighting.
- Streamlit dashboard for the event map, the daily time series and the sub-region table.
- Replacing the approximate boxes with a proper boundary dataset.

## Licence

Data from USGS is public domain. The code in this repository is provided for learning and portfolio use.

## Dashboard

A Streamlit dashboard reads the MySQL database and shows the event map, yearly counts, magnitude distribution, sub-region table and spike-year localities. A magnitude slider and year range filter the view.

To run it locally, from the project root:

streamlit run dashboard/app.py


### Screenshots

**Overview: key metrics and event map at magnitude 4.0**
![Overview](docs/screenshots/01_overview.png)

**Yearly counts and magnitude distribution**
![Charts](docs/screenshots/04_charts.png)

**Sub-regions and spike-year localities**
![Tables](docs/screenshots/05_tables.png)
