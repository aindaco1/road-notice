# Quiet below speed limit

The setting is **on by default**. Switching it off restores speed-camera sirens. Test warning always plays. Red-light and combined cameras always warn.

The current database enriches existing camera identities with agency camera limits, explicit OSM camera tags, road-matched estimates, and conservative lower bounds. It does not add a second camera matcher or a second database. See the generated [coverage report](../Data/Review/speed-limit-coverage.md) and [per-camera evidence](../Data/Review/speed-limit-coverage.json) for current counts, values, sources, alternatives and missing-data reasons. The denominator is speed and possible-speed approaches; red-light/combined records are excluded.

## What can silence a siren

A reliable quiet reading requires a usable GPS fix no more than three seconds old, a measured nonnegative speed, speed uncertainty of 0–2 m/s, and an approved value that is still active. Measured speed must be **at or below** that value. The uncertainty check does not add a margin to the threshold. Displacement-derived speed cannot establish a quiet reading.

### Brief interruptions in 1.0.9 (22)

On a matched approach, the first reported speed above the limit warns immediately, even if speed accuracy is poor. The engine never averages readings or waits for a second above-limit sample. If measured speed is missing and the existing displacement estimate exceeds the limit, the engine also warns immediately and records that measured speed was unavailable.

After a reliable quiet reading, the engine can wait through **one** missing, uncertain or mistimed speed reading for the same camera and unchanged limit. The two sample timestamps must be within two seconds, and the last reliable sample must be no more than five seconds old at delivery. These bounds allow for the normal three-second freshness window plus two seconds between samples.

The next matching update decides again. A reliable reading at or below the limit restores Quiet. Continued uncertainty warns. A first uncertain match, an unknown or expired limit, Quiet off and red-light or combined cameras still warn immediately. Waiting never starts a cooldown or schedules a timer. If iOS stops delivering locations, the app cannot detect acceleration until updates resume. Version 1.0.8 warns on the first unreliable reading even after a quiet match.

## Evidence for a speed limit

An approved value has one of five evidence bases.

- **Agency posted:** a current camera-ID or exact reviewed location join to an agency's posted-limit field/table.
- **Field verified:** a dated observation of the posted limit for one reviewed approach, with source and evidence retained. It remains active until new evidence changes or challenges it. Publication preserves the original observation date. The November 3 Coors northbound/southbound observations are 45 mph; see [field verification](COORS-FIELD-VERIFICATION.md).
- **OSM posted:** an explicit numeric maxspeed on the camera or its enforcement relation. Bare OSM numbers mean km/h; explicit mph remains mph.
- **Road matched:** an estimate from the named, aligned monitored road or explicit OSM membership. This is not a field-verified sign reading. NMDOT's unit is recorded as an inference from its US roadway/HPMS convention, rather than asserted as an explicit field declaration.
- **Conservative lower bound:** the minimum of fully parsed alternatives or an established reduced school/park limit. For example, a school camera with a 20 mph reduced limit can use 20 throughout the day; this does not assert that its beacon is on. Conflicting credible 30/35 mph values use a 30 mph bound, not an asserted 35 mph limit.

Unknown conditions and variable limits with no known lower bound remain ineligible. A lone directional limit cannot fill the opposite direction. An ordinary street limit cannot replace a known school-camera limit. Numerical enforcement tolerances, advisory/design speeds and citywide defaults are not treated as camera-specific posted limits.

An OSM camera with only a general conditional rule also needs a current base limit from a separate source. The resolver uses the lowest applicable value and expires the result when either source expires. Unparsed rules, average-speed enforcement and school warnings without specific evidence keep the siren active.

## Road matching

The resolver checks names, distance, approach bearing, available one-way tags and grade separation. Unnamed matches need a road within 12 m, with different-road alternatives at least 15 m farther away. Multiple segments or carriageways of the same named road can supply a conservative minimum only when every plausible segment has usable evidence. Named/member matches must be within 45 m. Approximate warning areas are sampled along their **entire geometry** every 30 m; an uncovered or ambiguous section prevents a road-only approval. A road provider missing an attribute is not a conflicting value when another provider describes the same named and aligned centerline. Unknown limits on a distinct plausible road still block the match.

On reviewed corridors a named NMDOT segment can fill a blank OSM speed only if it follows every sample within 12 m and 35° of the road axis. Variable or unresolved limits still block the match. Corridor endpoint nodes mark intersections. Only point devices use node membership to identify a monitored road. Undirected mobile corridors consider both carriageways.

Fresh direct OSM ways supersede older OSM-derived Overture mirrors. Mirrors are not independent corroboration. Road evidence IDs are separate from camera identity IDs, so an inferred limit cannot become an identity/geometry fact on the next refresh. A moved agency device or a removed agency limit cannot renew the old camera's value.

## Freshness and maintenance

GitHub Actions queries agency pages/feeds, camera-local OSM roads, NMDOT, Seattle and NYC streets on **Sunday at 21:00 America/Denver**, before Monday's midnight publication. It also checks Overture's latest public release and rebuilds resumable regional camera-local extracts when the release or camera geometry changes. Each region keeps its own evidence date; failed regions cannot discard successful ones. Overture releases are monthly; weekly checks do not invent weekly map observations. Requests contain public camera coordinates only.

**Field observations.** A reviewed approach carries a dated `speedLimitObservation` with a `field/` source ID, HTTPS evidence link, description, value and unit. The publisher keeps the exact date and selects the field value when other evidence is missing, stale or agrees. A higher automated value prompts review and cannot raise the threshold. A credible lower value limits suppression to the lower bound while that source remains current. An unresolved variable or conditional limit prevents suppression.

The publisher records lower or unresolved evidence in `fieldLimitHolds` in the publisher state. A failed or stale source check cannot restore the old higher value. The maintenance queue flags the approach for review. A newer dated field observation can replace the old one once the conflict is resolved. Removing the observation from the override withdraws that field value.

**Automated sources.** Agency, OSM, road-matched and conservative bounds expire 30 days after their evidence check. Overture additionally has a hard expiry 45 days after its release date. Source edit dates, release dates and source lineage remain in the evidence report: a successful download is not a new sign inspection. Failed, incomplete, rate-limited or suspiciously smaller responses retain the last successful source without advancing its date. Acquisition has time, response-size, memory and scratch-disk limits; the maintenance report records failures and backoff.

The [Chicago DOT camera FAQ](https://www.chicago.gov/city/en/depts/cdot/supp_info/children_s_safetyzoneporgramautomaticspeedenforcement/automated_speed_enforcementfrequentlyaskedquestions.html) supplies the recurring school and park program check. Only matched street cameras in the active city inventory qualify for the conservative 20 mph bound. The policy reader checks both sections and their speed values. Changes trigger review. The [city code review](DATA-RESEARCH.md) remains separate. HPMS and Mapillary are inactive.

Albuquerque city currently has two unresolved areas: southbound Carlisle between Hilton and Delamar, and southbound Unser near Gwin. Available road evidence does not cover each entire warning area; nearby studies describe different road sections or Gwin Road itself. These areas continue warning. See the generated report for the wider metro and national gaps.

## App compatibility and verification

Build 7 already decodes these optional `speedLimit` values and ignores the added evidence metadata. `conditional: false` describes an unconditional **suppression bound** when `semantics` is `conservative-suppression-bound`; it does not claim the original posted limit is unconditional. Unknown actual conditions are never sent to the app as an approved higher limit.

Persistent field limits require **1.0.8 (21) or later**. Schema 1 retains `validUntil` so older apps can still read the feed and apply their original expiry rule. For approved `field-verified` limits with a field source ID, the app treats that date as a review date. Other limits still expire. Temporary camera deadlines are separate.

Older feeds such as December 7 could retain a reviewed observation after dropping the selected limit. Build 21 can recover it when no selected limit is present. A published selection always wins, even when that selection has expired. The revised publisher omits rejected observations from the public camera record so the fallback cannot undo a conflict decision. The evidence ledger retains the candidates for review.

Pipeline tests exercise units, variable/conditional values, source expiry/removal/movement, street names, direction, grade separation, ambiguous parallel roads, full corridors, conflicting values and separate identities. Swift tests decode the actual published snapshot with the app's current schema and verify that red-light/combined cameras remain unsuppressed. These checks do not replace real-device driving/audio acceptance.

Apple: [CLLocation.speed](https://developer.apple.com/documentation/corelocation/cllocation/speed), [speedAccuracy](https://developer.apple.com/documentation/corelocation/cllocation/speedaccuracy). Source research: [DATA-RESEARCH.md](DATA-RESEARCH.md).
