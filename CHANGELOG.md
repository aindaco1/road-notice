# Release notes

## 1.0.9 (22) — January 1, 2027

- Keep Quiet through one brief GPS interruption after a reliable reading at or below the limit. The first speed reading above the limit still triggers a warning immediately.
- Show why each camera triggered a warning in new alert log entries. Driving speeds and GPS coordinates stay out of the log.

## 1.0.8 (21) — December 14, 2026

- Fix a timeout in camera database updates by reading downloads off the main thread. Keep the existing download limits and checks before replacing saved cameras.
- Keep field-verified speed limits active until new evidence changes or challenges them. Recover the November 3 observations for both Coors approaches from the December 7 feed.
- Keep Quiet silent through 45 mph on those approaches when GPS speed is reliable. Speeds above 45 mph and uncertain readings still trigger warnings.

## 1.0.7 — November 3, 2026

- Keep validated road zones active when source rechecks are overdue; partial refreshes retain existing road constraints.
- Require direction evidence for directional cameras, preventing opposing Coors warnings during a course dropout.
- Keep Quiet silent at or below a usable limit; warn above it. Renew both field-confirmed Coors 45 mph observations on November 3.
- Apply the shared zone builder to all camera kinds and regions, with mapped approach length suited to the sourced road speed and the 15-second warning target. Retain up to 650 m where available. Expand bounded road queries and activate successful refresh regions incrementally.
- Complete road acquisition for all 1,071 direction-known candidates and expand coverage to 701 road zones, including 321 red-light and one combined camera. Keep uncertain or insufficiently mapped approaches out of zone coverage.
- Explain Do Not Disturb/Focus limitations in the app, website and support docs. Critical Alerts remain disabled.
- Add regressions for offline/overdue geometry, both Coors directions, exact-limit suppression, source retention and approach length.


## 1.0.6 — October 4, 2026

- Road-following camera approach zones and automatic stationary pause/recovery.
- Both Coors north of St. Joseph cameras confirmed in field testing, with a verified 45 mph limit for Quiet below speed limit.
- A simple on-device log of camera notifications. Tapping a notification opens its entry; Quiet approaches are not logged. The latest 500 entries stay on the phone, with a Clear action and no uploads or backups.

- Incomplete road-source refreshes retain the previous cache set and its original expiry.
- Public build 19 uses a regularly updated feed supporting confirmed speed-camera areas; older releases retain a compatible feed.

Apple review and availability are tracked in [the release record](docs/RELEASE.md).

## 1.0.5 — September 25, 2026

- Reuse shared support delivery and crash-report filtering while preserving the report preview, explicit submission, matching receipts and local privacy controls.
- Camera database updates and warning behavior are unchanged.

## 1.0.4 — September 22, 2026

Camera-awareness wording replaces the ticket-saving slogan in the app and
website. Setup now reminds drivers to follow traffic laws whether or not a
warning sounds, and the Quiet setting explains that silence does not establish
a lawful speed. A neutral road-and-marker icon replaces the prohibition symbol;
the app is now named Road Notice. The repository and local project directory
are `road-notice`; the existing bundle identity, saved data and reporting endpoint
remain compatible. App Store resubmission
copy and a developer-only Jev evaluation plan are documented.

## 1.0.3 — September 16, 2026

The app now matches [finemenot.xyz](https://finemenot.xyz/): the speed-camera icon
sits beside the bold, two-line Fine Me Not wordmark. The header adapts to larger
text sizes. Camera warnings, settings and the siren work as before.

## 1.0.2 — September 15, 2026

Older iPhone? You're in. Fine Me Not now supports **iOS 17 and later**, including iOS 18 and 26.

- Added the iOS 17 location-permission flow while keeping the same camera warnings, settings and siren.
- Added automatic compatibility checks on iOS 17.5, 18.5 and 26.5 for app changes and pull requests. These cover background camera warnings on 17/26, and launch, saved settings and Test warning on 18. The test record explains the hosted iOS 18 GPS limitation.
- Updated the website's supported iPhones and setup information.

See [release availability](docs/RELEASE.md) and [test results](docs/TESTING.md). Simulator checks do not replace testing the sound on your phone and car connection.

## 1.0.1 — September 15, 2026

Found something weird? Use **Report a problem** to describe it, add optional diagnostics, review exactly what will be shared, and send it. Reports are public; sending is always your choice. Failed sends keep a draft for retry.

The website now has shorter setup and troubleshooting instructions and explains voluntary reports in the privacy policy.

## 1.0.0 — September 15, 2026

Speed cameras ahead. Keep your cash.

Fine Me Not's first 1.0 release brings free, open-source camera warnings to iPhone, with a settings screen and one brief siren. No maps, ads, subscriptions or accounts.

- Automatic camera monitoring after you enable warnings and grant Always and Precise Location.
- Speed-camera and red-light-camera warnings, including clearly labeled possible-camera areas.
- One brief siren per approach, using your selected audio connection and media volume.
- Quiet below speed limit, enabled by default for speed cameras when the phone's speed and the applicable limit are reliable. Unknown limits and red-light cameras still warn.
- An offline database with 2,695 warning locations and expanded speed-limit evidence, including reviewed Albuquerque metro coverage.
- Weekly source checks and publication through GitHub Actions, plus Update now on your phone.
- Setup, sources, privacy and support at [finemenot.xyz](https://finemenot.xyz/).

Requires iOS 27 or later. Maintained by Alonso Indacochea.

Camera coverage is incomplete, and warnings are not guaranteed. Always follow posted signs. The owner has confirmed a real Bluetooth warning with the screen locked. Low Power Mode, speaker/Silent mode, CarPlay and battery checks remain pending and will continue with 1.0. Apple availability is tracked separately in [the release record](docs/RELEASE.md).
