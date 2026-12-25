# imranalam.in: Claude skills for app developers

Three skills that take a mobile app from "it runs on my phone" to a finished store listing and its first social posts. They work in Claude Code, and partly in Claude chat.

| Skill | Ask for | What you get |
|---|---|---|
| **app-assets** | "Make the app assets" | Every Google Play and App Store screenshot size, icon, feature graphic, listing text in each language your app supports, and answers for the console forms |
| **multi-app-screen** | "Support all screen sizes" | An adaptive layout for phones, tablets, iPad, iPhone Duo and Android foldables, with widget tests. Written for Flutter |
| **app-promo** | "Make a promo carousel for this app" | Up to 10 slides (1080×1350) made from your real screenshots, a caption for each network, and scheduled posts if you connect a scheduler |

## Install

**Claude Code**

```
/plugin marketplace add ErIMRANALAM/imranalam-skills
/plugin install imranalam-in@imranalam-in
```

**Claude in the browser or desktop app:** open [Plugins](https://claude.ai/customize/plugins), choose **Add > Add marketplace**, enter `ErIMRANALAM/imranalam-skills`, then add **imranalam.in**. After that it also works in the phone app.

Then ask in your own words, or type `/imranalam-in:app-promo`.

## What you need

- **app-assets:** a Mac with Xcode and the Android SDK for the full set of images. The text and console answers work anywhere.
- **multi-app-screen:** your Flutter project. Simulators and emulators are only needed for the final visual checks.
- **app-promo:** Python 3 with Pillow, and Chrome, Edge or Chromium. Scheduling needs your own account with [Schedulr](https://schedulr.in) or another connector that can schedule posts. Without one you still get the slides and captions.

## Good to know

- Nothing is posted until you say yes. app-promo saves drafts, shows you the slides, captions, accounts and time, and asks first.
- The skills never upload or submit anything to the app stores.
- To save your company name, contact email and accounts, let app-promo write them to `~/.claude/app-promo-defaults.md` on your computer.
- Store badges are not included. Download the official ones from [Google](https://play.google.com/intl/en_us/badges/) and [Apple](https://developer.apple.com/app-store/marketing/guidelines/); the skill gives the links.
- Store rules change. The skills give the date each rule was checked, and ask Claude to check again.

Made by [Imran Alam](https://imranalam.in). The code is under the MIT License; the bundled fonts are under the SIL Open Font License. Not affiliated with Anthropic, Apple or Google.
