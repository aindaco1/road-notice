# Website and app links

Canonical website: **https://finemenot.xyz/**. Sources, privacy and support are sections on this one barebones page: `#sources`, `#privacy`, `#support`. `App/AppLinks.swift` owns the app’s website and database base URLs.

The public page is written for drivers, with features, a six-step permission/setup guide, compatibility, troubleshooting, camera coverage, privacy and a legal disclaimer. Its maintainer and privacy contact is **Alonso Indacochea**. The Apple signing team's name is not the website's maintainer credit. Road Notice is available free on the U.S. App Store; the header links directly to https://apps.apple.com/us/app/road-notice/id6812094105 and states the U.S. availability and iOS 17 minimum. Release copy does not promise universal background/audio reliability.

Website and documentation updates use the existing Pages workflow and do not require a new iPhone build or App Store release.

`Scripts/stage_site.py` copies the canonical app icon from the asset catalog to `/app-icon.png`; the same file supplies the header, favicon and Apple touch icon. The website workflow watches the app-icon directory so future icon changes deploy automatically. Coverage figures are filled from the published summary, not edited into the page by hand.

The setup copy was checked against `SettingsView`, `MonitoringController`, `AlertPresenter`, the app entitlements, and Apple's current [location](https://support.apple.com/en-us/102515), [notifications](https://support.apple.com/guide/iphone/change-notification-settings-iph7c3d96bab/ios), [Focus](https://support.apple.com/guide/iphone/allow-or-silence-notifications-for-a-focus-iph21d43af5b/ios) and [Low Power Mode](https://support.apple.com/en-us/101604) guidance on September 15, 2026. Keep permission names and setup steps in sync with the app. Notifications support the visual warning and fallback sound; the siren uses direct media playback. Do not imply that allowing notifications guarantees background location, that every Focus offers the same controls, or that Silent-mode playback overrides zero media volume.

## Hosting and automatic HTTPS renewal

Cloudflare manages DNS and public HTTPS for `finemenot.xyz` and `www.finemenot.xyz`. Keep **Universal SSL**, **Full (strict)** and **Always Use HTTPS** enabled. [Universal SSL](https://developers.cloudflare.com/ssl/edge-certificates/universal-ssl/) automatically issues and renews the public certificate. GitHub manages the separate certificate for `*.github.io`.

| Cloudflare name | Type | Address | Proxy | Handler |
|---|---|---|---|---|
| `finemenot.xyz` | A | `192.0.2.1` | Proxied | Worker route `finemenot.xyz/*` |
| `www.finemenot.xyz` | A | `192.0.2.1` | Proxied | Single Redirect to the apex |

Both records use automatic TTL. [Cloudflare documents this placeholder address](https://developers.cloudflare.com/fundamentals/manage-domains/redirect-domain/) for requests handled entirely at the edge. Keep proxying on. A DNS-only record would send visitors to an unroutable address.

- The zone's Single Redirect matches `(http.host eq "www.finemenot.xyz")` and returns HTTP 301 to `concat("https://finemenot.xyz", http.request.uri.path)` with query strings preserved.
- The [road-notice-site Worker](../Cloudflare/website.mjs) reads the public files from `https://aindaco1.github.io/road-notice/` over verified HTTPS. It only serves GET and HEAD and omits cookies, authorization and query parameters from upstream requests. Its [route configuration](../Cloudflare/wrangler.toml) disables workers.dev and preview URLs. There are no secret bindings.
- In [GitHub Pages settings](https://github.com/aindaco1/road-notice/settings/pages), keep the custom domain **blank**, HTTPS enforced and deployment via GitHub Actions. Restoring the custom domain redirects the Worker back to itself. The Worker returns 502 on an unexpected upstream redirect to prevent a loop.
- The existing `data.yml` workflow stages `Site/` and `Data/Published/` using `Scripts/stage_site.py`. Site edits and weekly camera refreshes still publish through GitHub Pages. They require no Worker deployment or app release. Only Worker code changes need a separate deployment.

## Verification and recovery

Run these checks from the repository root.

```sh
gh api repos/aindaco1/road-notice/pages --jq '{html_url,cname,https_enforced,build_type}'
curl --compressed -fsSI https://aindaco1.github.io/road-notice/
curl -fsSIL 'http://www.finemenot.xyz/data/v2/manifest.json?check=1'
node --test Cloudflare/website.test.mjs
python3 Scripts/check_site.py
```

Expect the Pages origin to respond directly with HTTP 200 and the public redirect to preserve the path and query at `https://finemenot.xyz`. The Python check verifies the page, icon, sections, both manifests (`/data/` and `/data/v2/`), immutable downloads, SHA-256 digests, versions, record counts, aliases and coverage. The manual [Verify website HTTPS workflow](https://github.com/aindaco1/road-notice/actions/workflows/verify-website.yml) runs that check from GitHub and retries for up to an hour with read-only permissions. Check **Update now** separately on a device for an iPhone release.

If HTTPS fails, check the Cloudflare certificate status, DNS records, redirect and Worker route. For a 502, check the GitHub Pages project URL directly for a TLS error or a redirect. A 3xx from that origin can mean an old custom domain was restored. After a domain change, inspect `Age` and `Vary` as GitHub can cache the old redirect separately for compressed and uncompressed responses. A Cloudflare 403 with [error 1010](https://developers.cloudflare.com/support/troubleshooting/http-status-codes/cloudflare-1xxx-errors/error-1010/) can affect generic clients such as Python's default urllib user agent. Use an identifying user agent as the app and site checker do.

Keep the app URLs unchanged. To test Worker packaging use `wrangler deploy --config Cloudflare/wrangler.toml --dry-run` and omit `--dry-run` only to publish a reviewed change to the domain's Cloudflare account.

## December 14, 2026 incident

The [September activation](https://github.com/aindaco1/road-notice/actions/runs/34929772047) relied on GitHub issuing a second certificate for the same custom hostnames behind Cloudflare. That certificate expired on December 13 Mountain time. Cloudflare's own certificate had renewed, but Full (strict) rejected the expired origin certificate with HTTP 526. GitHub kept reporting `bad_authz` even after direct DNS validation passed and provisioning was restarted. The current setup removes that dependency and retains strict TLS verification.

After the switch, the [December 14 verification run](https://github.com/aindaco1/road-notice/actions/runs/49352707989) and local checks both passed. Each feed delivered 2,922 records. The public v2 manifest matched `Data/Published/manifest.json` on GitHub, and both immutable downloads and their `cameras.json` copies matched their respective SHA-256 digests.

## Release copy and publishing

The [1.0.9 release section](https://finemenot.xyz/#release) explains how Quiet handles a brief interruption and when an above-limit reading triggers a warning. The [privacy notice](https://finemenot.xyz/#privacy) describes the new on-device warning reasons. The [update guide](https://finemenot.xyz/#updates) distinguishes a successful check from a newly published list. Keep those labels aligned with `App/SettingsView.swift`. The download link points to the current app’s `/data/v2/cameras.json`. Older clients still use `/data/`.

For a new release, update `Site/index.html`, [release notes](../CHANGELOG.md) and [support](SUPPORT.md). Keep coverage in the generated section so the counts follow the weekly data. A push changing `Site/` on `main` starts [Camera database and website](../.github/workflows/data.yml). The publisher uploads the Pages artifact before the separate deployment job starts. Check the public release text and run the HTTPS verification above after deployment.
