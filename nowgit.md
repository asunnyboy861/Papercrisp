# Papercrisp — GitHub Delivery

## Repository
- URL: https://github.com/asunnyboy861/Papercrisp
- Branch: `main`
- Project: `Papercrisp.xcodeproj` (generated from `project.yml` with xcodegen)
- Bundle ID: `com.zzoutuo.Papercrisp`
- Minimum iOS: 17.0

## What Is In The Repository
- Complete SwiftUI app source under `Papercrisp/` (Scan, Library, Detail, Print Again, Receipts, Ask, Paywall, Settings, Feedback, Store, Engine, OCR, AI, Export, Core, Models, Resources)
- Localization: `Papercrisp/Resources/Localizable.xcstrings` (481 keys × 8 locales) and `InfoPlist.xcstrings`
- Privacy manifest and asset catalog with generated app icon
- Unit tests (`PapercrispTests/`) and UI tests (`PapercrispUITests/`) including fixture photos
- Project documents: `us.md`, `price.md`, `capabilities.md`, `app_review_info.md`, `icon.md`, `improvement_plan_1.md`
- Public landing/policy pages in `docs/` and Pages workflow in `.github/workflows/deploy.yml`

## Live URLs
- Landing: https://asunnyboy861.github.io/Papercrisp/
- Support: https://asunnyboy861.github.io/Papercrisp/support.html (HTTP 200 verified)
- Privacy: https://asunnyboy861.github.io/Papercrisp/privacy.html (HTTP 200 verified)
- Terms: https://asunnyboy861.github.io/Papercrisp/terms.html (HTTP 200 verified)
- Pages workflow: https://github.com/asunnyboy861/Papercrisp/actions/workflows/deploy.yml (completed success)

## Local-Only / Confidential Files (Gitignored — Never Push)
- `.env` and any `.env.*`
- `keytext*.md` (ASO metadata and strategy)
- `keytext_inventory.md`
- `COMPETITOR_REPORT.md`
- `app_audit*.md`
- `Papercrisp/GLMProxySecret.txt` (Debug-only proxy devKey; Release build excludes it and was verified clean)

## Verification Commands
```bash
cd /Volumes/ORICO-APFS/app/APP/IOS-APP/2026/202612/Papercrisp
xcodegen generate
xcodebuild -project Papercrisp.xcodeproj -scheme Papercrisp \
  -destination 'platform=iOS Simulator,name=iPhone 17e' build
xcodebuild test -project Papercrisp.xcodeproj -scheme Papercrisp \
  -destination 'platform=iOS Simulator,id=<UDID>' -only-testing:PapercrispTests
xcodebuild test -project Papercrisp.xcodeproj -scheme Papercrisp \
  -destination 'platform=iOS Simulator,id=<UDID>' -only-testing:PapercrispUITests
```
Note: UI tests require a simulator with the worksheet and receipt fixture photos added to Photos (`xcrun simctl addmedia <UDID> PapercrispTests/Fixtures/worksheet.png PapercrispTests/Fixtures/receipt.png`) and may need the Simulator outside a restricted shell so XCTest can reach instruments. Deep AI UI test needs network access and the Debug devKey embedded by the build phase.

## Release Checklist Status
- [x] App source + tests compiled for iPhone simulator, iPad simulator, generic iOS device, and Release simulator
- [x] Release bundle verified free of GLM test secret
- [x] Policy pages deployed and reachable
- [x] Unit tests 17/17, UI tests 5/5 on fresh simulator
- [x] 8-language catalog compiled and runtime checked (German, Simplified Chinese, iPad Chinese)
- [ ] App Store Connect products/paid apps agreement/App Privacy — manual portal actions (see `capabilities.md` and `app_review_info.md`)
