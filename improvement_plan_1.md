# Papercrisp Improvement Plan 1

Date: 2026-12-25
Trigger: Fresh build verification, unit tests, and UI flow walk-through before release. Each item below was reproduced, fixed in code, and re-verified.

## 1. Print Again erased printed text and barely removed handwriting
- Symptom: First test run reported "Handwriting removed 5%" while printed body text stayed; after an initial fix the erased page lost most printed lines and the worksheet was unusable.
- Root causes:
  1. The eraser ran on the black-and-white clean page, so blue/red ink color was already lost.
  2. OCR word boxes were approximated by proportional character splitting instead of real Vision word bounds.
  3. Word ranges were searched in a trimmed copy of the line instead of the original recognized string, so Vision returned no boxes and fallback boxes stayed misaligned.
  4. Fill dilation expanded into printed glyph pixels, wiping thin regular text.
- Fixes:
  1. Erase runs on the color rectified image (`p1_rect`); OCR boxes share the same geometry.
  2. `CrispOCR` now uses `VNRecognizedText.boundingBox(for:)` with properly anchored ranges and a safe proportional fallback.
  3. Printed cores (neutral, dark pixels inside OCR word boxes) and their 3px halos are protected; candidate dilation skips protected pixels.
  4. Vivid blue/red ink and lighter pencil strokes inside printed boxes are still candidates; dense color blocks (graphics/photos) are protected by a 24px density grid.
- Verification: `testWorksheetEraserRemovesRealHandwritingColors` now requires >=80% of printed dark pixels kept and 100% of sampled colored handwriting pixels erased. The debug PNG visually shows a clean blank worksheet with intact printed title, questions, rules, and footer. UI test 01 covers save-as-blank flow end to end.

## 2. Auto preset produced a black page
- Symptom: `CIToneCurve` chain output a solid black image on simulator/device probe, so OCR on auto-preset pages was empty and every scan turned black.
- Fix: Removed the `CIToneCurve` stage from Enhance and Black & White; replaced with `CIHighlightShadowAdjust` where useful. Auto now resolves to a readable page.
- Verification: `testEngineOutputIsReadable` and `testDocumentStorePipelineRenameAndDelete` OCR the cleaned page and extract receipt fields.

## 3. False-positive document segmentation cropped a text band
- Symptom: On a plain image, Vision segmentation occasionally returned a wide, short text region, cropping the page to 908x318 and losing all text.
- Fix: Require detected quad area > 34% of the image and output aspect ratio between 0.22 and 2.4; otherwise keep the full frame.
- Verification: Repeat unit test runs are stable; worksheet and receipt fixtures still rectify correctly (page fills the frame).

## 4. Imported document detail cover was blocked by the duplicate alert
- Symptom: Re-importing the same receipt set `duplicateNotice`; the Scanner's "Already scanned?" alert and the full-screen detail cover tried to present simultaneously, so the cover never appeared.
- Fix: The duplicate alert binding is suppressed while a detail or receipt cover is presented and appears only after dismissal. Removed the duplicate alert from Library so only one presenter owns it.
- Verification: UI test 02 imports a duplicate receipt, opens detail, closes it, dismisses the alert, and continues to Ask.

## 5. Primary actions were below the fold
- Symptom: "Erase handwriting" and "Receipts" required scrolling in detail; receipt export buttons were below receipt cards and not reachable on a small screen without scrolling.
- Fix: Replaced the bottom tools grid with a horizontally scrollable quick-action strip placed directly below the preview (PDF, Copy text, Print, Erase handwriting, Ask, Receipts, Translate, Contract check, ID copy, Organize pages, Export text, Share PDF). Primary four tiles size to fit the 390pt width. Receipt export now lives in a pinned bottom bar.
- Verification: UI tests 01 and 03 find and use the actions without scrolling.

## 6. Local Ask failed on natural plural wording and returned no amount
- Symptom: "How much did I spend on receipts?" produced no answer because the receipt title contains "Receipt" (singular), and the money evidence was not selected.
- Fix: Simple plural stemming for significant tokens; direct Total/Date candidates are extracted per matching page and prioritized for money/date questions; only the direct answer is returned for those questions.
- Verification: `testLocalAskFindsReceiptTotalWithCitation` and UI test 02 both answer with "$57.54" and a citation chip.

## 7. Receipt tax was empty on multi-column OCR output
- Symptom: Vision recognized receipt labels and right-column amounts as separate lines, so the inline "TAX" line had no amount; the tax field exported empty. Saved empty fields also masked improved parsing.
- Fix: When inline tax is absent but subtotal/tax/total labels exist, map the last three amounts in reading order (subtotal, tax, total) and take the middle one. `parseReceipts` now treats saved empty strings as missing and falls back to parsing. CVS/Walgreens map to Health.
- Verification: Receipt parser unit tests and UI test 03 export CSV with tax 4.26 and total 57.54.

## 8. Paywall legal links were below the renewal paragraph
- Symptom: On smaller screens the Privacy Policy and Terms of Use links required scrolling.
- Fix: Legal links now sit directly under the primary button, before the auto-renewal disclosure.

## 9. GLM secret must never ship in Release
- Action: The test devKey lives only in gitignored `Papercrisp/GLMProxySecret.txt`, embedded by a Debug-only build script phase. Release excludes it and uses StoreKit JWS verification instead.

## Remaining manual launch items (not code blockers)
1. Create the six In-App Purchase products in App Store Connect (see `price.md`).
2. Complete paid apps agreements, tax, and banking.
3. Fill App Privacy in App Store Connect as described in `app_review_info.md`.
4. Optional iCloud/CloudKit capability is deferred; not promised in v1.0.
