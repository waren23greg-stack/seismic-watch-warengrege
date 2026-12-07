-- Q4 (project): Rolling 30-day event counts and clustering
-- The window is a date range (RANGE ... INTERVAL), so days with no events count as zero.
USE seismic_watch;

-- Q4a: Ten busiest 30-day windows in the catalogue
WITH daily AS (
  SELECT DATE(event_time) AS day, COUNT(*) AS n
  FROM earthquake
  GROUP BY DATE(event_time)
)
SELECT
  day,
  n AS events_on_day,
  SUM(n) OVER (ORDER BY day RANGE BETWEEN INTERVAL 29 DAY PRECEDING AND CURRENT ROW) AS rolling_30d
FROM daily
ORDER BY rolling_30d DESC
LIMIT 10;

-- Q4b: Year-on-year change in event counts
-- 2026 is a partial year (to early December), so compare it with caution.
WITH yearly AS (
  SELECT YEAR(event_time) AS yr, COUNT(*) AS n
  FROM earthquake
  GROUP BY YEAR(event_time)
)
SELECT
  yr,
  n AS events,
  n - LAG(n) OVER (ORDER BY yr) AS change_vs_prev_year
FROM yearly
ORDER BY yr;

USE seismic_watch;
SELECT DATE(event_time) AS day, magnitude, place
FROM earthquake
WHERE event_time >= '2025-01-14' AND event_time < '2025-01-28'
ORDER BY event_time;

WITH ranked AS (
  SELECT YEAR(event_time) AS yr, place, COUNT(*) AS n,
         ROW_NUMBER() OVER (PARTITION BY YEAR(event_time) ORDER BY COUNT(*) DESC) AS rn
  FROM earthquake
  WHERE YEAR(event_time) IN (2005, 2010, 2023, 2025)
  GROUP BY YEAR(event_time), place
)
SELECT yr, place, n FROM ranked WHERE rn <= 3 ORDER BY yr, rn;


USE seismic_watch;

WITH localities AS (
  SELECT
    YEAR(event_time) AS yr,
    REGEXP_REPLACE(place, '^[0-9]+ km [A-Z]+ of ', '') AS locality
  FROM earthquake
  WHERE YEAR(event_time) IN (2005, 2010, 2023, 2025)
),
counted AS (
  SELECT yr, locality, COUNT(*) AS n
  FROM localities
  GROUP BY yr, locality
),
ranked AS (
  SELECT yr, locality, n,
         ROW_NUMBER() OVER (PARTITION BY yr ORDER BY n DESC) AS rn
  FROM counted
)
SELECT yr, locality, n FROM ranked WHERE rn <= 3 ORDER BY yr, rn;



-- Q4c: Localities behind the busiest years (distance and direction stripped)
WITH localities AS (
  SELECT
    YEAR(event_time) AS yr,
    REGEXP_REPLACE(place, '^[0-9]+ km [A-Z]+ of ', '') AS locality
  FROM earthquake
  WHERE YEAR(event_time) IN (2005, 2010, 2023, 2025)
),
counted AS (
  SELECT yr, locality, COUNT(*) AS n
  FROM localities
  GROUP BY yr, locality
),
ranked AS (
  SELECT yr, locality, n,
         ROW_NUMBER() OVER (PARTITION BY yr ORDER BY n DESC) AS rn
  FROM counted
)
SELECT yr, locality, n FROM ranked WHERE rn <= 3 ORDER BY yr, rn;

-- Q4d: Every event in the January 2025 Afar swarm
SELECT DATE(event_time) AS day, magnitude, place
FROM earthquake
WHERE event_time >= '2025-01-14' AND event_time < '2025-01-28'
ORDER BY event_time;
