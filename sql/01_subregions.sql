-- Q1 (project): Assign each event to an approximate East African sub-region
-- Boxes are approximate and for grouping only, not geological boundaries.
USE seismic_watch;

SELECT
  CASE
    WHEN latitude BETWEEN 8 AND 15 AND longitude BETWEEN 38 AND 44   THEN 'Afar and Ethiopian Highlands'
    WHEN latitude BETWEEN -2 AND 5 AND longitude BETWEEN 35 AND 39  THEN 'Kenya Rift'
    WHEN latitude BETWEEN -12 AND -2 AND longitude BETWEEN 32 AND 37 THEN 'Tanzania Rift'
    WHEN latitude BETWEEN -3 AND 1 AND longitude BETWEEN 30 AND 35  THEN 'Lake Victoria Margin'
    WHEN latitude BETWEEN -2 AND 12 AND longitude BETWEEN 42 AND 52 THEN 'Somalia and Horn'
    ELSE 'Other'
  END AS sub_region,
  COUNT(*) AS event_count,
  ROUND(AVG(magnitude), 2) AS avg_magnitude,
  MAX(magnitude) AS max_magnitude
FROM earthquake
GROUP BY sub_region
ORDER BY event_count DESC;

-- Q2 (project): Total events, to check the sub-region counts add up
SELECT COUNT(*) AS total_events FROM earthquake;
