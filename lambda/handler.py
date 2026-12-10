"""Fetch hourly weather from Open-Meteo and upload it to a Databricks volume."""
import json
import logging
import os
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timezone

logger = logging.getLogger()
logger.setLevel(os.environ.get("LOG_LEVEL", "INFO"))

OPEN_METEO_URL = "https://api.open-meteo.com/v1/forecast"
CITY = os.environ.get("CITY", "Dublin")
LATITUDE = os.environ.get("LATITUDE", "53.35")
LONGITUDE = os.environ.get("LONGITUDE", "-6.26")
VOLUME_PATH = os.environ.get("VOLUME_PATH", "/Volumes/workspace/weather/raw")

# Cached between runs while Lambda keeps the container "warm" (fewer SSM calls)
_token_cache = None


def get_databricks_token():
    """Local: read $DATABRICKS_TOKEN. In Lambda: read the SecureString from SSM once."""
    global _token_cache
    if os.environ.get("DATABRICKS_TOKEN"):
        return os.environ["DATABRICKS_TOKEN"]
    if _token_cache is None:
        import boto3  # built into the Lambda runtime; not needed on your Mac

        ssm = boto3.client("ssm")
        response = ssm.get_parameter(Name=os.environ["TOKEN_PARAM"], WithDecryption=True)
        _token_cache = response["Parameter"]["Value"]
    return _token_cache


def fetch_weather():
    """Call Open-Meteo and return the JSON response as a dict."""
    params = {
        "latitude": LATITUDE,
        "longitude": LONGITUDE,
        "hourly": "temperature_2m,precipitation,wind_speed_10m",
        "past_days": 1,
        "forecast_days": 1,
        "timezone": "UTC",
    }
    url = f"{OPEN_METEO_URL}?{urllib.parse.urlencode(params)}"
    with urllib.request.urlopen(url, timeout=10) as resp:
        return json.loads(resp.read())


def build_record(payload, fetched_at):
    """Wrap the raw API response with metadata (who, when, where from)."""
    return {
        "city": CITY,
        "fetched_at": fetched_at.isoformat(),
        "source": "open-meteo",
        "data": payload,
    }


def build_file_path(fetched_at):
    """e.g. /Volumes/workspace/weather/raw/dublin/2026/12/10/20261210T130500Z.json"""
    city = CITY.lower().replace(" ", "-")
    return (
        f"{VOLUME_PATH}/{city}/{fetched_at:%Y/%m/%d}/"
        f"{fetched_at:%Y%m%dT%H%M%SZ}.json"
    )


def upload_to_databricks(record, path):
    """PUT the record into a Unity Catalog volume using the Databricks Files API."""
    host = os.environ["DATABRICKS_HOST"].rstrip("/")
    token = get_databricks_token()

    url = f"{host}/api/2.0/fs/files{path}?overwrite=true"
    request = urllib.request.Request(
        url,
        data=json.dumps(record).encode("utf-8"),
        method="PUT",
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/octet-stream",
        },
    )
    try:
        with urllib.request.urlopen(request, timeout=15) as resp:
            return resp.status
    except urllib.error.HTTPError as err:
        # Log the reason, never the token, then fail the run so it shows as an error
        logger.error("Databricks upload failed: HTTP %s %s", err.code, err.reason)
        raise


def lambda_handler(event, context):
    """Entry point: AWS Lambda calls this function."""
    fetched_at = datetime.now(timezone.utc)

    payload = fetch_weather()
    record = build_record(payload, fetched_at)
    rows = len(payload.get("hourly", {}).get("time", []))

    path = build_file_path(fetched_at)
    status = upload_to_databricks(record, path)
    logger.info("Uploaded %d rows for %s to %s (HTTP %s)", rows, CITY, path, status)

    return {"status": "ok", "city": CITY, "rows": rows, "path": path}


if __name__ == "__main__":
    # Only runs when you do: python3 handler.py (never inside Lambda)
    logging.basicConfig(level=logging.INFO)
    print(json.dumps(lambda_handler({}, None), indent=2))