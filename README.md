# Road Notice

Formerly Fine Me Not. The app keeps its existing bundle identity and saved settings.

**Camera awareness. Follow posted limits.**

Free, open-source camera warnings for iPhone. One switch, one brief siren, and a simple on-device alert log. No maps, ads, subscriptions, accounts or continuous trip history.

**Road Notice 1.0.8 (build 21)** fixes a timeout when downloading the camera list. It also keeps field-verified speed limits active beyond 30 days, until new evidence challenges or changes them. [Check your camera list](docs/SUPPORT.md#camera-database-updates) or read the [release record](docs/RELEASE.md).

Road Notice supports **iOS 17 and later**. After you enable warnings, monitoring can continue in the background when iOS permits. See the [acceptance record](docs/TESTING.md) for device and car audio tests.

Available free on the **[U.S. App Store](https://apps.apple.com/us/app/road-notice/id6812094105)**. Maintained by **Alonso Indacochea**. [Website and setup instructions](https://finemenot.xyz/) · [Release notes](CHANGELOG.md).

- [Supported iOS versions and iPhones](docs/SUPPORT.md)
- [Data coverage and reconciliation](docs/DATA.md)
- [Census metro coverage and weekly source checks](docs/METRO-COVERAGE.md)
- [Speed-check behavior and coverage](docs/SPEED-CHECK.md)
- [Road-following zones and staged coverage](docs/ROAD-ZONES.md)
- [Stationary power and automatic driving recovery](docs/BATTERY-MONITORING.md)
- [Build and TestFlight release](docs/RELEASE.md)
- [App Review findings and approved resubmission](docs/APP-REVIEW.md)
- [Jev integration plan](docs/JEV-PLAN.md)
- [Tests and physical acceptance](docs/TESTING.md)
- [On-device alert log](docs/ALERT-LOG.md)
- [Research and implementation plan](docs/PLAN.md)
- [Sources, privacy and support](https://finemenot.xyz/)

## Run

Open `FineMeNot.xcodeproj` in Xcode, select your signing team and an iPhone running iOS 17 or later. `project.yml` is maintained with XcodeGen; the generated project is committed. The shared core is a local Swift package with no third-party app dependencies.

```sh
swift test
python3 -m unittest discover -s Tests/Pipeline -v
python3 Scripts/publish_cameras.py
```

Build checks use the same iOS 17.0 minimum as distribution. The Linux job checks the support pin, publisher and road extracts on every revision. Site, Cloudflare and documentation changes alone need no Apple runner. For app changes, **Build and tests** calls the compatibility workflow and uploads both simulator artifacts from the same build. Use **iOS runtime compatibility** for a manual replay. The iOS runtime compatibility Action builds one simulator app and tests that binary on iOS 17.5, 18.5 and 26.5 after relevant app changes and on pull requests; manual runs are also available. Each runtime also runs nine deterministic pause/resume controller contracts, including coarse first fixes and cancelled retries. iOS 17 and 26 replay a camera approach and require exactly one completed background siren. iOS 18 checks launch, the saved Quiet setting and foreground Test warning playback: hosted moving-GPS delivery also fails in a separate control app, while the complete local iOS 18 background replay passes. The hosted iOS 18 background replay remains available as a manual diagnostic. Every check saves its journal, result and Xcode evidence. These checks do not replace permission-prompt or physical car-audio tests. See [supported versions](docs/SUPPORT.md) and [the acceptance record](docs/TESTING.md).

## Camera warnings

**Quiet below speed limit** is on by default. Speed-camera warnings stay quiet at or below a usable limit when the phone has a reliable speed reading. Unknown speed or limit information can still trigger a warning. Quiet leaves red-light and combined-camera warnings on. See [speed checks](docs/SPEED-CHECK.md) and [camera matching](docs/GEOCODING-AND-IDENTITY.md).

Road Notice uses one on-device alert engine. It keeps a single location stream through stationary pauses and resumes as iOS detects movement. See [battery monitoring](docs/BATTERY-MONITORING.md) for background recovery and physical tests. The 1.8-second siren uses the selected audio output and media volume. Do Not Disturb and other Focus modes can silence notifications even when Test warning plays.

## Weekly database

Upstream source checks run Sunday at 9 p.m. Denver time, with automatic reconciliation and durable review reports in GitHub Actions. The publisher is scheduled for Monday at 12:00 a.m. `America/Denver` (Sunday night), including daylight saving. GitHub and iOS can delay execution/download. Invalid data retains the last good snapshot. The live database combines national OSM data, reviewed Albuquerque metro locations and agency feeds. The installed app downloads updates through Update now and caches them for offline use. Each release also bundles its release-time snapshot. Coverage is incomplete; all published camera records include provenance.

In **Settings → Camera database**, **Last checked** records the latest successful check. **Published** dates the installed list and can stay the same after a successful check. See [source maintenance](docs/MAINTENANCE.md) and [website and feed deployment](docs/WEBSITE.md).

## Problem reports

Use **Report a problem** in Settings to review the location-free technical details and add an explanation or Apple crash evidence. Sending a report creates a public GitHub issue. Nothing uploads automatically. See [reporting and operations](docs/REPORTING.md).

## License

The code, original icon and siren use the [MIT license](LICENSE). The camera database uses [ODbL 1.0](Data/LICENSE.md), © OpenStreetMap contributors, with source-linked municipal facts.
