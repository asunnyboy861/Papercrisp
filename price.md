# Pricing Configuration

## Monetization Model: Subscription (IAP) with Lifetime and Consumable Credit Packs

Free download with a permanently useful free tier. Pro Monthly ($3.99/month) and Pro Yearly ($19.99/year, best value) unlock unlimited on-device Pro tools, 60 AI credits per month, and unlimited BYO API key use. Pro Lifetime ($49.99 one-time) unlocks all on-device Pro tools and BYO forever but does not include monthly cloud AI credits. Cloud AI can also be funded with consumable credit packs (100 / 400 / 1,000 credits, never expire). No auto-renewing free trial and no dark patterns.

## Subscription Group
- **Group Name**: Papercrisp Pro
- **Reference Name**: Papercrisp Pro
- **Products in group**: `com.zzoutuo.Papercrisp.pro.monthly`, `com.zzoutuo.Papercrisp.pro.yearly`

## Subscription Tiers (Auto-Renewable)

### 1. Monthly Subscription
- **Reference Name**: Papercrisp Pro Monthly
- **Product ID**: `com.zzoutuo.Papercrisp.pro.monthly`
- **Type**: Auto-renewable subscription
- **Price**: $3.99 USD per month
- **Display Name**: `Papercrisp Pro Monthly` (21 chars, ≤35 ✅)
- **Description**: `Unlimited Print Again, receipts, AI tools, 60 credits` (53 chars, ≤55 ✅)
- **Localization**: English (US)
- **Subscription Group**: Papercrisp Pro
- **Restore Purchases**: ✅ Required

### 2. Yearly Subscription
- **Reference Name**: Papercrisp Pro Yearly
- **Product ID**: `com.zzoutuo.Papercrisp.pro.yearly`
- **Type**: Auto-renewable subscription
- **Price**: $19.99 USD per year (save 58% vs monthly; $1.67/month)
- **Display Name**: `Papercrisp Pro Yearly` (20 chars, ≤35 ✅)
- **Description**: `Best value: unlimited Pro tools and 60 credits/month` (52 chars, ≤55 ✅)
- **Localization**: English (US)
- **Subscription Group**: Papercrisp Pro (same group as monthly)
- **Restore Purchases**: ✅ Required

## One-Time Purchases (Non-Consumable)

### 1. Pro Lifetime
- **Reference Name**: Papercrisp Pro Lifetime
- **Product ID**: `com.zzoutuo.Papercrisp.pro.lifetime`
- **Type**: Non-consumable (one-time purchase, permanently unlocked)
- **Price**: $49.99 USD (one-time)
- **Display Name**: `Papercrisp Pro Lifetime` (22 chars, ≤35 ✅)
- **Description**: `All Pro tools forever plus BYO AI. No monthly credits.` (54 chars, ≤55 ✅)
- **Localization**: English (US)
- **Restore Purchases**: ✅ Required
- **Differentiation Note**: Lifetime unlocks all on-device Pro features and BYO API key use forever, but does not include monthly cloud AI credits. Cloud AI credits can be bought separately in packs or obtained through a Pro Monthly/Yearly subscription.

## Consumable Credit Packs

### 1. 100 AI Credits
- **Reference Name**: Papercrisp AI Credits 100
- **Product ID**: `com.zzoutuo.Papercrisp.credits.100`
- **Type**: Consumable
- **Price**: $4.99 USD
- **Display Name**: `100 AI Credits` (14 chars, ≤35 ✅)
- **Description**: `Add 100 AI credits. Never expire.` (32 chars, ≤55 ✅)
- **Localization**: English (US)
- **Restore Purchases**: ❌ Consumables are not restorable

### 2. 400 AI Credits
- **Reference Name**: Papercrisp AI Credits 400
- **Product ID**: `com.zzoutuo.Papercrisp.credits.400`
- **Type**: Consumable
- **Price**: $14.99 USD
- **Display Name**: `400 AI Credits` (14 chars, ≤35 ✅)
- **Description**: `Add 400 AI credits. Never expire.` (32 chars, ≤55 ✅)
- **Localization**: English (US)
- **Restore Purchases**: ❌ Consumables are not restorable

### 3. 1,000 AI Credits
- **Reference Name**: Papercrisp AI Credits 1000
- **Product ID**: `com.zzoutuo.Papercrisp.credits.1000`
- **Type**: Consumable
- **Price**: $29.99 USD
- **Display Name**: `1,000 AI Credits` (16 chars, ≤35 ✅)
- **Description**: `Add 1,000 AI credits. Never expire.` (34 chars, ≤55 ✅)
- **Localization**: English (US)
- **Restore Purchases**: ❌ Consumables are not restorable

## Free Tier (Default)

- **Price**: Free
- **Features**:
  - Unlimited camera scan, photo/PDF import, Crisp Engine enhancement, OCR, search, and searchable PDF export
  - No watermark, no ads, no account
  - On-device automatic title, folder, tags, and summary
  - Print Again handwriting erase: 3 pages per month
  - Receipt extraction: 1 receipt per day (CSV export)
  - Local document Q&A with citations
  - 20 one-time cloud AI trial credits (no card required, never expire)
  - ID copy, document merge, page organization, recently deleted
- **Conversion hooks**:
  - Erase every worksheet all month with unlimited Print Again
  - Turn a stack of receipts into a spreadsheet in one pass
  - Ask longer questions, check contracts, and translate with monthly AI credits
  - Bring your own API key for unlimited AI with Pro or Lifetime
  - One transparent price; no weekly billing, no surprise renewal

## Pro Features Unlocked (All Paid Tiers)

| Feature | Free | Pro (Monthly / Yearly / Lifetime) |
|---------|:----:|:----------------------------------:|
| Scan, Crisp Engine, OCR, search, searchable PDF | Unlimited | Unlimited |
| Print Again handwriting erase | 3 pages/month | Unlimited |
| Receipt extraction | 1 receipt/day (CSV) | Unlimited receipts, batch up to 25, CSV + XLSX |
| Cloud AI tasks (Ask, Contract check, Translate, Receipt AI verify) | 20 one-time trial credits, then packs | 60 credits/month (Monthly/Yearly); Lifetime: no monthly credits, packs sold separately |
| BYO API key (GLM, OpenAI, Anthropic, Gemini, DeepSeek, Custom) | ❌ Not included | Unlimited with your own key (also Lifetime) |
| On-device auto title, folders, tags, summary | Unlimited | Unlimited |
| ID copy and document merge | Unlimited | Unlimited |

## Free Trial

- **Duration**: None — no auto-renewing free trial. New users receive 20 one-time cloud AI trial credits without a purchase or card.

## Policy Pages Required
- Support Page: ✅ (includes subscription management + cancellation instructions)
- Privacy Policy: ✅
- Terms of Use (EULA): ✅ (REQUIRED — subscription apps must have Terms)
- **Total policy pages**: 3

## Apple IAP Compliance Checklist
- [x] Auto-renewal terms will be included in Terms of Use
- [x] Cancellation instructions will be included in Support Page
- [x] Pricing clearly stated in PaywallView
- [x] Free trial terms included (no auto-renewing trial; 20 one-time credits disclosed)
- [x] Restore purchases functionality implemented
- [x] No external payment links (Guideline 3.1.1)
- [x] No price references to outside-App-Store options
- [x] All IAP descriptions ≤ 55 characters
- [x] All IAP display names ≤ 35 characters
