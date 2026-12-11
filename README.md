# Nearest Pharmacy (iOS)

[![CI](https://github.com/kristisaralidze/treat-nearest-pharmacy-ios/actions/workflows/ci.yml/badge.svg)](https://github.com/kristisaralidze/treat-nearest-pharmacy-ios/actions/workflows/ci.yml)

A native SwiftUI app that finds the nearest **open** pharmacy to you, using live
[OpenStreetMap](https://www.openstreetmap.org) data, MapKit and CoreLocation.

> Built for Treat Health's Founding Engineer take-home: *"an iOS app in SwiftUI
> that finds the nearest pharmacy to the user."*

## What it does

- **One tap to locate you** (CoreLocation) **or search** any city / address (MapKit).
- Lists real nearby pharmacies, nearest first, each with **open-now status** and the
  next open/close time parsed from OSM `opening_hours`.
- **List and map** views of the same results; selecting a pin focuses it and vice-versa.
- One tap to **walking directions** (Apple Maps), **call**, or open the **website**.
- Fully **bilingual** (English / Finnish), **VoiceOver**-labelled and **Dynamic Type** ready.

## Requirements

- **Xcode 16** or newer, iOS 17+ target. Open `NearestPharmacy.xcodeproj` and run.
- No third-party dependencies, no API keys, no backend. The device talks to OSM directly.

## Architecture (MVVM, async/await)

```
NearestPharmacy/
  NearestPharmacyApp.swift        App entry
  Models/                         Pharmacy, OpeningStatus
  Services/
    Distance.swift                Haversine + distance/time formatting
    OpeningHoursParser.swift      OSM opening_hours parser + open-now evaluation
    OverpassClient.swift          Pharmacy data (PharmacyProviding), multi-endpoint
    PlaceSearch.swift             MapKit forward search + reverse geocoding
  Location/LocationManager.swift  CoreLocation as an async state machine
  ViewModels/PharmacyFinderModel  @Observable query lifecycle (cancel, auto-widen)
  Views/                          ContentView, PharmacyRow, PharmacyMapView, OpenBadge
  Support/                        L10n (EN/FI), Theme, MockPharmacyProvider
NearestPharmacyTests/             XCTest: parser + distance + provider
```

The data layer is hidden behind a `PharmacyProviding` protocol, so the live
`OverpassClient` is swapped for a `MockPharmacyProvider` in previews and tests —
no network needed to render or verify the app.

## Design decisions

- **Same OpenStreetMap / Overpass source as the companion web app**, so both
  surfaces agree and neither needs a key or a server.
- **Honest opening-hours logic** shared in spirit with the web app: returns
  `unknown` rather than guessing when a spec can't be parsed.
- **`@Observable` + structured concurrency**: searches are cancellable `Task`s;
  a superseded search is dropped, an empty result auto-widens the radius once.
- **Accessibility first** — the brief welcomed screen readers, so rows combine into
  meaningful VoiceOver labels, status is conveyed by text as well as colour, and all
  copy scales with Dynamic Type.

## Tests

`NearestPharmacyTests` covers the logic most worth protecting: the `opening_hours`
parser (weekday ranges, multi-rule specs, `24/7`, overnight spans, unparseable
input), the haversine distance, and the provider's sort/normalisation. Run with
`⌘U` or `xcodebuild test -scheme NearestPharmacy -destination 'platform=iOS Simulator,name=iPhone 15'`.

## Data & attribution

Pharmacy data © OpenStreetMap contributors, via the Overpass API. Where a pharmacy
hasn't tagged its hours, the app says *hours unknown* rather than guessing.

## License

MIT © Kristine Saralidze
