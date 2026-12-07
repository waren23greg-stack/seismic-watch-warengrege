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
