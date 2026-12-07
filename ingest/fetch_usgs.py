"""Fetch USGS earthquakes for East Africa and load them into MySQL.

Usage:
    python ingest/fetch_usgs.py              # last 30 days (default)
    python ingest/fetch_usgs.py --days 365   # last N days
    python ingest/fetch_usgs.py --start 2000-01-01   # historical backfill
"""
import argparse
import os
from datetime import datetime, timedelta, timezone

import mysql.connector
import requests
from dotenv import load_dotenv

USGS_URL = "https://earthquake.usgs.gov/fdsnws/event/1/query"
# East Africa bounding box: Ethiopia to Mozambique, Somalia to Lake Malawi
BBOX = {
    "minlatitude": -12,
    "maxlatitude": 15,
    "minlongitude": 22,
    "maxlongitude": 52,
}

UPSERT_SQL = """
    INSERT INTO earthquake
        (event_id, event_time, latitude, longitude, depth_km, magnitude,
         mag_type, place, tsunami, event_type, status)
    VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
    ON DUPLICATE KEY UPDATE
        magnitude = VALUES(magnitude),
        mag_type  = VALUES(mag_type),
        place     = VALUES(place),
        tsunami   = VALUES(tsunami),
        status    = VALUES(status)
"""


def fetch_events(start_date):
    """Return the list of GeoJSON features from USGS since start_date."""
    params = {"format": "geojson", "starttime": start_date, **BBOX}
    response = requests.get(USGS_URL, params=params, timeout=60)
    response.raise_for_status()
    return response.json()["features"]


def to_row(feature):
    """Convert one GeoJSON feature into a tuple matching UPSERT_SQL."""
    props = feature["properties"]
    lon, lat, depth = feature["geometry"]["coordinates"]
    event_time = datetime.fromtimestamp(props["time"] / 1000, tz=timezone.utc).replace(tzinfo=None)
    return (
        feature["id"],
        event_time,
        lat,
        lon,
        depth,
        props.get("mag"),
        props.get("magType"),
        props.get("place"),
        int(props.get("tsunami") or 0),
        props.get("type"),
        props.get("status"),
    )


def connect():
    load_dotenv()
    return mysql.connector.connect(
        host=os.getenv("DB_HOST"),
        port=int(os.getenv("DB_PORT", "3306")),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        database=os.getenv("DB_NAME"),
    )


def main():
    parser = argparse.ArgumentParser(description="Load USGS East Africa earthquakes into MySQL.")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--days", type=int, default=30, help="How many days back to fetch (default 30)")
    group.add_argument("--start", help="Start date, YYYY-MM-DD, for a backfill")
    args = parser.parse_args()

    start = args.start or (datetime.now(timezone.utc) - timedelta(days=args.days)).strftime("%Y-%m-%d")

    conn = connect()
    cur = conn.cursor()
    try:
        features = fetch_events(start)
        rows = [to_row(f) for f in features]
        if rows:
            cur.executemany(UPSERT_SQL, rows)
        conn.commit()
        message = f"Fetched from {start}"
        cur.execute(
            "INSERT INTO ingestion_log (events_fetched, events_inserted, status, message) "
            "VALUES (%s, %s, %s, %s)",
            (len(features), len(rows), "success", message),
        )
        conn.commit()
        print(f"Fetched {len(features)} events from USGS (since {start}).")
        print(f"Wrote {len(rows)} rows to earthquake (new or updated).")
    except Exception as exc:
        conn.rollback()
        cur.execute(
            "INSERT INTO ingestion_log (events_fetched, events_inserted, status, message) "
            "VALUES (%s, %s, %s, %s)",
            (0, 0, "failed", str(exc)[:1000]),
        )
        conn.commit()
        raise
    finally:
        cur.close()
        conn.close()


if __name__ == "__main__":
    main()
