# Papercrisp - iOS Development Guide

## Executive Summary

Papercrisp is a camera-first, privacy-first document scanner for the US App Store. Positioning: **The scanner that thinks. Snap it. Crisp it. Done.** The app turns any page into a clean, searchable, well-named PDF in one continuous capture flow, erases handwriting so printed worksheets can be printed blank again (Print Again), turns receipts into a spreadsheet, and answers questions over scanned documents with page citations.

Target audience: US teachers and homeschool parents, small business owners and 1099 filers, real estate/insurance/legal/medical admin staff, students, and privacy-conscious Apple users.

Core differentiators:
- Zero-account, camera-first capture with automatic multi-page flow and no watermark, no ads.
- Crisp Engine: document edge detection, perspective correction, automatic enhancement presets, quality scoring, perceptual duplicate detection.
- Print Again: on-device handwriting removal using Vision OCR printed-word masks, ink/color segmentation, and background inpainting; adjustable strength; before/after comparison.
- AI that finishes the job: automatic title, folder, tags and summary (rule-based on-device by default; cloud or BYO optional), document Q&A with citations, receipt field extraction, contract check, translation.
- Transparent pricing: unlimited free scanning, OCR, and PDF export; Pro unlocks unlimited Print Again, receipts, AI tools, and credits; Lifetime available; cloud AI only consumes credits or the user's own API key.

Target market: United States (App Store US, English primary), with eight UI languages: English, Simplified Chinese, French, German, Spanish, Brazilian Portuguese, Japanese, Korean.

## Competitive Analysis

| App | Strengths | Weaknesses | Our Advantage |
|-----|-----------|------------|---------------|
| CamScanner | Market leader, broad tool set | Expensive weekly/monthly/yearly plans, watermark on free exports, account required, cloud-first | No watermark, no account, unlimited free scan/OCR/PDF, transparent pricing |
| Scanner Pro (Readdle) | Fast capture, strong on-device OCR | Watermark on free exports, OCR locked behind Plus, no AI organization or handwriting erase | Free OCR/PDF, automatic naming/filing, Print Again |
| Adobe Scan | Brand trust, clean PDF output | Adobe account required, Acrobat subscription for advanced tools, heavy app | Account-free, local-first, straightforward pricing |
| iScanner | Many PDF tools | Ads on free tier, daily share limits | No ads, no share limits, privacy-first |
| Genius Scan | Free unlimited scanning, no account | OCR requires paid Ultra, rule-based rename only | Free OCR, smart naming/folders, handwriting erase |
| Apple Notes / Files scanner | Free, good edge detection, built in | No auto-title, no receipt spreadsheet, no handwriting erase | Adds organization, extraction and reuse on top of capture |

## Apple Design Guidelines Compliance

- HIG – Camera-first utility: capture is the first tab and the default screen; no onboarding carousel or account wall.
- HIG – Privacy: camera and photo usage strings explain purpose; no tracking; no ATT prompt; privacy dashboard lists all outbound AI requests.
- HIG – Fluid navigation: three-tab structure (Scan, Library, Ask); every core action is at most two taps from a document.
- HIG – Dynamic Type and VoiceOver: semantic fonts, accessibility labels, 44pt minimum hit targets; Reduce Motion respected by the before/after sweep.
- HIG – Dark Mode: adaptive semantic colors with a warm paper/cobalt design system.
- App Review 3.1.2(c): Paywall shows subscription title, length, price, auto-renewal disclosure, Privacy Policy and Terms links, Restore Purchases, and a visible "Not now" dismissal.
- App Review 2.1(a): every screen works immediately after install; camera-denied and simulator paths fall back to photo/PDF import; AI features degrade to local search/rule-based results.
- App Review 5.1.1: no account; document content leaves the device only when the user explicitly runs a cloud AI action or configures a BYO key.
- Guideline 4.0: no fabricated Apple APIs; all frameworks are iOS 17+ public APIs.

## Technical Architecture

- **Language**: Swift 5.9 (Swift 5 language mode), SwiftUI.
- **Minimum iOS**: 17.0; modern APIs gated with `#available(iOS 26.0, *)`.
- **Persistence**: SwiftData local store (`Papercrisp.store`) plus a file vault under `Documents/Scans/<documentUUID>/`. Raw captures are write-once; derived files are rebuildable; soft delete keeps documents for 30 days.
- **Image pipeline**: Vision `VNDetectDocumentSegmentationRequest` / `VNDocumentCameraViewController`, Core Image (`CIPerspectiveCorrection`, enhancement chains), Accelerate/ImageIO; no third-party UI or image libraries.
- **OCR**: Vision `VNRecognizeTextRequest` with accurate recognition, language correction and automatic language detection; JSON layout stored per page.
- **Handwriting erase**: Vision OCR printed-word mask + pixel ink/saturation mask + dilation + row interpolation background repair; strength control. This is the documented fallback when the optional Core ML stroke model is not bundled.
- **AI**: on-device rule-based metadata/answers, shared GLM proxy (`glm-5.3-flash`, `thinking.level` always set, `max_tokens` ≥ 4096/8192, `response_format: json_object`) and multi-provider BYO (`GLM`, `OpenAI`, `Anthropic`, `Gemini`, `DeepSeek`, `Custom`) with keys in Keychain.
- **Monetization**: StoreKit 2, product prefix `com.zzoutuo.Papercrisp` (`pro.monthly`, `pro.yearly`, `pro.lifetime`, `credits.100`, `credits.400`, `credits.1000`).
- **Networking**: URLSession only; feedback to `https://msg.calcs.top/api/feedback` with fallback to the backup workers.dev endpoint.
- **Export**: PDFKit/CoreGraphics searchable PDF (invisible OCR text layer), PNG/JPEG, TXT/Markdown, CSV, minimal OOXML DOCX/XLSX via a built-in uncompressed ZIP writer.
- **System integration**: CoreSpotlight indexing, Files app document sharing (`UIFileSharingEnabled`, `LSSupportsOpeningDocumentsInPlace`), ShareLink/UIActivityViewController, printing.
- **Localization**: String Catalog (`Localizable.xcstrings`) + `InfoPlist.xcstrings` for en, zh-Hans, fr, de, es, pt-BR, ja, ko.

## ⚠️ Feature Inventory

### Primary Features

| # | Feature | User Operation Flow | Data Input | Processing | Data Output | Persistence | Acceptance Criteria |
|---|---------|--------------------|------------|------------|-------------|-------------|---------------------|
| 1 | Camera-first scan | Open Scan tab → viewfinder auto-detects document edges → auto or manual capture → pages append to current draft | Camera frames / photo | AVCapture + Vision document segmentation + stability scoring + photo capture; save raw page | Viewfinder overlay, stability ring, page counter | FileVault `p0_raw_*`; SwiftData Document/Page | Capture works; continuous multi-page appends; camera denied shows import fallback |
| 2 | Photo & PDF import | Scan tab empty/fallback state → Import Photos or Import PDF → choose items → pipeline runs | PHPicker images / PDF file URLs | Decode images; PDFKit renders pages to images; dedupe & pipeline | New document appears in Library and opens detail | FileVault + SwiftData | Imported pages processed with OCR; PDF multi-page yields multiple pages |
| 3 | Crisp Engine | Runs automatically after capture/import; preset visible and changeable in detail | Raw page image | Edge detection + perspective correction, preset decision, enhance/grayscale/B&W/screen/book/ID filters, quality score, dHash + SHA-256 | Cleaned page JPEG, quality score, dedupe warning | `p1_rect`, `p3_clean`, Page fingerprint fields | Output visibly cropped/clean; duplicate page is flagged, not auto-deleted |
| 4 | OCR & text layer | Runs after cleaning; "Copy text" action; search uses OCR text | Cleaned page image | Vision text recognition with boxes/confidence/language; persisted layout JSON | OCR text, copy to clipboard, searchable PDF text layer | `p4_text_*.json`, `Page.ocrText` | Recognized text appears; Copy text copies full text |
| 5 | Auto title / folder / tags / summary | Automatic after OCR; user can rename/move and AI never overwrites manual title | OCR text, page count, source | Rule-based merchant/date/amount/contract/school/receipt heuristics; optional AI metadata on demand | Editable title, folder chip, tags, one-line summary | Document fields; `userRenamed` guard | New scan gets meaningful title + folder; manual rename persists |
| 6 | Library, folders, search, favorites | Library tab → search field, folder chips, favorite star, swipe share/delete | Query, folder selection | SwiftData fetch + in-memory filter across title, folder, tags, OCR text | Document cards with thumbnail, title, folder, date, page count | SwiftData; file thumbnails | Search finds OCR text; folder filters work; favorites persist |
| 7 | Document detail & compare | Tap a document → large cleaned preview with before/after slider → page thumbnails → edit/menu actions | Document ID | Load page files; ImageLoader; compare slider gesture; auto-sweep once | Preview, metadata, action bar, page strip | Read-only views + mutations via store | Before/after slider works; multi-page thumbnails switch pages |
| 8 | PDF export & share | Detail → PDF or Share → share sheet / Files / Print | Pages + OCR docs | Searchable PDF generator (image + invisible text layer, A4/Letter, quality presets) | PDF file, share sheet, export record | `exports/*.pdf`, ExportRecord | Generated PDF opens, has all pages in order, selectable text |
| 9 | Print Again (erase handwriting) | Detail → Erase handwriting → processing → before/after → adjust More clean → Save / Print / Share | Cleaned page image + OCR layout | Printed-word mask from OCR, ink/color mask, dilation, row-interpolation background repair; strength 0.25–1.0 | Erased PNG, before/after preview, metrics, new blank page/doc | `p3e_erased_*.png`; optional derived document | Handwritten blue/red/pencil marks disappear; printed text remains readable; save creates reusable blank page |
| 10 | Receipts to table | Receipts mode capture/import or detail → Receipts → parse → edit fields → export CSV/XLSX | Receipt page images + OCR text | Regex/heuristic merchant, date, total, tax, category extraction; editable rows | Table review, CSV/XLSX share | ExtractedField records; export files | Single receipt parsed; multiple rows export to valid CSV/XLSX |
| 11 | Ask (document Q&A) | Ask tab → choose scope or all docs → suggestion or typed question → answer with citations | Question + selected document OCR text + optional page image | Local extractive retrieval (keyword scoring, best sentences, citations); cloud GLM/BYO structured JSON when available | Answer card with engine badge, citations, disclaimer when needed; persisted messages | ChatMessage; AIProvenance for cloud | Local question returns cited answer; cloud path returns answer and logs provenance; citations open the page |
| 12 | Cloud AI tasks (GLM/BYO) | Ask, Contract check, Translate, Receipt AI verify | Prompt + page image/text | AICloudService: BYO (if configured + entitled) → GLM proxy → friendly error; credit check and deduction; JSON schema validation; task cost | Structured result, engine badge, credit balance | AIProvenance; CreditLedger | Trial credits allow cloud call; exhausted credits prompt Paywall/BYO; bad responses do not corrupt data |
| 13 | Subscriptions, credits, Paywall | Settings → Subscription / Credits, or contextual Pro action → Paywall → purchase/restore → reactive unlock | StoreKit product selection | StoreKit 2 product load, purchase, verification, entitlement sync, restore, manage; credit grants/pack credits; local trial 20 credits | Pro state, credit count, paywall cards, success/error state | StoreKit entitlements; UserDefaults ledger cache | Purchase immediately unlocks; restore works; legal links and "Not now" present |
| 14 | Settings & privacy | Settings tab/sheet → subscription, credits, BYO, privacy dashboard, folders, recently deleted, legal, about, contact support | User toggles, links | ViewModel bindings; CreditLedger; PrivacyLog; cleanup | Rows, sheets, links, version from Bundle | UserDefaults, SwiftData | Every row navigates or performs action; version dynamic; links live |
| 15 | Contact Support feedback | Settings → Contact Support → pick subject tile → fill name/email/message → Submit | 7 preset subjects, optional custom for Other, name, email, message | Validate all required fields; POST JSON to `/api/feedback` with hidden `app_name`; primary domain then fallback | Inline validation, loading, success or error banner | Network only | Feedback POST reaches backend; success/error feedback visible; `app_name` = Papercrisp |
| 16 | BYO API keys | Settings → AI Providers → choose provider → base URL/model/key → Test connection → Save | Provider, base URL, model, API key | Keychain storage; minimal test request; delete; Always use my key toggle | Status message, masked key, provider config | Keychain; UserDefaults non-secret config | Key never in UserDefaults; test reports success/401/network error; config persists |
| 17 | ID copy & document merge | Detail → ID Copy (two pages → one A4 with watermark); Library long-press → Merge with | Two ID pages or selected docs | A4 compositing with purpose watermark; page/file copy merge; source soft delete | Generated ID-copy or merged PDF/document | Export file or new Document | ID copy produces one A4 PDF; merge combines pages in order |
| 18 | Page organization | Detail → Edit pages → reorder/delete/rotate → Done | Page order/rotation/deletion | Re-index pages, rebuild PDF preview, persistence | Updated page strip and clean preview | Page fields + vault files | Reordering persists after relaunch; deletion removes page |
| 19 | Multilingual UI | System language selects UI; fallback English | System locale | String Catalog with 8 locales; InfoPlist.xcstrings for permissions; localized date/numbers | Localized UI across all screens | `.lproj` resources | Each locale has non-empty values; no raw keys; permissions localized |
| 20 | Accessibility & dark mode | VoiceOver, Dynamic Type, Reduce Motion, light/dark | System settings | Semantic colors/fonts, labels/hints, reduce-motion handling | Accessible UI | — | Interactive controls labeled; AX text does not clip; dark mode readable |

### Sub-Features & Detail Interactions

| # | Parent Feature | Sub-Feature | Detail Description | Interaction Pattern |
|---|---------------|-------------|-------------------|---------------------|
| 1.1 | Scan | Auto shutter | Stability ring fills ~0.4s when edges are stable and area is 25–95%; captures automatically | Toggle Auto shutter; haptic + flash feedback |
| 1.2 | Scan | Manual shutter & torch | Large shutter button and torch toggle for tough lighting | Tap shutter; tap torch |
| 1.3 | Scan | Continuous multi-page | Captures append to current draft; Done opens detail; New starts another document | Bottom bar page count + Done/New |
| 1.4 | Scan | Mode selector | Docs, Receipts, ID; Receipts mode uses receipt draft flow | Capsule segmented picker |
| 2.1 | Import | Photo multi-select | Import one or many photos as pages of one document | PhotosPicker selection |
| 2.2 | Import | PDF import | Render all PDF pages into one multi-page document | File importer |
| 3.1 | Crisp Engine | Preset override | Choose Auto, Enhance, B&W, Grayscale, Screen, Book, ID | Menu in detail; re-clean page |
| 5.1 | Auto meta | Manual rename | Edit title; sets `userRenamed` so AI cannot overwrite | Tap title/edit button |
| 5.2 | Auto meta | Folder move & tags | Move between Inbox/Receipts/Taxes/School/Medical/Legal/IDs/Contracts/Home/Other; edit tags | Menu / tag sheet |
| 6.1 | Library | Swipe actions | Share PDF and soft-delete | Swipe left |
| 6.2 | Library | Context actions | Favorite, Move, Merge with…, Delete | Long press |
| 9.1 | Print Again | Before/after slider | Draggable divider; auto reveal once | Drag horizontal divider |
| 9.2 | Print Again | More clean strength | Re-run erase with stronger threshold | Slider, release to recompute |
| 9.3 | Print Again | Save as blank copy | Creates a new document with the erased page(s) and opens it | Button |
| 11.1 | Ask | Suggested questions | Dynamic prompts from recent scans | Tap chip |
| 11.2 | Ask | Citation jump | Tap citation chip to open document at that page | Tap chip |
| 12.1 | Cloud AI | Contract check | 3 key clauses, risks, missing items, ≤5 bullets, 2 credits | Detail menu / context |
| 12.2 | Cloud AI | Translate | Translate page text into chosen language, 1 credit | Detail menu → Translate sheet |
| 13.1 | Paywall | Credit packs | Expandable 100/400/1000 packs with prices and never-expire note | Disclosure group |
| 13.2 | Paywall | Restore & manage | Restore purchases on paywall/settings; manage subscriptions sheet | Buttons |
| 14.1 | Settings | Recently deleted | Restore or permanently delete soft-deleted docs | List with swipe/buttons |
| 14.2 | Settings | Privacy dashboard | Outbound AI request log: time, task, engine/model, tokens, credits, status; clear log | List + Clear |
| 16.1 | BYO | Test connection | Sends minimal "Reply OK" request; shows actionable status | Button |
| 18.1 | Pages | Rotate/delete/reorder | Edit mode controls; clean files regenerated | Buttons/swipe |

### Cross-Feature Dependencies

| Dependency | Source Feature | Target Feature | Data Passed | Trigger Condition |
|------------|---------------|----------------|-------------|-------------------|
| Captured/imported page → Library & Detail | 1, 2 | 3, 4, 5, 6, 7 | Document + Page models, vault files | Pipeline finishes |
| OCR text → search, Ask, receipts, PDF text layer, auto meta | 4 | 6, 8, 10, 11, 5 | `OCRDocument` JSON + Page.ocrText | After OCR stage |
| Metadata suggestion → library card/detail | 5 | 6, 7 | title, folder, tags, summary | After OCR unless userRenamed |
| Print Again result → saved blank document | 9 | 6, 7, 8 | erased PNG + OCR | User taps Save as blank copy |
| Credits/paywall → AI calls | 13 | 12, 11 | isPro, credits, product IDs | Before cloud call / Pro-only action |
| BYO config → AI coordinator | 16 | 12, 11 | provider, base URL, model, Keychain key | When Always use my key is on or BYO selected |
| Share extension of PDF → Files/Print | 8 | — | PDF file URL | User shares/exports |

## ⚠️ Deferred Items (Not Promised in v1.0 UI or Paywall)

- iCloud/CloudKit cross-device sync (local SwiftData store is the default working state; CloudKit container provisioning is a manual portal step).
- WidgetKit widget, Share Extension, Live Activity, and App Intents targets.
- Bundled Core ML `StrokeSeg` model (Print Again uses the documented Vision OCR + color heuristic fallback).
- Apple Foundation Models auto-metadata (rule-based on-device metadata is always available; AI metadata can be requested through cloud/BYO).
- DOCX/XLSX full layout fidelity (minimal OOXML is supported; CSV is the primary receipt export).

## ⚠️ App Store Compliance — AI Features

### On-Device + BYO + Cloud Combination
The app works immediately after download: scanning, Crisp Engine, OCR, auto-title, PDF export, and local Ask are fully on-device and free. Cloud AI is optional and only runs when the user explicitly taps a cloud action. A 20-credit one-time trial lets new users try cloud AI without an account or purchase. Pro subscribers receive monthly credits; Lifetime unlocks on-device Pro features and BYO without monthly credits (credit packs are sold separately). BYO providers include GLM, OpenAI, Anthropic Claude, Gemini, DeepSeek and Custom OpenAI-compatible endpoints; users can set any Base URL and model.

### Guideline 2.1(a) — App Completeness
- No clickable AI button leads to a dead error: if no cloud path and no credits are available, the UI explains the options (get Pro, buy credits, or add a BYO key) before sending.
- No free-generation counting code exists.
- Local rule-based Ask and metadata always work without network.

### Guideline 3.1.2(c) — Subscription Information
The Paywall includes: subscription titles, lengths and prices; auto-renewal disclosure; functional Privacy Policy and Terms of Use links; Restore Purchases; Manage Subscription; explicit Lifetime cloud-credit boundary; visible "Not now".

### China App Store — AI Naming
User-facing AI strings use generic wording ("Cloud AI", "Your API key", "AI Providers"). Provider names are shown only in the BYO configuration picker.

## Module Structure

```
Papercrisp/
├── App/
│   ├── PapercrispApp.swift
│   ├── RootView.swift
│   └── AppState.swift
├── Models/
│   └── Models.swift
├── Core/
│   ├── Theme.swift
│   ├── Components.swift
│   ├── LocalizedText.swift
│   └── KeychainHelper.swift
├── Store/
│   ├── FileVault.swift
│   ├── DocumentStore.swift
│   ├── CreditLedger.swift
│   └── SpotlightIndexer.swift
├── Engine/
│   ├── CrispEngine.swift
│   ├── HandwritingEraser.swift
│   └── ImageCodec.swift
├── OCR/
│   ├── CrispOCR.swift
│   ├── MetadataSuggester.swift
│   └── ReceiptParser.swift
├── AI/
│   ├── GLMClient.swift
│   ├── BYOClient.swift
│   └── AICoordinator.swift
├── Export/
│   ├── PDFExporter.swift
│   └── OfficeExporter.swift
├── Pay/
│   ├── ProductCatalog.swift
│   └── PurchaseManager.swift
├── Features/
│   ├── Scan/
│   ├── Library/
│   ├── Detail/
│   ├── Erase/
│   ├── Receipts/
│   ├── Ask/
│   ├── Paywall/
│   ├── Settings/
│   └── Feedback/
├── Resources/
│   ├── Assets.xcassets
│   ├── PrivacyInfo.xcprivacy
│   ├── Localizable.xcstrings
│   └── InfoPlist.xcstrings
└── Tests/PapercrispTests/
```

## ⚠️ Data Flow Diagram

Feature: Scan → Detail → Export
```
Camera/Photo/PDF -> Raw image -> FileVault p0_raw_<id>.jpg
  -> CrispEngine (rectify + preset + fingerprint) -> p1_rect / p3_clean
  -> CrispOCR -> p4_text_<id>.json + Page.ocrText
  -> MetadataSuggester -> title/folder/tags/summary (respect userRenamed)
  -> DocumentStore saves Document + Page(s) in SwiftData -> Library cards
  -> DetailView loads vault images + OCR -> Preview/Compare
  -> PDFExporter -> exports/<uuid>.pdf -> ShareLink / Files / Print
```

Feature: Print Again
```
Clean page + OCR layout -> HandwritingEraser (OCR keep mask + ink/color mask + inpaint)
  -> erased PNG -> EraseView before/after -> strength re-run
  -> Save creates new Document + Page with erased image -> OCR -> Library
  -> Print / Share -> UIPrintInteractionController / ShareSheet
```

Feature: Ask
```
Question -> AskViewModel scope selection -> gather OCR text + docs
  -> Credit/Purchase check -> AICoordinator
     ├─ local retrieval -> extractive answer + citations
     └─ BYO/GLM -> request JSON -> validate -> answer + citations -> AIProvenance -> CreditLedger debit
  -> ChatMessage saved -> answer card -> citation opens DocumentDetailView
```

Feature: Feedback
```
ContactSupportView -> subject tile + name + email + message + hidden app_name
  -> validate -> POST https://msg.calcs.top/api/feedback (fallback backup URL)
  -> success -> banner + clear form; error -> inline message
```

## Implementation Flow

1. Create project with xcodegen (iOS 17, Swift 5.9 mode), assets, privacy manifest, icon.
2. Implement models, FileVault, DocumentStore, image codec, Crisp Engine, OCR, metadata and receipt parsers.
3. Implement scan capture/import pipeline and document detail with PDF/text export.
4. Implement Print Again, Ask, cloud AI (GLM proxy + BYO), StoreKit/credits/paywall.
5. Implement settings, privacy dashboard, feedback, ID copy, merge, page organization, Spotlight.
6. Add String Catalog for eight languages and InfoPlist localization; verify in simulator.
7. Build and test on iPhone and iPad simulators; run unit tests and UI smoke flow; fix issues.

## UI/UX Design Specifications

- Colors: ink `#0E1116`, inkSecondary `#5B6470`, paper `#FAF9F6`, surface `#FFFFFF`, cobalt `#2563EB`, cobaltPressed `#1D4ED8`, signal `#F59E0B`, success `#16A34A`, danger `#DC2626`, hairline 8% ink. All mapped through asset catalog with dark variants.
- Typography: system semantic fonts; titles `.largeTitle.bold`/`.title2.bold`, body `.body`, metadata `.subheadline`/`.caption`; monospaced digits for amounts/dates.
- Shape: cards 20pt radius, buttons 14pt, chips capsule; 20pt page margins; 4pt grid.
- Motion: 0.28s snappy transitions; before/after slider auto sweep 0.35s; reduce motion -> no sweep.
- Icons: SF Symbols (`doc.viewfinder`, `text.viewfinder`, `eraser`, `sparkles`, `tray.and.arrow.down`, `bubble.left.fill`, etc.).
- Camera-first scan screen: dark viewfinder, glass top controls, mode capsule, auto-shutter ring, thumbnail, shutter, Done.
- Library: large title, search, folder chips, rich cards.
- Detail: large clean preview with compare slider, title/folder, primary actions, AI action row, page strip.
- Settings: grouped list trust center.

## Code Generation Rules

- MVVM for feature screens; shared services in `Store`, `Engine`, `OCR`, `AI`, `Export`, `Pay`.
- No third-party UI libraries; Apple native first.
- All user-visible strings localized through `Localizable.xcstrings`; no raw English in dynamic `Text(variable)` paths.
- All file writes atomic; raw captures write-once; derived files rebuildable.
- No hardcoded secrets in source or git; GLM dev key only in gitignored `GLMProxySecret.txt`, excluded from Release.
- API keys for BYO only in Keychain.
- Version read dynamically from `Bundle.main.infoDictionary`.
- Accessibility labels on interactive controls; semantic colors; Dynamic Type.

## Build & Deployment Checklist

- `xcodegen generate` succeeds; `Papercrisp.xcodeproj` present.
- Build succeeds for iPhone and iPad simulators.
- Unit tests pass (parser, engine, eraser, export, metadata).
- UI smoke test covers import → detail → PDF → erase → feedback.
- Feedback endpoint receives a test submission at `https://msg.calcs.top/api/feedback`.
- GLM proxy E2E returns 200; error paths 400/401/405 verified.
- Policy pages deployed and live; Paywall legal links reachable.
- PrivacyInfo.xcprivacy present; App Privacy can be declared Data Not Collected (optional cloud content only sent on user action).
