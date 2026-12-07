-- Q3 (project): Gutenberg-Richter b-value for East Africa
-- Mc = completeness threshold: magnitudes below this are under-reported
USE seismic_watch;

SET @mc = 4.5;

-- Maximum-likelihood estimate of b (Aki, 1965), with a 0.05 binning correction
SELECT
  COUNT(*)                                             AS events_at_or_above_mc,
  ROUND(AVG(magnitude), 3)                             AS mean_magnitude,
  ROUND(LOG10(EXP(1)) / (AVG(magnitude) - (@mc - 0.05)), 3) AS b_value
FROM earthquake
WHERE magnitude >= @mc;

-- Cumulative counts at each threshold, to plot log10(N) against magnitude
SELECT
  t.threshold,
  (SELECT COUNT(*) FROM earthquake e WHERE e.magnitude >= t.threshold) AS n_at_or_above,
  ROUND(LOG10((SELECT COUNT(*) FROM earthquake e WHERE e.magnitude >= t.threshold)), 3) AS log10_n
FROM (
  SELECT 3.0 AS threshold UNION ALL SELECT 3.5 UNION ALL SELECT 4.0 UNION ALL
  SELECT 4.5 UNION ALL SELECT 5.0 UNION ALL SELECT 5.5 UNION ALL SELECT 6.0
) t
ORDER BY t.threshold;

-- Sensitivity: b-value and approximate standard error at several thresholds
SELECT
  t.mc,
  COUNT(e.event_id) AS n,
  ROUND(LOG10(EXP(1)) / (AVG(e.magnitude) - (t.mc - 0.05)), 3) AS b_value,
  ROUND(LOG10(EXP(1)) / (AVG(e.magnitude) - (t.mc - 0.05)) / SQRT(COUNT(e.event_id)), 3) AS approx_se
FROM (SELECT 4.0 AS mc UNION ALL SELECT 4.5 UNION ALL SELECT 5.0) t
JOIN earthquake e ON e.magnitude >= t.mc
GROUP BY t.mc
ORDER BY t.mc;
