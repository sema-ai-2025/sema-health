"""
Health Centers Extractor
========================
Extracts health facilities (hospitals, clinics, pharmacies, etc.)
for any country using the Google Places API (New).

Requirements:
    pip install requests pandas tqdm

Usage:
    export GOOGLE_API_KEY="your-key-here"
    python tz.py
    # → prompts for country name, then runs
"""

import requests
import pandas as pd
import json
import time
import os
import math
import logging
from pathlib import Path
from datetime import datetime
from tqdm import tqdm

SCRIPT_DIR = Path(__file__).parent

# ─────────────────────────────────────────────
# CONFIGURATION
# ─────────────────────────────────────────────

API_KEY = os.getenv("GOOGLE_API_KEY", "YOUR_API_KEY_HERE")

GRID_STEP_KM  = 80.0
SEARCH_RADIUS = 50000  # metres (50 km, API max)

NEARBY_TYPES = [
    "hospital",
    "doctor",
    "pharmacy",
    "dentist",
    "physiotherapist",
]

FIELD_MASK = ",".join([
    "places.id",
    "places.displayName",
    "places.formattedAddress",
    "places.location",
    "places.types",
    "places.primaryType",
    "places.nationalPhoneNumber",
    "places.internationalPhoneNumber",
    "places.rating",
    "places.userRatingCount",
    "places.websiteUri",
    "places.businessStatus",
])

# ─────────────────────────────────────────────
# COUNTRY LOOKUP (Nominatim / OpenStreetMap)
# ─────────────────────────────────────────────

def get_region_info(query):
    """Return bounding box for a country, state, or region via Nominatim."""
    url = "https://nominatim.openstreetmap.org/search"
    params = {
        "q": query,
        "format": "json",
        "limit": 10,
        "addressdetails": "1",
    }
    headers = {"User-Agent": "SemaHealth-Extractor/1.0"}
    try:
        r = requests.get(url, params=params, headers=headers, timeout=10)
        r.raise_for_status()
        results = r.json()
    except Exception as e:
        print(f"Error contacting Nominatim: {e}")
        return None

    for item in results:
        # place_rank 4 = country, 8 = state/province, 10 = county/region
        rank = item.get("place_rank", 99)
        if rank <= 12 and item.get("class") == "boundary" and "boundingbox" in item:
            bb = item["boundingbox"]
            canonical = item["display_name"].split(",")[0].strip()
            return {
                "name":    canonical,
                "min_lat": float(bb[0]),
                "max_lat": float(bb[1]),
                "min_lng": float(bb[2]),
                "max_lng": float(bb[3]),
            }
    return None

def prompt_country():
    while True:
        raw = input("Enter country or state/region: ").strip()
        if not raw:
            print("Cannot be empty.")
            continue
        print(f"  Looking up '{raw}'...")
        info = get_region_info(raw)
        if info:
            print(f"  Found: {info['name']}  "
                  f"(lat {info['min_lat']:.2f}→{info['max_lat']:.2f}, "
                  f"lng {info['min_lng']:.2f}→{info['max_lng']:.2f})")
            return info
        else:
            print(f"  '{raw}' not recognised. Try a country, US state, or region.")

# ─────────────────────────────────────────────
# GRID
# ─────────────────────────────────────────────

def generate_grid(min_lat, max_lat, min_lng, max_lng, step_km):
    lat_step = step_km / 111.0
    points, row, lat = [], 0, min_lat
    while lat <= max_lat + lat_step:
        lng_step = step_km / (111.0 * math.cos(math.radians(lat)))
        offset   = (lng_step / 2) if (row % 2 == 1) else 0
        lng      = min_lng + offset
        while lng <= max_lng + lng_step:
            points.append((round(lat, 6), round(lng, 6)))
            lng += lng_step
        lat += lat_step
        row += 1
    return points

# ─────────────────────────────────────────────
# API CALLS
# ─────────────────────────────────────────────

NEARBY_URL = "https://places.googleapis.com/v1/places:searchNearby"
TEXT_URL   = "https://places.googleapis.com/v1/places:searchText"

def _headers():
    return {
        "Content-Type":     "application/json",
        "X-Goog-Api-Key":   API_KEY,
        "X-Goog-FieldMask": FIELD_MASK,
    }

def search_nearby_single_type(lat, lng, place_type, log):
    body = {
        "includedTypes": [place_type],
        "maxResultCount": 20,
        "locationRestriction": {
            "circle": {
                "center": {"latitude": lat, "longitude": lng},
                "radius": float(SEARCH_RADIUS),
            }
        },
    }
    try:
        r = requests.post(NEARBY_URL, json=body, headers=_headers(), timeout=15)
        if r.status_code == 200:
            return r.json().get("places", [])
        log.warning(f"Nearby error [{place_type}] at ({lat},{lng}): {r.status_code} {r.text[:120]}")
        return []
    except Exception as e:
        log.warning(f"Nearby exception [{place_type}] at ({lat},{lng}): {e}")
        return []

def search_text(query, lat, lng, log):
    body = {
        "textQuery": query,
        "maxResultCount": 20,
        "locationBias": {
            "circle": {
                "center": {"latitude": lat, "longitude": lng},
                "radius": float(SEARCH_RADIUS),
            }
        },
    }
    try:
        r = requests.post(TEXT_URL, json=body, headers=_headers(), timeout=15)
        if r.status_code == 200:
            return r.json().get("places", [])
        log.warning(f"Text error [{query}] at ({lat},{lng}): {r.status_code} {r.text[:120]}")
        return []
    except Exception as e:
        log.warning(f"Text exception [{query}] at ({lat},{lng}): {e}")
        return []

# ─────────────────────────────────────────────
# PARSE
# ─────────────────────────────────────────────

def is_in_country(lat, lng, min_lat, max_lat, min_lng, max_lng):
    return (min_lat <= lat <= max_lat) and (min_lng <= lng <= max_lng)

def parse_place(p, min_lat, max_lat, min_lng, max_lng):
    loc = p.get("location", {})
    lat = loc.get("latitude", "")
    lng = loc.get("longitude", "")

    if lat and lng and not is_in_country(float(lat), float(lng), min_lat, max_lat, min_lng, max_lng):
        return None

    return {
        "place_id":            p.get("id", ""),
        "name":                p.get("displayName", {}).get("text", ""),
        "address":             p.get("formattedAddress", ""),
        "latitude":            lat,
        "longitude":           lng,
        "primary_type":        p.get("primaryType", ""),
        "all_types":           "|".join(p.get("types", [])),
        "business_status":     p.get("businessStatus", ""),
        "phone_national":      p.get("nationalPhoneNumber", ""),
        "phone_international": p.get("internationalPhoneNumber", ""),
        "rating":              p.get("rating", ""),
        "rating_count":        p.get("userRatingCount", ""),
        "website":             p.get("websiteUri", ""),
    }

# ─────────────────────────────────────────────
# SAVE
# ─────────────────────────────────────────────

def save(rows, output_csv, output_json, checkpoint=False):
    if not rows:
        return
    suffix = "_checkpoint" if checkpoint else ""
    pd.DataFrame(rows).to_csv(
        output_csv.replace(".csv", f"{suffix}.csv"), index=False)
    with open(output_json.replace(".json", f"{suffix}.json"), "w", encoding="utf-8") as f:
        json.dump(rows, f, indent=2, ensure_ascii=False)

# ─────────────────────────────────────────────
# MAIN
# ─────────────────────────────────────────────

def main():
    if API_KEY == "YOUR_API_KEY_HERE":
        print("\n❌  Set your API key:\n    export GOOGLE_API_KEY='your-key'\n")
        return

    country = prompt_country()

    country_slug = country["name"].lower().replace(" ", "_")
    run_id       = datetime.now().strftime("%Y%m%d_%H%M%S")
    out_dir      = SCRIPT_DIR / "data" / country_slug
    out_dir.mkdir(parents=True, exist_ok=True)
    output_csv   = str(out_dir / f"{country_slug}_health_centers_{run_id}.csv")
    output_json  = str(out_dir / f"{country_slug}_health_centers_{run_id}.json")
    log_file     = str(out_dir / f"{country_slug}_extraction_{run_id}.log")

    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s [%(levelname)s] %(message)s",
        handlers=[
            logging.FileHandler(log_file),
            logging.StreamHandler(),
        ]
    )
    log = logging.getLogger(__name__)

    min_lat = country["min_lat"]
    max_lat = country["max_lat"]
    min_lng = country["min_lng"]
    max_lng = country["max_lng"]

    text_queries = [
        f"health centre {country['name']}",
        "clinic dispensary",
        "maternity nursing",
    ]

    grid = generate_grid(min_lat, max_lat, min_lng, max_lng, GRID_STEP_KM)
    log.info(f"Country: {country['name']}")
    log.info(f"Grid: {len(grid)} points × {len(NEARBY_TYPES)} types + {len(text_queries)} text queries")
    log.info(f"Run ID: {run_id}  →  {output_csv}  /  {output_json}")

    seen, rows, calls = set(), [], 0

    def ingest(places):
        for p in places:
            pid = p.get("id", "")
            if pid and pid not in seen:
                parsed = parse_place(p, min_lat, max_lat, min_lng, max_lng)
                if parsed:
                    seen.add(pid)
                    rows.append(parsed)

    for i, (lat, lng) in enumerate(tqdm(grid, desc="Grid points")):

        for ptype in NEARBY_TYPES:
            ingest(search_nearby_single_type(lat, lng, ptype, log))
            calls += 1
            time.sleep(0.1)

        for query in text_queries:
            ingest(search_text(query, lat, lng, log))
            calls += 1
            time.sleep(0.1)

        if (i + 1) % 50 == 0:
            save(rows, output_csv, output_json, checkpoint=True)
            log.info(f"  {len(rows)} unique facilities | {calls} API calls so far")

    save(rows, output_csv, output_json)

    log.info("=" * 55)
    log.info(f"Done! {len(rows)} unique facilities | {calls} total API calls")
    log.info(f"   → {output_csv}")
    log.info(f"   → {output_json}")

    df = pd.DataFrame(rows)
    if not df.empty:
        print("\n── Type breakdown ──")
        print(df["primary_type"].value_counts().to_string())

if __name__ == "__main__":
    main()
