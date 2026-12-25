# Capabilities Configuration

## Manual Configuration Required (Do These in App Store Connect / Developer Portal)

| # | Capability | Status | Steps |
|---|------------|--------|-------|
| 1 | App Store Connect In-App Purchases | Pending (portal) | Create subscription group `Papercrisp Pro`; add auto-renewable products `com.zzoutuo.Papercrisp.pro.monthly` ($3.99/month) and `com.zzoutuo.Papercrisp.pro.yearly` ($19.99/year); add non-consumable `com.zzoutuo.Papercrisp.pro.lifetime` ($49.99); add consumables `com.zzoutuo.Papercrisp.credits.100` ($4.99), `com.zzoutuo.Papercrisp.credits.400` ($14.99), `com.zzoutuo.Papercrisp.credits.1000` ($29.99). Add localized display name/description from `price.md`. |
| 2 | Paid Apps Agreement, tax, and banking | Pending (portal) | Complete in App Store Connect → Business so products can load and be purchased. |
| 3 | App Privacy answers | Pending (portal) | Declare Contact Info (Name, Email) and User Content (Other User Content) collected only for Customer Support, linked to the user-provided contact, not used for tracking. Everything else: Data Not Collected. Matches `Papercrisp/PrivacyInfo.xcprivacy` and `docs/privacy.html`. |
| 4 | App Store listing | Pending (portal) | Use `keytext.md` (Title, Subtitle, Promotional Text, Description, Keywords, What's New, Review Notes) and `price.md`. Support URL: https://asunnyboy861.github.io/Papercrisp/support.html. Marketing URL: https://asunnyboy861.github.io/Papercrisp/. Privacy: https://asunnyboy861.github.io/Papercrisp/privacy.html. Terms: https://asunnyboy861.github.io/Papercrisp/terms.html. |
| 5 | Review contact & demo notes | Pending (portal) | Paste `app_review_info.md` content into App Review Information. No demo account is required. |
| 6 | Signing on a new Mac | Automatic | Sign into Xcode with the team Apple ID; project-level `DEVELOPMENT_TEAM` is already set to `JP4TN5PTS3`. |

Items 1–5 are App Store Connect portal actions, not code blockers. On simulator without products the paywall shows a clear "Retry store" state, fallback prices, legal links, and Not now; once products exist it loads StoreKit prices and enables purchase.

## Optional / Deferred Capabilities

| Capability | Status | Notes |
|------------|--------|-------|
| iCloud / CloudKit sync | Not included in v1.0 | Intentionally deferred. SwiftData store is local-only so the app works without iCloud sign-in or CloudKit provisioning. Not promised in UI, paywall, metadata, or policies. If added later: create iCloud container `iCloud.com.zzoutuo.Papercrisp`, add CloudKit capability, remove unique constraints, and switch ModelConfiguration. |
| WidgetKit widget, Share Extension, Live Activity, App Intents | Not included in v1.0 | Deferred; not mentioned in metadata or paywall. |
| Apple Foundation Models metadata, iOS 26 RecognizeDocumentsRequest, bundled Core ML handwriting model | Not included in v1.0 | Rule-based on-device metadata, Vision `VNRecognizeTextRequest`, and Vision OCR + color/core heuristics for Print Again are implemented instead. |
| HealthKit, Watch, Push, Location, App Groups, Sign in with Apple, ATT | Not needed | No dead permission prompts or unused entitlements. |

## Auto-Configured Capabilities (Verified)

| Capability | Status | Implementation / Verification |
|------------|--------|-------------------------------|
| Camera scanning + usage string | Done | Info.plist `NSCameraUsageDescription`; AVCapture live preview + Vision document segmentation + auto/manual shutter. Localized in 8 languages via `InfoPlist.xcstrings` (verified `de.lproj/InfoPlist.strings`). |
| Photo library import + usage string | Done | `NSPhotoLibraryUsageDescription`; PhotosPicker multi-select up to 20; PDF/image file importer; also full fallback on Simulator/no-camera devices. |
| Outbound network | Done | HTTPS only via URLSession; ATS default disallows arbitrary loads (`NSAllowsArbitraryLoads = false`). |
| Feedback backend | Done | Primary `https://msg.calcs.top/api/feedback` (custom domain, not workers.dev), fallback Worker endpoint. Live UI test submitted real feedback and showed success. |
| GLM shared proxy | Done | App registered via glm-api-config as `papercrisp` → `com.zzoutuo.Papercrisp`. Debug build embeds test devKey from gitignored `Papercrisp/GLMProxySecret.txt` via a Debug-only build phase; Release excludes it (verified Release bundle has no secret) and uses StoreKit JWS. Proxy E2E verified: 200 with OK, 400, 401, 405. In-app Deep AI verified via UI test with GLM-5.3-Flash and citation/engine badge. |
| IAP code (StoreKit 2) | Done | `PurchaseManager` loads all six IDs, uses `Transaction.currentEntitlement(for:)`, handles verified purchases, Restore, Manage Subscription sheet, transaction updates, credit grants. Paywall UI verified; live purchase requires ASC products (manual item 1). |
| Files app document sharing | Done | `UIFileSharingEnabled = true`, `LSSupportsOpeningDocumentsInPlace = true`. |
| Spotlight indexing | Done | CoreSpotlight index/remove on create/rename/delete. |
| Printing and sharing | Done | UIPrintInteractionController (iPhone + iPad popover), UIActivityViewController share sheet for PDF/PNG/XLSX/CSV/text. |
| Privacy manifest | Done | `Papercrisp/PrivacyInfo.xcprivacy`: no tracking, collected types for feedback only, UserDefaults CA92.1, FileTimestamp C617.1. `plutil -lint` OK. |
| Export compliance | Done | `ITSAppUsesNonExemptEncryption = false` in Info.plist and project.yml. |
| Localization | Done | 481 keys × 8 locales (en, zh-Hans, fr, de, es, pt-BR, ja, ko), 0 empty values, 0 format-specifier mismatches; `InfoPlist.xcstrings` for permissions; 8 `.lproj` folders in built app; runtime screenshots verified in German and Simplified Chinese; iPad verified in Chinese. |
| Store data persistence | Done | SwiftData local store + atomic file vault; raw captures never overwritten; 30-day soft delete; unit test covers create, OCR, metadata, rename guard, export, soft delete/restore, permanent delete, and file cleanup. |

## Verification Summary

- Simulator build (iPhone 17e, Debug): SUCCEEDED.
- Simulator build (iPad Air 11-inch M4, Debug): SUCCEEDED; launched and screenshot reviewed.
- Release simulator build: SUCCEEDED; `GLMProxySecret.txt` absent from Release bundle; 8 `.lproj` folders and PrivacyInfo present.
- Generic iOS device compile (CODE_SIGNING_ALLOWED=NO): SUCCEEDED.
- Unit tests: 17/17 passed (engine, OCR, eraser synthetic + real worksheet fixture, receipt parser, metadata, PDF text layer, ID copy PDF, CSV/XLSX, local Ask, DocumentStore pipeline, slider layout).
- UI tests: 5/5 passed on a freshly erased simulator with seeded worksheet + receipt photos:
  1. Import worksheet → detail → Erase handwriting → Save as blank copy → relaunch → Library persistence.
  2. Import duplicate receipt → dismiss duplicate alert → local Ask returns $57.54 with citation → Deep AI returns CVS + $57.54 with GLM-5.3-Flash badge.
  3. Library receipt → Receipts review → merchant field → Export CSV → share sheet.
  4. Settings → Contact Support → subject tile, name, email, message → Send feedback → real success from backend.
  5. Settings → Upgrade to Pro → paywall shows Restore Purchases, Privacy Policy, Terms of Use, Not now.
- Policy pages live and HTTP 200 (landing, support, privacy, terms).
- Static scan: no print/NSLog, TODO/FIXME, hardcoded version, try!/fatalError, or demo-data strings in app source.
