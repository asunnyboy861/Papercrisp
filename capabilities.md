# Capabilities Configuration

## Analysis
Based on operation guide analysis:
- Camera capture (`相机` / `拍照` / camera) → NSCameraUsageDescription + AVCapture + VisionKit document scanner fallback
- Photo import (`照片` / photo) → NSPhotoLibraryUsageDescription + PhotosPicker
- In-App Purchase (`订阅` / `会员` / subscription / credits) → StoreKit 2 products
- Outbound network (feedback backend, GLM proxy, BYO providers) → HTTPS via URLSession, ATS default
- Files app integration (`Files 集成`) → UIFileSharingEnabled + LSSupportsOpeningDocumentsInPlace
- Spotlight search (`Spotlight`) → CoreSpotlight indexing
- Printing (`打印`) → UIPrintInteractionController
- iCloud sync (`iCloud` / `CloudKit`) → detected but intentionally deferred; local SwiftData store is the working default (graceful degradation)
- Widgets / Share Extension / Live Activity / App Intents → detected in guide but deferred for v1.0; not promised in UI or paywall
- HealthKit / Watch / Push / Location → not needed and not requested (no dead permission prompts)

## Auto-Configured Capabilities
| Capability | Status | Method |
|------------|--------|--------|
| Camera usage description | ✅ Configured | Info.plist + project.yml |
| Photo library usage description | ✅ Configured | Info.plist + project.yml |
| Outbound network (HTTPS) | ✅ Configured | URLSession + ATS default; feedback uses custom domain https://msg.calcs.top |
| In-App Purchase | ✅ Configured | StoreKit 2 code + local StoreKit testing fallback; ASC products remain portal work |
| Files app document sharing | ✅ Configured | UIFileSharingEnabled, LSSupportsOpeningDocumentsInPlace |
| Spotlight indexing | ✅ Configured | CoreSpotlight |
| Privacy manifest | ✅ Configured | Papercrisp/PrivacyInfo.xcprivacy (UserDefaults CA92.1, FileTimestamp C617.1, no tracking) |
| Export compliance | ✅ Configured | ITSAppUsesNonExemptEncryption = false |
| GLM shared proxy app registration | ⏳ Pending/auto | Registered during PHASE 4+5 via glm-api-config (`papercrisp` → `com.zzoutuo.Papercrisp`) |

## Manual Configuration Required
| Capability | Status | Steps |
|------------|--------|-------|
| App Store Connect IAP products | ⏳ Pending | Create subscription group `Papercrisp Pro` with monthly/yearly products, Lifetime non-consumable, and 100/400/1,000 consumable credit packs using the Product IDs in `price.md`; complete paid apps agreements and tax/banking. |
| Apple Developer portal iCloud/CloudKit | ⏳ Deferred | Not enabled in v1.0. If enabling later: create iCloud container `iCloud.com.zzoutuo.Papercrisp`, add CloudKit capability to app ID, and switch SwiftData ModelConfiguration to private CloudKit after removing unique constraints. App works fully local today. |
| Signing on a new Mac | ⏳ Automatic | Sign into Xcode with the team Apple ID; Xcode auto-creates profiles. Project has DEVELOPMENT_TEAM set at project level. |

## No Configuration Needed
- HealthKit, Apple Watch, Push Notifications, Location, Sign in with Apple, App Groups (no extensions in v1.0)
- No account system, no ATT prompt

## Verification
- Build succeeded after configuration: ✅ (simulator smoke build passed; full verification in PHASE 6)
- All entitlements correct: ✅ (no special entitlements required for v1.0; StoreKit uses standard app entitlement)
- Signing verification (generic/platform=iOS): pending PHASE 6
- DEVELOPMENT_TEAM: JP4TN5PTS3 baked at project level
- PrivacyInfo.xcprivacy: App target covered
