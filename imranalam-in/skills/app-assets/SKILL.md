---
name: app-assets
description: "Produce the complete Google Play and App Store submission kit for a mobile app in one pass: every screenshot size including Android foldables (framed and plain), icon, feature graphic, header images, localized listing text, all sorted into one identical folder per language, console answers (data safety, privacy label, content rating, export compliance, review notes) and upload steps. Use when the user says \"app assets\", \"store assets\", \"store listing\", \"play store assets\", \"app store screenshots\" or similar."
---

# App assets: the full store kit, in one go

When the user asks for "app assets" (or store assets, screenshots, listing), deliver **everything below in a single turn**, without asking which parts they want. Ask only if something can't be found or inferred: the bundle/application ID, the app's languages, or a support email. Two worked generators are in `templates/`: `store_assets.swift` (one script for every screenshot) and `creative_assets_example.swift` (also draws the App Store header and search images).

**Your defaults.** If `my-defaults.md` is next to this file, or `~/.claude/app-assets-defaults.md` exists, read it first: it holds the user's own example projects, company details and preferences, and it wins over the general rules here.

**Where this runs.** The full kit needs a Mac with Xcode simulators, Android emulators and Swift. In a browser or phone chat, a cloud session or on Windows, do the parts that don't need them (listing text in every language, Play import file, console answers, upload steps, checking images the user attaches) and say plainly which images still have to be made on a Mac.

## 0. Learn the app first
- Read the project's CLAUDE.md/README, `pubspec.yaml` (version), the Android `applicationId`, the iOS bundle ID, the UI locales (ARB files), permissions, and analytics/crash SDKs (Firebase etc.). Read any existing `store/`, `fastlane/` or `site/` folder and the privacy policy.
- Note what the app actually does, so screenshots and text only claim real features.
- **Languages: every language the app supports gets the same complete set**: every screenshot size, header, search and universal images, feature graphic and one text file. Never cap the number of languages, never make a size in English only, and never ask which languages. (A one-language app gets one folder.) Include right-to-left languages.
  - Find the in-app language switch now (Settings → Language, a locale list in code) and note how to change it: screenshots in every language are taken from the app itself (section 1), not just captioned.

## 0a. What the user receives: one folder per language
This is the deliverable. Always this structure, identical for every language:

```
<App>-store-kit/
  en/
    English.txt                      all text for both stores
    app-store/
      header_3840x1646.png
      search_3840x2560.jpg
      universal_5244x2950.png
      screenshots/                   with captions
        iphone-6.3/  ipad-13-portrait/  ipad-13-landscape/
          1_dashboard.jpg  2_history.jpg  ...
        iphone-duo/                  10 files, all for one upload slot:
          01-04 inner landscape  2853x2007     05-06 inner portrait   2007x2853
          07-08 cover portrait   1398x2034     09-10 cover landscape  2034x1398
      screenshots-plain/             same sizes, no captions
    google-play/
      feature-graphic_1024x500.jpg
      icon_512x512.png
      screenshots/       phone/  tablet-7/  tablet-10/  foldable/
      screenshots-plain/ phone/  tablet-7/  tablet-10/  foldable/
                         foldable/ holds 8 files, all for one upload slot:
                           1-3 inner square   2106x2106
                           4-6 inner wide     2688x2016
                           7-8 outer          1260x2016
  hi/   (same files)
  ar/   (same files)
  play-import.csv                    Play listing text, all languages in one file
  play-release-notes.txt             Play release notes, all languages in one paste
```

- Folder names are the app's language codes (`en`, `hi`, `pt`); the text file is named after the language. The same file names in every folder.
- Copy the exact size of every asset into the script's tables. Build it with a script, last, from the finished files: adapt `templates/language_folders.py` (copy it to the project's `tool/store/`, then edit `SCREENS` and the size tables). It checks every file and its exact size first and **writes nothing if any language is missing anything**; never work around that by leaving a file out or borrowing another language's image. Capture what is missing.
- **Always add the two all-languages Play files** at the top of the kit, after `language_folders.py` (which replaces the whole folder): `python3 <this skill's folder>/templates/play_import.py <metadata dir> <kit dir> --default <default Play locale>`. It writes nothing if a field is missing or over its limit.
  - `play-import.csv` is for **Import translations with AI** on Play Console's store listing: language code, language, app name, short and full description. Google's [translation page](https://play.google.com/console/about/translationservices/) asks for a CSV or a Google Sheet (checked 2026-12-25). Text only: images are still uploaded per language.
  - `play-release-notes.txt` is pasted whole into the release's "Release notes" box; its `<en-US>…</en-US>` tags fill every language. Import the translations first, so the languages exist.
  - Tell the user to compare each language before saving, because AI does the import and could reword text, and to paste the default language by hand if it isn't filled in.
- Put it in the project's release folder (gitignored) as the **only** store folder there. No second copy by store, by type or as a zip next to it, and move older kits out of the way (ask before deleting anything the user made). Open it for the user.
- The fastlane folders under `store/` are the generator's working files, not something to hand over.

## 0b. Store rules to design against
Sources (checked 2026-11-18): Apple's [asset best practices](https://developer.apple.com/app-store/asset-best-practices/) and Google's [preview assets help page](https://support.google.com/googleplay/android-developer/answer/9866151). Re-read them when starting a kit; they change. Apple's best-practices page gives **no pixel sizes**: take sizes from its screenshot, app-preview and creative-assets specification pages.

**Apple (App Store)**
- **Sizes to make: iPhone 6.3", iPad 13" and iPhone Duo. Nothing else.** Don't capture or deliver iPhone 6.9", 6.5" or smaller sets.
  - Apple's [screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) (checked 2026-12-25) require "iPhone with Dynamic Island (medium display)", which is the 6.3" group, and iPad 13" if the app runs on iPad. Up to 10 images per device size, no alpha.
  - An older line further down that page still calls the 6.5" size required when 6.9" is missing. If App Store Connect really refuses a submission for that, tell the user and make the size it names; don't add it in advance.
  - **iPhone Duo** is one slot that takes 1398×2034, 2034×1398, 2007×2853 and 2853×2007. Its screenshots add a "made for iPhone Duo" badge to the product page, and become **required in April 2027** for apps built with the iOS 27.1 SDK or later. Always make them. If there is no Duo simulator, say plainly that this set is missing.
  - App preview videos are optional: make them only when asked. iPhone and iPhone Duo previews are 886×1920 or 1920×886 ([preview specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications/)).
- Up to **10 screenshots**, 3 app previews. Only the first **3** appear in search results, so lead with the strongest features and tell a story. If no search-results creative asset is supplied, screenshots/previews are used there instead.
- Show the app in use. Do not spend a whole image on accolades or calls to action. Keep text short and legible; keep key art and text centred and inside the template safe area (header and search creative assets), so nothing is clipped.
- Must not contain: prices, discounts, website URLs, copyright symbols, unverifiable claims (awards you did not win), Apple recognitions ("Editor's Choice", "App of the Day"), logos of or references to other platforms or marketplaces. Content outside the app only if it relates to general functionality. Naming a map or data provider the app really uses is functional; do not use their logos or badges.
- Everything shown on the store must meet a **4+** age rating, even if the app is rated higher.
- Localize the images and any video for each language the app supports.
- Videos (if any): real UI, strong first seconds, a poster frame that works alone, slow pacing, seamless loop, works muted.
- Check the result in App Store Connect's product-page preview. Assets must follow Guideline 2.3 (accurate metadata): they must match the real app.

**Google Play**
- **Icon**: 512×512, **32-bit PNG with alpha**, ≤1024 KB. No badges or text about ranking, price or categories.
- **Feature graphic**: 1024×500, JPEG or 24-bit PNG **without alpha**. Keep logo, name, slogan and main UI near the centre and put background detail at the edges. Use vibrant colours: no pure white, black or dark grey. **Don't repeat the app icon's branding; avoid fine detail, device imagery, third-party trademarks, and Play or other store badges.** Needs **alt text** (console field, ≤140 characters, not starting "photo of" / "image of").
- **Screenshots**: min 2 (across device types), max **8 per device type**, JPEG or 24-bit PNG without alpha, each side 320–3840 px, longest side ≤ **2.3×** shortest (was 2×; checked 2026-12-25), so a plain 1080×2424 phone capture is allowed. For store-recommendation eligibility, apps need **≥4** screenshots at ≥1080 px, **9:16 portrait** (≥1080×1920) or 16:9 landscape (≥1920×1080). Every screenshot needs alt text (≤140 characters).
- **Tablets (7" and 10") and Chromebooks**: ≥4 screenshots, 1080–7680 px, **16:9 or 9:16**, and **no text beyond the core app experience**: use the plain capture, not a captioned poster.
- **Foldables have their own slot**, "Foldable Screenshots" on the Main store listing page (checked 2026-12-25). **Always fill it.** 3–8 images in total, PNG or JPEG, ≤8 MB, each side 960–3840 px.
  - Apps must include at least one of each: **1:1** (unfolded square inner screen), **4:3 landscape** (unfolded wide inner screen) and **10:16 portrait** (folded outer screen of the wide fold). Extras may be 4:3, 3:4, 16:10, 10:16, 1:1, 16:9 or 9:16.
  - Games: at least one 1:1, one inner in 4:3 or 3:4, and one outer in 16:10 or 10:16, matching the game's orientation.
  - The square fold's outer screen (9:16) is covered by the phone screenshots.
  - They must show the app filling both screens, with no stretching and no black bars. Recommend the plain set for upload.
- Phone screenshots: taglines take **no more than 20% of the image**; avoid small text and busy backgrounds behind text; put the most important UI in the first three; no hands or people holding the device; no blur, distortion, stretching or skew. Status bar: no carrier name or notifications; full battery, Wi-Fi and signal.
- Other surfaces only if the app targets them: Wear OS (1:1, ≥384×384, interface only, no frames), Android TV (screenshot + 1280×720 banner), Automotive (800×1280 and 1024×768), XR (8:5, 3840×2400 recommended, 4–8 images, ≤8 MB).
- Preview video: one public/unlisted, ad-free, embeddable, non-age-restricted YouTube URL; show the real experience in the first 10 s; only the first 30 s autoplay muted.
- **Short description** (≤80): core value in plain words. No "best / #1 / top / new / free / discount / sale / million downloads", no calls to action ("download", "install", "try now"), no keyword stuffing, no emoji or emoticons or symbols like ★, no repeated punctuation, no capitalisation for emphasis (acronyms are fine), no unusual characters for the language. Don't repeat the screenshots' messaging, and avoid time-sensitive wording.
- Localize the short description, the feature graphic text and the screenshot taglines per market; localize a preview video's UI, taglines and audio.
- Title and full-description rules live in Play's Metadata policy, which the preview-assets page only links to: read it too.

## 1. Raw captures (simulator/emulator)
- Seed a realistic demo library (a debug-only seeder or `--dart-define`), and never touch the shipping code paths. If live data looks bad (e.g. a network score), use a scratch copy with fake fast readings.
- Clean status bar on iOS: `xcrun simctl status_bar <udid> override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4`. On Android, use demo mode or crop the bar.
- Capture 5–8 screens in story order (hero feature first; the first 3 show in search results). Include a dark-mode shot and the tablet two-pane layout if the app has one.
- Devices: iPhone 6.3" (1206×2622), iPad 13" (2064×2752 portrait / 2752×2064 landscape), and the iPhone Duo in four poses: cover (1398×2034, and turned 2034×1398) and inner display (2853×2007, and turned 2007×2853). For every app on Google Play, also capture a phone, a 7" and a 10" tablet, and both foldables below.
- **Capture every device once per language, with the app itself in that language.** Not just the main phone: tablets, landscape, the Duo and the Android foldables too. For each language: switch the app's own language setting (the in-app language feature, e.g. Settings → Language; restart the app if it requires it), confirm the UI really changed (and mirrored, for right-to-left), seed or localise the demo data so names and labels fit that language where sensible, then take the full screen set. Do **not** reuse the English captures with translated captions on top: the app text inside the device frame must match the caption language. Also check that long translations don't overflow, truncate or break the layout; fix real layout bugs before capturing.
  - Store raw captures per language: `store/raw/<locale>/<device>/<n>_<screen>.png` (for a single-language app, one `<locale>` folder).
  - Set the simulator/device region and language too when the app follows the system locale, so the status-bar date and number formats match.
  - A missing translation that falls back to English is a bug to report, not a screenshot to ship.
- **Close the keyboard before a screenshot of a form.** Flutter's own screenshots can't show the keyboard, only the blank gap it leaves, which hides the Save button. Look at the form screen in every language: short buttons like Cancel often wrap in German, Spanish, Portuguese or Telugu.
- iPad 13" must be an iPad **Pro** 13" simulator (2064×2752); an iPad Air 13" gives 2048×2732. Don't use a simulator that something else already started: create a temporary one and delete it afterwards.
- Pass the simulator `device` explicitly on every simctl and tool call (more than one simulator may be booted).
- iPhone Duo: capture the cover with `--display=1` and the inner display with `--display=3`; fold and unfold through DeviceHub's posture buttons (see the multi-app-screen skill). Turn the simulator for the second orientation of each display, and check the size with `sips` before running the whole set. Take every screen in all four poses, then pick ten: four inner landscape, and two each of the others. `fastlane deliver` may not know the Duo sizes, so they are uploaded by hand from `iphone-duo/`.
- **Android foldables:** two emulator profiles are made for the Play slot. Both were tested on 2026-12-25:

  | Profile (`avdmanager -d`) | Unfolded | Folded | Use |
  |---|---|---|---|
  | `foldable_1_1` | 2106×2106 (1:1) | 1053×1872 (9:16) | inner square |
  | `foldable_4_3` | 2688×2016 (4:3) | 1260×2016 (10:16) | inner wide and outer |

  - Don't use the Pixel Fold profiles for the store: their screens are not exactly 1:1, 4:3 or 10:16, and cropping or stretching to fit is not allowed.
  - Both start unfolded. `adb -s <serial> emu fold` and `adb -s <serial> emu unfold` move the hinge; after folding, send `input keyevent KEYCODE_WAKEUP` and `wm dismiss-keyguard`. Confirm with `wm size` before capturing.
  - `adb exec-out screencap -p` writes a "Multiple displays" warning at the start of the file, which makes the PNG unreadable. Pass `-d <display-id>` from `dumpsys SurfaceFlinger --display-id`, or cut everything before the PNG signature. Flutter's own integration-test screenshots don't have this problem.
  - The inner screens should show the two-pane layout. If the app only stretches its phone layout there, or shows black bars, fix that first with the `multi-app-screen` skill.
  - Take every screen in all three shapes, then pick eight: the three strongest for each inner screen and two for the outer.
  - Create the emulators as temporary AVDs and delete them afterwards.
- Sample the frame's top colour away from the corners: Duo captures mask their rounded corners black.
- Run the app's test suite before capturing. Going through every screen for screenshots tends to surface real bugs: fix them first.

## 2. Composed images (one generator script, re-runnable)
Write or adapt a generator (Swift + CoreGraphics/CoreText on macOS shapes every script, including Devanagari, Arabic and CJK; the template is in `templates/`). Each image gets a brand gradient background, a localized headline and subline, and a device frame, with status bar and home indicator cropped. Arabic and Urdu use right-to-left text. Output **JPEG q0.9, or an opaque PNG**: App Store Connect rejects images with an alpha channel, and **the product page header (3840×1646) and the universal image (5244×2950) must be PNG**. Check sizes and formats against Apple's current specification pages (screenshot-specifications, creative-assets-specifications) before generating, rather than from memory.

| Store | Asset | Exact size |
|---|---|---|
| Play | App icon | 512×512, 32-bit PNG **with alpha**, ≤1 MB |
| Play | Feature graphic | 1024×500, JPEG/24-bit PNG, no alpha; no icon, no device imagery |
| Play | Phone screenshots (4–8) | 1080×1920 (9:16) |
| Play | 7" tablet (4–8) | 1080×1920 (9:16) or 1920×1080; **plain, no captions** |
| Play | 10" tablet (4–8) | 1440×2560 (9:16) or 2560×1440; **plain, no captions** |
| Play | Foldable, one slot (3–8, we make 8) | 2106×2106 (1:1), 2688×2016 (4:3) and 1260×2016 (10:16), at least one of each |
| App Store | iPhone 6.3" (the only iPhone size) | 1206×2622 (or 1179×2556) |
| App Store | iPad 13" | 2064×2752 or 2752×2064 (2048×2732 accepted) |
| App Store | iPhone Duo, one slot (max 10) | 2853×2007, 2007×2853, 1398×2034 and 2034×1398 |
| App Store | App preview video (only when asked) | 886×1920 or 1920×886, iPhone and iPhone Duo |
| App Store | Creative asset: product page header | **3840×1646** (21:9), **PNG only**, no alpha |
| App Store | Creative asset: search results | **3840×2560** (3:2; minimum 1920×1280), JPG or PNG, no alpha |
| App Store | Creative asset: universal, fits either slot | **5244×2950** (16:9), **PNG only**, no alpha |

**App Store header and search images.** Make all three for every language. App Store Connect's *Header Asset* and *Search Results Asset* boxes take one file each: the header and search images, or the universal one in both. They are optional and Apple reviews them.
- **Safe area:** Apple may crop everything outside a fixed box, so the icon, app name and tagline must be completely inside it. Background, device frames and decoration can go outside. Boxes in pixels from the top left (checked 2026-12-24 on Apple's [creative assets specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/creative-assets-specifications/); re-check when starting a kit):

| Image | Safe area | Position |
|---|---|---|
| Header 3840×1646 | 1646×661 | x 1097, y 493 |
| Search 3840×2560 | 2168×1030 | x 836, y 765 |
| Universal 5244×2950 | 1402×962 | x 1921, y 660 |

- Shrink the text until the longest translation fits; never let it run out of the box. Never put the brand block against the left edge of the header: it gets cut off.
- `templates/creative_assets_example.swift` already does this (layout, text fitting, mirroring for right-to-left). `templates/store_assets.swift` does not draw these images.
- **Check** every language on a contact sheet with the safe area outlined, and confirm with `sips` that the size is exact, the header and universal files are PNG, and `hasAlpha` is `no`. Tell the user to look at App Store Connect's own preview after uploading.
- The two PNGs take about 11 MB per language: gitignore them and deliver them in the language folders (section 0a).

- Produce both `framed/` (captioned) and `plain/` (raw, exact size) sets for the App Store.
- Make one full set per **app language**, each built from that language's own in-app captures plus its localized captions. App Store Connect has **no Urdu** localization (Urdu is Play-only). Locale names: Play `en-US, es-ES, fr-FR, hi-IN, ar`; App Store `en-US, es-ES, fr-FR, hi, ar-SA`.
- The generator reads `store/raw/<locale>/<device>/` for each locale and fails loudly if a locale's captures are missing; it never falls back to another language's captures.
- Show tablets in full; phones may bleed off the bottom a little.
- **Caption size**: on Play phone screenshots keep the caption band to ≤20% of the image height (the old template used 23%; shrink the text or the band). Play tablet sets are plain captures with no text.
- **Screens must be full**: a screen that fills a quarter of the phone leaves a blank frame. Seed enough demo rows (people, places, devices) to fill most of the screen, or recapture. Keep the demo data consistent across screens where practical.
- App Store sets: 3 strongest screens first (they show in search); up to 10 allowed. No prices, URLs, ©, awards or other stores' logos in any image. Check that nothing exceeds a 4+ rating.
- The feature graphic is not the icon on a gradient: keep the focal point centred, use vibrant colour, leave out the icon and device frames (or keep them tiny and at the edges), and provide alt text.
- Name output files with a story-order number prefix (`1_dashboard.jpg`, `2_map.jpg`, …): both consoles and fastlane sort by file name.
- Output volume: 12 languages × all sizes is several hundred MB. Don't commit it all: commit the text, the generators and one language, and gitignore the rest. Capture and render in parallel, but only as many simulators and emulators at once as memory allows.
- Open several outputs and look at them (a phone and a tablet, an RTL locale, the feature graphic) before you finish. In every non-English output, check that the text **inside the device frame** is in that language, not just the caption.

## 3. Listing text (every app language)
Write text for **every language the app supports**, in two forms:

**a) One file per language: what the user copies from.** 12 languages means exactly 12 files, `store/metadata/<Language>.txt` (`English.txt`, `Hindi.txt`, …). Each holds *all* the text of that language for both stores: app name, subtitle, keywords, promotional text, description, what's new, URLs, category and copyright for the App Store; app name, short description, full description and release notes for Play. Every heading shows the length and the limit. Never hand the user only the split files.
- Build them from the split files with the script next to this file, so the two can't disagree: `python3 <this skill's folder>/templates/metadata_by_language.py <metadata dir> store/metadata --app "<App name>"`. It matches Play and App Store locales, and fails on a missing or over-limit field. Copy the script into the project's `tool/store/` so the project can re-run it.
- If the project's own listing generator already writes these files, run that instead.
- Re-run it after any text change, then rebuild the language folders (section 0a), which put each file at the top of its language's folder.

**b) Split files (fastlane layout): only for automatic upload.** Tell the user they can ignore these when pasting by hand.
- Play, `metadata/android/<locale>/`:
  - `title.txt` (≤30 chars)
  - `short_description.txt` (≤80)
  - `full_description.txt` (≤4000, with sections in caps and bullets)
  - `changelogs/<versionCode>.txt` (≤500)
- App Store, `metadata/ios/<locale>/`:
  - `name.txt` (≤30) and `subtitle.txt` (≤30)
  - `keywords.txt` (≤100 **bytes**, not characters: Arabic, Cyrillic and accented letters take 2 bytes, Indic and CJK letters 3; comma-separated without spaces, each longer than two characters, no words already in the name or subtitle, no other app or company names). For Indic languages, mix in short English terms people search for.
  - `promotional_text.txt` (≤170), `description.txt` (≤4000) and `release_notes.txt`
  - `privacy_url.txt`, `support_url.txt` and `marketing_url.txt`
  - Top level: `copyright.txt`, `primary_category.txt` and `secondary_category.txt`
- Add a `Deliverfile` with `metadata_path` and `screenshots_path` if they don't live in fastlane's default folders.
- Play short description: obey the prohibited-content list in section 0b (no claims, CTAs, emoji, caps for emphasis). Full description: check Play's Metadata policy (no keyword stuffing, no misleading claims). App Store text: no prices, URLs or other platforms' names used as marketing.
- Platform wording: use "Face ID / Touch ID / passcode" and "photo library" on iOS; "fingerprint, face or screen lock" and "gallery" on Android.
- **Count every field's length with the script above** and fix anything over its limit.

## 4. Kit docs with console answers
Write `LISTING.md` (Play) and `APPSTORE.md` (App Store) next to the assets:
- **Assets:** a table of asset, requirement and file path, plus the screenshot order.
- **Alt text** for the feature graphic and every Play screenshot (≤140 characters, not starting "photo of"/"image of"), written out per locale so it can be pasted into the console.
- **Rule check**: a short list of the Apple and Play asset rules from section 0b with a pass/fail for each (for example caption share ≤20%, no URLs or prices in images, tablet screenshots uncaptioned, short description free of CTA/claims/emoji).
- **Listing text:** each field with its limit and the en-US value with its character count.
- **Play Console answers:**
  - category and tags
  - pricing and ads
  - IARC content rating
  - target audience
  - permissions and their justification
  - the **Data safety** form, consistent with the SDKs actually in the app
  - the advertising ID declaration
  - privacy policy URL and contact email
  - upload key SHA-1/SHA-256, Play App Signing, and the AAB command
- **App Store answers:**
  - the **App Privacy label** table (data type, purpose, linked, tracking)
  - IDFA
  - export compliance, and whether `ITSAppUsesNonExemptEncryption` is set to false in Info.plist
  - age rating, category and price
  - App Review notes (demo steps; sign-in not required, or a demo account)
- **Upload steps:** Transporter or `fastlane deliver`; the AAB to Play's internal testing track; bump the `+N` build number on every upload.
- **Checklist:**
  - privacy policy hosted and in sync with the data collected
  - support URL works
  - signed build tested on a real device
  - no secrets in the repo

## 5. Finish
- Commit the generator, the docs and a reasonable set of outputs (section 2). Push if the project's workflow does.
- Lead with the language folders (section 0a) and say how many files each has. Tell the user what they still have to do by hand (upload with their own sign-in, the console forms), and anything left out (for example app preview videos, or Urdu on the App Store).
- Never upload, sign in, or submit store forms on the user's behalf.
