"""Run the analysis queries and save each result as a CSV in results/."""
import csv
import os

import mysql.connector
from dotenv import load_dotenv

QUERIES = {
    "subregions.csv": """
        SELECT CASE
          WHEN latitude BETWEEN 8 AND 15 AND longitude BETWEEN 38 AND 44 THEN 'Afar and Ethiopian Highlands'
          WHEN latitude BETWEEN -2 AND 5 AND longitude BETWEEN 35 AND 39 THEN 'Kenya Rift'
          WHEN latitude BETWEEN -12 AND -2 AND longitude BETWEEN 32 AND 37 THEN 'Tanzania Rift'
          WHEN latitude BETWEEN -3 AND 1 AND longitude BETWEEN 30 AND 35 THEN 'Lake Victoria Margin'
          WHEN latitude BETWEEN -2 AND 12 AND longitude BETWEEN 42 AND 52 THEN 'Somalia and Horn'
          ELSE 'Other'
        END AS sub_region,
        COUNT(*) AS event_count,
        ROUND(AVG(magnitude), 2) AS avg_magnitude,
        MAX(magnitude) AS max_magnitude
        FROM earthquake GROUP BY sub_region ORDER BY event_count DESC
    """,
    "gutenberg_richter.csv": """
        SELECT t.mc, COUNT(e.event_id) AS n,
          ROUND(LOG10(EXP(1)) / (AVG(e.magnitude) - (t.mc - 0.05)), 3) AS b_value,
          ROUND(LOG10(EXP(1)) / (AVG(e.magnitude) - (t.mc - 0.05)) / SQRT(COUNT(e.event_id)), 3) AS approx_se
        FROM (SELECT 4.0 AS mc UNION ALL SELECT 4.5 UNION ALL SELECT 5.0) t
        JOIN earthquake e ON e.magnitude >= t.mc
        GROUP BY t.mc ORDER BY t.mc
    """,
    "rolling_30d_top10.csv": """
        WITH daily AS (
          SELECT DATE(event_time) AS day, COUNT(*) AS n FROM earthquake GROUP BY DATE(event_time)
        )
        SELECT day, n AS events_on_day,
          SUM(n) OVER (ORDER BY day RANGE BETWEEN INTERVAL 29 DAY PRECEDING AND CURRENT ROW) AS rolling_30d
        FROM daily ORDER BY rolling_30d DESC LIMIT 10
    """,
    "yearly_counts.csv": """
        WITH yearly AS (
          SELECT YEAR(event_time) AS yr, COUNT(*) AS n FROM earthquake GROUP BY YEAR(event_time)
        )
        SELECT yr, n AS events, n - LAG(n) OVER (ORDER BY yr) AS change_vs_prev_year
        FROM yearly ORDER BY yr
    """,
    "locality_spike_years.csv": """
        WITH localities AS (
          SELECT YEAR(event_time) AS yr,
            REGEXP_REPLACE(place, '^[0-9]+ km [A-Z]+ of ', '') AS locality
          FROM earthquake WHERE YEAR(event_time) IN (2005, 2010, 2023, 2025)
        ),
        counted AS (
          SELECT yr, locality, COUNT(*) AS n FROM localities GROUP BY yr, locality
        ),
        ranked AS (
          SELECT yr, locality, n, ROW_NUMBER() OVER (PARTITION BY yr ORDER BY n DESC) AS rn FROM counted
        )
        SELECT yr, locality, n FROM ranked WHERE rn <= 3 ORDER BY yr, rn
    """,
    "swarm_2025_jan.csv": """
        SELECT DATE(event_time) AS day, magnitude, place FROM earthquake
        WHERE event_time >= '2025-01-14' AND event_time < '2025-01-28'
        ORDER BY event_time
    """,
}

load_dotenv()
conn = mysql.connector.connect(
    host=os.getenv("DB_HOST"),
    port=int(os.getenv("DB_PORT", "3306")),
    user=os.getenv("DB_USER"),
    password=os.getenv("DB_PASSWORD"),
    database=os.getenv("DB_NAME"),
)
cur = conn.cursor()
os.makedirs("results", exist_ok=True)

for filename, sql in QUERIES.items():
    cur.execute(sql)
    headers = [col[0] for col in cur.description]
    rows = cur.fetchall()
    with open(os.path.join("results", filename), "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(headers)
        writer.writerows(rows)
    print(f"{filename}: {len(rows)} rows")

cur.close()
conn.close()
