# Sema Health

A Flutter mobile app that helps users in sub-Saharan Africa find nearby health facilities, access first aid information, and navigate to care — with offline-first support.

## Features

- **Nearby Care** — browse local health providers with walk/drive/transit directions
- **Health Centers Map** — interactive Leaflet map loaded from real Google Places data, with search, type filtering, and find-nearest
- **First Aid** — offline first aid guides
- **Family** — manage family health profiles
- **Multilingual** — language picker at onboarding

## Tech Stack

- Flutter (Dart)
- WebView + Leaflet.js (bundled offline) for the health centers map
- Google Places API (New) for data extraction
- OpenStreetMap tiles / OSRM routing

## Getting Started

### Prerequisites

- Flutter SDK `>=3.11.3`
- Android Studio + an Android emulator (API 36 recommended)
- A Google Places API key (for running the data extractor)

### Run the app

```bash
# Start the Android emulator
flutter emulators --launch Medium_Phone_API_36.1

# Run the app (once emulator is booted)
flutter run -d emulator-5554
```

### Data Extraction

The `junk/tz.py` script extracts health facility data for any country using the Google Places API and saves it to `junk/data/{country}/`.

```bash
cd junk
python tz.py
# prompts: Enter country name: Ghana
```

Output files are timestamped so concurrent runs never overwrite each other:
```
junk/data/ghana/ghana_health_centers_20260501_143022.json
```

Load the generated JSON into the in-app map via the folder icon on the Health Centers Map screen.

## Project Structure

```
lib/
  screens/       # All app screens
  widgets/       # Reusable UI components
  theme/         # Design tokens and theme
  data/          # Seed/mock data
assets/
  map/           # Bundled Leaflet JS/CSS (offline)
  fonts/         # Plus Jakarta Sans
  illustrations/ # SVG onboarding art
junk/
  tz.py          # Health data extractor
  data/          # Extracted JSON/CSV per country
```

## License

Private — all rights reserved.
