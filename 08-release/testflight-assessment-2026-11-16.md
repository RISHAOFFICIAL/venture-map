# Venture Map to TestFlight: Assessment (Nov 16, 2026)

**Bottom line:** $0 new spend. Developer membership already active (enrolled Sep 11, 2026, auto-renews Sep 11, 2027). Code is complete and demo-proven. Path is Xcode Cloud, included with membership. Two small code fixes are mandatory before any build ships, plus a bundle ID decision.

## Repo and project state

- Repo: https://github.com/RISHAOFFICIAL/venture-map (public). One commit, `45eafe4`, Nov 4, 2026. Local clone ~/workspace/apps/venture-map in sync with origin/main.
- Stack: SwiftUI, 63 Swift files, MapKit, no backend, no third-party SDKs, no secrets in code. Demo video from class shows it working (sign-in, Detroit map, adding events, search, profile). Never compile-verified outside the Academy Macs; no CI.
- Version 1.0 (build 1); deployment target iOS 27.0 (README says iOS 26+, inconsistent); bundle ID `VentureMap2` (not reverse-domain); development team `63HL29X6WM` set (unverified whose team, likely Ashton's or the Academy's); automatic signing; targets iPhone + iPad + Mac.
- App icon complete, including 1024px marketing icon.
- Non-issues: duplicate UserLocationProvider.swift already excluded from target; dead `VentureMap 2/` folder not in build (cleanup only).

## Code fixes required before TestFlight (need Risha's approval, then Muse implements)

1. MUST: location permission string missing. App requests location but has no NSLocationWhenInUseUsageDescription. iOS kills an app that requests location without it.
2. MUST: no PrivacyInfo.xcprivacy manifest. App uses UserDefaults (@AppStorage), a required-reason API. Declare NSPrivacyAccessedAPICategoryUserDefaults (reason CA92.1).
3. SHOULD: bundle ID to reverse-domain. DECIDED Nov 16: com.lexissapphirestudio.venturemap (Lexis Sapphire Studio, NOT HGH Management Group; Risha is working with Ashton on Venture Map). Set before first App Store Connect record; cannot change after release.
4. SHOULD: deployment target iOS 27.0. Testers (including Ron) need iOS 27. Consider lowering to 26.0 if code allows; verifiable only at first compile. Confirm her own iPhone runs iOS 27.
5. SHOULD: device family. iPad and Mac targets mean review checks those too. Consider iPhone-only for v1.
6. No shared scheme in repo. Xcode Cloud needs one; she ticks "Shared" in Xcode's scheme manager, or it can be hand-written.

## Functional gaps (not build blockers)

- No persistence. Events live in @State, seeded from static sample data. Added/edited events lost on relaunch. README claims SwiftData but there is none in code. Biggest v1 gap for Ron to actually use it. TestFlight can ship as a demo without it.
- Organization search points at http://localhost:8787. Node proxy not deployed; real org search will not work on any device. Fails gracefully to clearly labeled sample data. Making it live needs a free host (Render free tier or similar) plus free Tavily API key (1,000 searches/mo) and optional free Gemini key; accounts/keys only Risha can create. $0 on free tiers.
- Auth is a local demo gate. Any org name/email signs in; password never validated or stored; Guest Mode exists. Fine for TestFlight. For Beta App Review and App Store, reviewer notes must state: no backend, accounts local-only, any credentials work, Guest Mode needs no login.

## TestFlight requirements

- Membership active since Sep 11, 2026; Paid Applications Agreement accepted Sep 14, 2026.
- Internal testing (Risha): up to 100 App Store Connect users, no Beta App Review, available once processing finishes. $0.
- External testing (Ron): up to 10,000 testers; first build of a version needs Beta App Review with reviewer notes. Guest Mode gives reviewers a no-login path. $0.
- Builds expire 90 days after upload.
- App Store Connect app record must be created by Risha (her sign-in): name, bundle ID, SKU, language. Privacy policy URL required before external TestFlight/App Store review; internal TestFlight needs only the record.

## How a build gets produced (Linux VM, no Xcode)

- Recommended: Xcode Cloud. 25 compute hours/month included with membership. One-time setup on her MacBook Air M2 (macOS 27.2, Xcode 27.2): clone repo in Xcode, sign in with her Apple ID, let automatic signing run, share the scheme, create workflow (Integrate > Xcode Cloud > Create Workflow), authorize GitHub connection. After that, pushes to main build on Apple's machines. She already did equivalent steps for Parking Ticket Fighter (cloned Nov 8, added iPhone destination).
- Free alternative for compile-checking only: GitHub Actions. Repo is public, so standard macOS runners are unlimited and free. Unsigned simulator build can verify compilation with zero secrets. Signed TestFlight upload via Actions would need her App Store Connect API key plus signing cert/profile as GitHub secrets, only she can create. More complex, not the playbook route.

## Metadata and assets

- Have: app icon (full set), app name, version 1.0.
- Missing for external TestFlight / App Store: privacy policy hosted page ($0 on existing GitHub Pages), support URL, App Store description, subtitle (30 chars), keywords, category, screenshots from a real build, age rating answers, App Privacy answers, export compliance, reviewer notes. Nothing drafted yet.
- Missing for internal TestFlight: nothing beyond the app record and the build.
- Name check: "VentureMap" availability must be checked live in App Store Connect at record creation.

## Step-by-step plan

1. Risha decides (no cost): iPhone-only vs iPhone+iPad+Mac, deployment target 27 vs 26. Bundle ID DECIDED Nov 16: com.lexissapphirestudio.venturemap. Persistence DECIDED Nov 16: build saving (SwiftData) in FIRST, before TestFlight; v1 does not ship as a no-save demo.
2. Fix pass + persistence (Muse, approved Nov 16; code COMPLETE Nov 16, push BLOCKED on GitHub approval): location purpose string added, privacy manifest added, bundle ID changed to com.lexissapphirestudio.venturemap, SwiftData persistence for events added, dead `VentureMap 2/` folder and duplicate icon set verified unreferenced and ready to delete. All changes are uncommitted in the local clone; push manifest saved at ~/workspace/apps/venture-map-push-manifest.txt (11 files). Push attempted twice Nov 16 morning via the GitHub connector: first approval card expired untapped after 30 min, second card's invocation died in a runtime restart (card still shows pending but is orphaned). Push, cleanup commit, and CI verification all wait on a fresh push attempt while Risha is available to approve the card promptly. Do NOT bypass the approval with a direct git push.
3. Optional free compile check: GitHub Actions simulator build on the public repo, $0, no secrets.
4. Her Mac session, one time (~30-45 min): clone venture-map in Xcode, sign in, confirm the development team is hers (switch if 63HL29X6WM is not), share the scheme, create the Xcode Cloud workflow, authorize GitHub.
5. App Store Connect (Risha): create the app record, confirm name availability, create an internal TestFlight group with herself.
6. First build: Xcode Cloud builds on push; she installs via TestFlight on her iPhone (must run iOS 27 unless target lowered) and smoke-tests: add event, view map, reach screen, guest mode.
7. External to Ron: draft Beta App Review notes (Guest Mode path, local-only accounts, org search fallback), she approves the external release, invite Ron by email.
8. App Store (later, after TestFlight proves it): decide on SwiftData persistence, deploy org search proxy if wanted, write privacy policy and store copy, capture screenshots, submit. Submission itself is $0.

## Costs and Risha-only blockers

- New spend for TestFlight: $0. For the App Store: $0. Only recurring cost is the membership she already holds (auto-renews Sep 11, 2027).
- Only Risha can: create the App Store Connect app record; do the one-time Xcode Cloud setup on her Mac; confirm/switch the development team; approve the bundle ID and code fixes; approve any external TestFlight release and any App Store submission; create proxy host and Tavily accounts if live org search is wanted; confirm her iPhone runs iOS 27 (or approve lowering the target).

Playbook note: Venture Map predates the playbook's stage gates (class project); this maps to Stage 7/8 release preparation. Nothing submits and no external TestFlight release goes out without her explicit approval for that exact item.
