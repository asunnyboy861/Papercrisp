# App Review Information

## App
- Name: Papercrisp
- Bundle ID: com.zzoutuo.Papercrisp
- Minimum iOS: 17.0
- Languages: English (US), Simplified Chinese, French, German, Spanish, Brazilian Portuguese, Japanese, Korean
- Account required: No
- Ads / tracking / third-party SDKs: None

## Demo Account for Apple Review
No account or login is required. Every core feature works immediately after install:
1. Open the Scan tab and import a photo or PDF (camera path is available on a physical iPhone).
2. Open the document, tap PDF to export, tap Erase handwriting to use Print Again, tap Receipts to extract and export a table, and tap Ask for cited Q&A.

### AI Features (Built-in Cloud AI + BYO Key)
- On-device by default: scanning, enhancement, OCR, rule-based metadata, local Ask, receipt extraction, and Print Again run fully on device with no key or purchase.
- Built-in cloud AI: GLM-5.3-Flash through a Cloudflare Worker proxy. Access is funded by a one-time 20-credit trial (granted automatically on first launch), Pro monthly credits, or consumable credit packs. Cloud AI is only sent when the reviewer explicitly taps a cloud action (for example, Deep AI in Ask, Contract check, or Translate).
- Bring your own API key (Pro / Lifetime): Settings → AI Providers lets users configure GLM, OpenAI, Anthropic Claude, Google Gemini, DeepSeek, or a custom OpenAI-compatible Base URL and model. Keys are stored in Keychain on the device only. A “Test connection” button sends a minimal request and reports the result.
- No free-generation counting exists. Answers from local Ask are extractive and cite the source document and page. Cloud answers use JSON validation and show an engine badge.
- AI outputs are not professional advice. Contract check appends “Not legal advice.” and medical/legal/tax questions append “Not professional advice.”

### Subscription and Credit Testing
- Subscription group: Papercrisp Pro
  - `com.zzoutuo.Papercrisp.pro.monthly` — $3.99 / month
  - `com.zzoutuo.Papercrisp.pro.yearly` — $19.99 / year (best value)
- Non-consumable: `com.zzoutuo.Papercrisp.pro.lifetime` — $49.99 one-time (on-device Pro + BYO; cloud credits sold separately)
- Consumables: `com.zzoutuo.Papercrisp.credits.100` ($4.99), `com.zzoutuo.Papercrisp.credits.400` ($14.99), `com.zzoutuo.Papercrisp.credits.1000` ($29.99) — never expire
- No auto-renewing free trial. New users receive 20 one-time cloud AI credits without a card.
- Paywall includes subscription title, length, price, auto-renewal disclosure, Privacy Policy and Terms links, Restore Purchases, Manage Subscription, and a visible “Not now” button.
- Lifetime clearly states that monthly cloud AI credits are not included.

### Contact Support
- Settings → Contact Support.
- All fields are required: 7 subject tiles (General selected by default; “Other” reveals a custom subject field), Name, Email, Message. Hidden `app_name` = `Papercrisp`.
- Submissions POST to `https://msg.calcs.top/api/feedback` with a fallback to the backup Worker endpoint.

## Required Links (In-App)
- Support: https://asunnyboy861.github.io/Papercrisp/support.html
- Privacy Policy: https://asunnyboy861.github.io/Papercrisp/privacy.html
- Terms of Use: https://asunnyboy861.github.io/Papercrisp/terms.html

Accessible from:
1. Settings → Legal
2. Paywall legal links below the Continue button

## Review Notes
- App Privacy: The app has no account, analytics, ads, or tracking. Contact Info (Name, Email) and User Content (Other User Content — the feedback message) are collected only when the user voluntarily submits Settings → Contact Support, and are used solely for Customer Support (not tracking, not linked to an advertising identity). No other data is collected. Documents stay in the app's local container and iCloud is not enabled in this version. The only outbound requests are: (a) user-initiated cloud AI requests (document text or a single page image when the user taps a cloud action; processed transiently), (b) user-initiated BYO API requests to the Base URL the user entered, and (c) user-submitted feedback.
- Camera and Photos usage strings explain their purpose before the system prompt. No camera permission is requested on devices without a camera (for example, Simulator); photo/PDF import remains available.
- Print Again creates a new blank document and never modifies the original.
- Receipt exporters generate CSV and minimal XLSX without external libraries.
- Encryption: `ITSAppUsesNonExemptEncryption` is set to `false`; the app uses only Apple-provided HTTPS and CryptoKit hashing.
- No specific AI provider is bundled or promoted: provider names appear only in the BYO configuration picker. User-facing AI strings use generic wording such as “Cloud AI” and “Your API key”.
