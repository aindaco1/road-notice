# App Store listing and submission history

**Road Notice** · [U.S. App Store](https://apps.apple.com/us/app/road-notice/id6812094105) · [Release highlights](https://finemenot.xyz/#release) · [Release status](RELEASE.md)

## 1.0.9 (22) submission — January 1, 2027

Apple confirmed [one item submitted](https://appstoreconnect.apple.com/apps/6812094105/distribution/reviewsubmissions/details/5c63bcaa-a0d2-4188-829e-ab326fa16567) at 1:14 p.m. MST. The item was **Waiting for Review**. The English (U.S.) description changed only in the Quiet and Alert log sections. The existing release settings and TestFlight groups were unchanged.

### What's New

Quiet below speed limit now handles one brief gap in GPS speed after a reliable reading at or below the limit. The first reading above the limit still triggers an immediate warning.

Open Settings → Alert log while parked to see why each camera warned. New entries explain the warning without saving your driving speed or GPS coordinates.

### Review notes summary

The reviewer instructions explain the two-second window, immediate warnings above the limit, parked audio testing and how to inspect a new notification. They also cover background location, the offline camera list, the local 500-entry limit and the exclusion of alert history from support reports.

## 1.0.8 (21) submission — December 14, 2026

Apple confirmed [one item submitted](https://appstoreconnect.apple.com/apps/6812094105/distribution/reviewsubmissions/details/3a368b62-d420-4000-b3b5-87117396e22a) at 11:47 a.m. MST. The item was **Waiting for Review**. The existing automatic release setting and immediate rollout to all users remained selected.

### What's New

Fixed a timeout that could prevent the camera database from updating. Quiet below speed limit now keeps using field-verified limits after 30 days. Updated evidence can still change or suspend a limit.

### Review notes summary

The reviewer instructions cover Update now in Settings, the difference between Published and Last checked, persistent field limits, offline operation, parked audio testing, location permissions and privacy. The description and TestFlight groups were unchanged. The exact submitted text is retained in the local release record.

## 1.0.7 release copy — November 4, 2026

Apple confirmed submission of **1.0.7 (20)** on November 4. Version 1.0.7 was Ready for Distribution by the time 1.0.8 was submitted. See the [release record](RELEASE.md).

Quiet now stays silent at or below a usable speed limit. Road-aware approaches
keep working when database source checks are overdue, and a brief loss of travel
direction no longer triggers an opposing camera. Expanded road zones cover
701 cameras, including supported red-light cameras, with warning lead based on
sourced road and speed information. Both Coors north of St. Joseph limits have
been reconfirmed at 45 mph.

The saved description, What's New and review notes explain that Do Not Disturb
and other Focus settings can silence alerts unless Road Notice is allowed
through. Road Notice does not use Critical Alerts. Test warning checks the
current audio connection, not future background delivery.

The following listing and submission records are historical.

## October 7 submission record

**Apple status at submission:** Road Notice **1.0.6 (19), Waiting for Review**, submitted
October 7, 2026 at 17:40 MDT with automatic release after approval selected.
Version **1.0.5 (13)** remains Ready for Distribution. The website and
GitHub release are published separately. See the [approved listing](APP-REVIEW.md#submitted-listing--version-104-12)
and [release record](RELEASE.md). The copy below is retained as submission history.

**Historical submitted copy.** Apple rejected 1.0.0 (8) on September 22, 2026
under Guideline 5 (Legal), as shown in the owner's rejection PDF. The listing
below preserves the original submission; it is not the next submission's copy.
Use [the approved resubmission and response](APP-REVIEW.md) for the current listing.

**1.0.1 reporting update:** source version 1.0.1 (9). Voluntary public reports change the privacy disclosure; the 1.0 Data Not Collected answer below is historical. See [REPORTING.md](REPORTING.md). Distribution verification is recorded separately from the existing 1.0 submission.

Submitted September 15, 2026 at 02:10 MDT: **1.0.0 (8), Waiting for Review**. Free U.S. distribution and automatic release after approval are saved. The original Data Not Collected answer was later replaced for the 1.0.1 reporting feature; private review contact details remain only in App Store Connect. See [the release record](RELEASE.md).

## Listing fields

- Name: Fine Me Not
- Subtitle: Free speed camera warnings
- Version: 1.0.0
- Category: Utilities
- Price: Free
- Initial availability: United States (the camera database covers the United States)
- Support URL: https://finemenot.xyz/#support
- Marketing URL: https://finemenot.xyz/
- Privacy policy URL: https://finemenot.xyz/#privacy
- Copyright: 2026 Alonso Indacochea
- Keywords: speed,camera,red light,warning,driving,traffic,alert,Albuquerque,free
- Sign-in required: No
- Release: Automatically after Apple approval

## Promotional text

Speed cameras ahead. Keep your cash. Free camera warnings for iPhone, with a brief siren, weekly camera-list updates, and no ads or subscriptions.

## Description

Speed cameras ahead. Keep your cash.

Fine Me Not gives you a heads-up when you're approaching a listed speed or red-light camera. One brief siren. A few settings. That's the app.

It's free and open source. No ads, subscriptions, accounts or maps to fuss with. Maintained by Alonso Indacochea.

TURN IT ON ONCE
Enable Camera warnings, allow Always and Precise Location, and let Fine Me Not monitor while you drive. It uses background location so it can warn you with the screen locked or another app open, when iOS permits. You don't have to start a session for every drive.

HEAR THE WARNING
The siren uses your iPhone speaker or selected car audio connection, including Bluetooth and CarPlay audio. It plays as media, so Silent mode doesn't mute active playback. Your media volume and car input still matter. Use Test warning while parked. There is no CarPlay dashboard app.

FEWER UNNECESSARY SIRENS
Quiet below speed limit is on by default. For speed cameras, it can hold the siren when your measured speed is safely below a reliable applicable limit. If your speed or the limit is unknown, it still warns. Red-light warnings stay on. Posted signs always take priority.

A CAMERA LIST THAT KEEPS IMPROVING
The database combines public U.S. camera information with reviewed Albuquerque metro locations. Some locations are approximate and labeled as possible cameras. Weekly updates bring in source changes and speed-limit information; your phone downloads them when it can. You can also tap Update now. The saved list works offline when GPS is available.

YOUR LOCATION STAYS ON YOUR PHONE
Location and speed are processed on your iPhone. Fine Me Not doesn't upload your route or keep a trip history. There's no advertising or analytics SDK. The privacy policy explains website and download hosting logs.

SET IT UP BEFORE YOU DRIVE
Requires iOS 27 or later. Allow Always and Precise Location, allow notifications, turn up media volume, and test your usual audio connection while parked. Setup instructions are at finemenot.xyz.

Camera information can be incomplete, outdated or approximate. GPS, permissions, iOS background limits, battery state and audio interruptions can prevent a warning. Continuous background location uses battery. Reopen the app after force-quitting or restarting your phone. Fine Me Not doesn't guarantee a warning, a correct speed limit or that you'll avoid a ticket. Follow posted signs, traffic laws and road conditions, and keep your attention on driving.

## Review notes

No account, payment, subscription or sign-in is required. The app is a camera proximity warning utility, not a navigation or radar-detection app. It needs Always and Precise Location for background approaches. All camera matching and speed checks run on the phone; coordinates and routes are not uploaded.

Enable Camera warnings and grant the requested location and notification permissions. If the initial location prompt only offers While Using, choose it, then use Open location settings to select Always and Precise. Use Test warning while stationary to hear the original 1.8-second siren. Turn up media volume first.

Background location is the core feature. Audio is only activated briefly for warnings; there is no silent-audio keepalive. The app does not request the critical-alert entitlement. CarPlay support means routing audio through the system-selected car connection, not a CarPlay interface.

The bundled database works offline. Update now downloads a public HTTPS manifest and camera database from finemenot.xyz. Approximate locations are marked Possible speed camera. Quiet below speed limit is on by default for speed-only cameras; unknown speed/limit data and red-light/combined cameras continue to warn.

## Privacy answers and supporting evidence

The app has no advertising, tracking, analytics or account SDK and does not transmit location, speed, camera encounters or diagnostic reports automatically. Camera matching is local. The on-device latest audio record and user preferences are not collected by the developer. Copy diagnostics only places a report on the clipboard; the user decides whether to share it. The public hosting providers may process ordinary connection logs, as explained in the privacy policy. Confirm the final App Store questions against these behaviors and the shipped privacy manifest.

## Distribution notes

The Apple developer team remains Volver Health LLC, as the owner explicitly selected. Project maintenance and copyright credit are Alonso Indacochea. Private App Review contact details are entered in App Store Connect and must not be committed here. Screenshots must show the actual release UI, with no fabricated device-test claims.

## Published privacy update for 1.0.1

On September 15, 2026, Customer Support, Crash Data and Other Diagnostic Data
were published for App Functionality, linked to identity and not used for tracking.
This replaces the historical 1.0 Data Not Collected label above. The categories
match the 1.0.1 privacy manifest. Support text may identify someone; automatic
fields exclude location, camera IDs/names, speeds and accessory names. All uploads
require reviewing a report and explicitly tapping Send report.

Suggested 1.0.1 What's New:

> Found something weird? You can now report a problem right from Settings. Add
> an optional explanation, choose whether to include technical details, review
> everything and send it to the public GitHub issue tracker. No GitHub account
> needed. Failed sends keep a draft so you can retry. The website has clearer
> setup, troubleshooting and privacy information too.

## Prepared compatibility update — 1.0.2 (10)

Minimum iOS 17.0. This compatibility update was initially distributed through TestFlight. The approved 1.0.4 listing now says “Requires iOS 17 or later” and retains the reporting privacy categories published for 1.0.1. The original 1.0.0 listing above is historical.

Suggested What's New:

> Older iPhone? You're in. Fine Me Not now supports iOS 17 and later, including iOS 18 and 26. Same simple setup, background camera warnings and optional problem reports.
