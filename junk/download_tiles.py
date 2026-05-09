"""
Offline Map Tile Downloader
===========================
Downloads OpenStreetMap raster tiles for a place (country/state/region) into
`assets/map_tiles/{z}/{x}/{y}.png` so the Flutter app can render the map fully
offline via flutter_map's AssetTileProvider.

Also regenerates the `assets/map_tiles/...` entries in pubspec.yaml so every
downloaded `{z}/{x}/` directory is bundled into the app.

Tiles come from https://tile.openstreetmap.org/{z}/{x}/{y}.png — OSM's tile
usage policy requires a real User-Agent and rate limiting. We send a custom
UA and throttle to ~1 req/sec. Don't run this for huge bboxes/high zooms.

Requirements:
    pip install requests tqdm

Usage:
    python download_tiles.py
        # → prompts for place, then min/max zoom

    python download_tiles.py --place "New Hampshire" --min-zoom 8 --max-zoom 12
        # → Nominatim lookup, non-interactive

    python download_tiles.py --center 43.2081,-71.5376 --radius-km 50 \\
                             --min-zoom 11 --max-zoom 13
        # → custom bbox around a point, non-interactive
"""

import argparse
import itertools
import math
import re
import sys
import time
from pathlib import Path

import requests
from tqdm import tqdm

SCRIPT_DIR = Path(__file__).parent
REPO_ROOT = SCRIPT_DIR.parent
APP_DIR = REPO_ROOT / "sema_health"
TILES_DIR = APP_DIR / "assets" / "map_tiles"
PUBSPEC = APP_DIR / "pubspec.yaml"

TILE_SOURCES = {
    "carto-light": {
        "url": "https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png",
        "subdomains": ["a", "b", "c", "d"],
        "delay": 0.2,
    },
    "carto-voyager": {
        "url": "https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png",
        "subdomains": ["a", "b", "c", "d"],
        "delay": 0.2,
    },
    "esri-street": {
        # NB: Esri uses y/x order (not x/y) in the path
        "url": "https://services.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}",
        "subdomains": [""],
        "delay": 0.15,
    },
    "osm": {
        "url": "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
        "subdomains": [""],
        "delay": 1.0,
    },
}
DEFAULT_SOURCE = "carto-light"
USER_AGENT = "SemaHealth-OfflineTiles/1.0 (https://github.com/sema-ai-2025)"

# Exact byte sizes of known "you are blocked" tile images. OSM serves a 6987-byte
# PNG with "Access blocked" text when bulk download is detected. Real tiles never
# land on this exact size in practice, so it's a reliable reject signal.
BLOCKED_SIZES = {6987}

DEFAULT_MIN_ZOOM = 8
DEFAULT_MAX_ZOOM = 12
WARN_TILE_COUNT = 3000


def get_region_info(query):
    """Return bounding box for a country/state/region via Nominatim."""
    r = requests.get(
        "https://nominatim.openstreetmap.org/search",
        params={"q": query, "format": "json", "limit": 10, "addressdetails": "1"},
        headers={"User-Agent": USER_AGENT},
        timeout=10,
    )
    r.raise_for_status()
    for item in r.json():
        if (
            item.get("place_rank", 99) <= 12
            and item.get("class") == "boundary"
            and "boundingbox" in item
        ):
            bb = item["boundingbox"]
            return {
                "name": item["display_name"].split(",")[0].strip(),
                "min_lat": float(bb[0]),
                "max_lat": float(bb[1]),
                "min_lng": float(bb[2]),
                "max_lng": float(bb[3]),
            }
    return None


def prompt_place():
    while True:
        raw = input("Place (country / state / region): ").strip()
        if not raw:
            continue
        print(f"  Looking up '{raw}'...")
        info = get_region_info(raw)
        if info:
            print(
                f"  Found: {info['name']}  "
                f"(lat {info['min_lat']:.2f}→{info['max_lat']:.2f}, "
                f"lng {info['min_lng']:.2f}→{info['max_lng']:.2f})"
            )
            return info
        print(f"  '{raw}' not recognised. Try again.")


def prompt_int(label, default):
    raw = input(f"{label} [{default}]: ").strip()
    return int(raw) if raw else default


def deg_to_tile(lat, lng, z):
    n = 2 ** z
    x = int((lng + 180.0) / 360.0 * n)
    lat_rad = math.radians(lat)
    y = int((1.0 - math.asinh(math.tan(lat_rad)) / math.pi) / 2.0 * n)
    x = max(0, min(n - 1, x))
    y = max(0, min(n - 1, y))
    return x, y


def tile_ranges(bbox, min_z, max_z):
    """Yield (z, x_min, x_max, y_min, y_max) per zoom level."""
    for z in range(min_z, max_z + 1):
        x1, y1 = deg_to_tile(bbox["max_lat"], bbox["min_lng"], z)
        x2, y2 = deg_to_tile(bbox["min_lat"], bbox["max_lng"], z)
        yield z, min(x1, x2), max(x1, x2), min(y1, y2), max(y1, y2)


def estimate_count(bbox, min_z, max_z):
    total = 0
    for _, x_min, x_max, y_min, y_max in tile_ranges(bbox, min_z, max_z):
        total += (x_max - x_min + 1) * (y_max - y_min + 1)
    return total


def download_tile(z, x, y, session, source, sub_iter):
    out = TILES_DIR / str(z) / str(x) / f"{y}.png"
    if out.exists() and out.stat().st_size > 0:
        return "skip"
    out.parent.mkdir(parents=True, exist_ok=True)
    s = next(sub_iter)
    url = source["url"].format(s=s, z=z, x=x, y=y)
    try:
        r = session.get(url, timeout=15)
        if r.status_code != 200:
            return f"err {r.status_code}"
        if len(r.content) in BLOCKED_SIZES:
            return "blocked"
        out.write_bytes(r.content)
        return "ok"
    except Exception as e:
        return f"err {e.__class__.__name__}"


def regenerate_pubspec_assets():
    """Replace the `- assets/map_tiles/...` block in pubspec.yaml with one
    line per `{z}/{x}/` directory currently present on disk."""
    if not PUBSPEC.exists():
        print("pubspec.yaml not found — skipping asset list update")
        return

    dirs = sorted(
        f"assets/map_tiles/{z.name}/{x.name}/"
        for z in TILES_DIR.iterdir() if z.is_dir()
        for x in z.iterdir() if x.is_dir()
    )

    text = PUBSPEC.read_text()
    pattern = re.compile(
        r"((?:^[ \t]+-\s*assets/map_tiles/[^\n]*\n)+)", re.M
    )
    match = pattern.search(text)
    if not match:
        print("Could not locate map_tiles asset block in pubspec.yaml — add manually:")
        for d in dirs:
            print(f"    - {d}")
        return

    indent = re.match(r"[ \t]+", match.group(0)).group(0)
    new_block = "".join(f"{indent}- {d}\n" for d in dirs)
    PUBSPEC.write_text(text[: match.start()] + new_block + text[match.end():])
    print(f"Updated pubspec.yaml with {len(dirs)} tile directories")


def bbox_from_center(center, radius_km):
    lat, lng = center
    dlat = radius_km / 111.0
    dlng = radius_km / (111.0 * max(0.01, math.cos(math.radians(lat))))
    return {
        "name": f"{lat:.4f},{lng:.4f} ±{radius_km}km",
        "min_lat": lat - dlat,
        "max_lat": lat + dlat,
        "min_lng": lng - dlng,
        "max_lng": lng + dlng,
    }


def parse_args():
    p = argparse.ArgumentParser(description="Download OSM tiles for offline use.")
    p.add_argument("--place", help="Place name for Nominatim lookup")
    p.add_argument("--center", help="lat,lng center for radius bbox")
    p.add_argument("--radius-km", type=float, help="Radius in km (with --center)")
    p.add_argument("--min-zoom", type=int)
    p.add_argument("--max-zoom", type=int)
    p.add_argument("--yes", action="store_true", help="Skip large-download confirm")
    p.add_argument("--source", choices=TILE_SOURCES.keys(), default=DEFAULT_SOURCE,
                   help=f"Tile source (default: {DEFAULT_SOURCE})")
    return p.parse_args()


def resolve_bbox(args):
    if args.center:
        if args.radius_km is None:
            print("--center requires --radius-km")
            sys.exit(1)
        try:
            lat, lng = (float(x) for x in args.center.split(","))
        except ValueError:
            print("--center must be 'lat,lng'")
            sys.exit(1)
        return bbox_from_center((lat, lng), args.radius_km)
    if args.place:
        info = get_region_info(args.place)
        if not info:
            print(f"'{args.place}' not recognised by Nominatim")
            sys.exit(1)
        return info
    return prompt_place()


def main():
    args = parse_args()
    place = resolve_bbox(args)
    min_z = args.min_zoom if args.min_zoom is not None else prompt_int("Min zoom", DEFAULT_MIN_ZOOM)
    max_z = args.max_zoom if args.max_zoom is not None else prompt_int("Max zoom", DEFAULT_MAX_ZOOM)
    if min_z > max_z:
        print("Min zoom must be <= max zoom")
        sys.exit(1)

    source = TILE_SOURCES[args.source]
    delay = source["delay"]
    sub_iter = itertools.cycle(source["subdomains"])

    count = estimate_count(place, min_z, max_z)
    eta_min = count * delay / 60
    print(f"\nSource: {args.source}")
    print(f"~{count} tiles to fetch (≈{eta_min:.1f} min at {delay}s/req)")
    if count > WARN_TILE_COUNT and not args.yes:
        if input("Large download. Continue? [y/N]: ").strip().lower() != "y":
            print("Cancelled.")
            return

    session = requests.Session()
    session.headers["User-Agent"] = USER_AGENT

    stats = {"ok": 0, "skip": 0, "err": 0, "blocked": 0}
    pbar = tqdm(total=count, desc="Tiles")
    for z, x_min, x_max, y_min, y_max in tile_ranges(place, min_z, max_z):
        for x in range(x_min, x_max + 1):
            for y in range(y_min, y_max + 1):
                result = download_tile(z, x, y, session, source, sub_iter)
                if result == "ok":
                    stats["ok"] += 1
                    time.sleep(delay)
                elif result == "skip":
                    stats["skip"] += 1
                elif result == "blocked":
                    stats["blocked"] += 1
                    pbar.write(f"  {z}/{x}/{y}: BLOCKED — server returned a block-tile")
                    time.sleep(delay * 5)
                else:
                    stats["err"] += 1
                    pbar.write(f"  {z}/{x}/{y}: {result}")
                    time.sleep(delay)
                pbar.update(1)
    pbar.close()

    print(f"\nDone — downloaded {stats['ok']}, skipped {stats['skip']}, "
          f"blocked {stats['blocked']}, errors {stats['err']}")
    regenerate_pubspec_assets()
    print("\nNext: flutter pub get && flutter run")


if __name__ == "__main__":
    main()
