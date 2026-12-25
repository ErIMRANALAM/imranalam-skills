# imranalam.in: Claude skills for app developers

Three skills that take a mobile app from "it runs on my phone" to a finished store listing and its first social posts.

| Skill | Ask for | What you get |
|---|---|---|
| **app-assets** | "Make the app assets" | Every Google Play and App Store screenshot size, icon, feature graphic, listing text in each language your app supports, and answers for the console forms |
| **multi-app-screen** | "Support all screen sizes" | An adaptive layout for phones, tablets, iPad, iPhone Duo and Android foldables, with widget tests. Written for Flutter |
| **app-promo** | "Make a promo carousel for this app" | Up to 10 slides (1080×1350) made from your real screenshots, a caption for each network, and scheduled posts if you connect a scheduler |

## What you need

- **app-assets:** a Mac with Xcode and the Android SDK for the full set of images. The text and console answers work anywhere.
- **multi-app-screen:** your Flutter project. Simulators and emulators are only needed for the final visual checks.
- **app-promo:** a browser Claude can draw with, such as Chrome, Edge or Chromium. Scheduling needs your own account with [Schedulr](https://schedulr.in) or another connector that can schedule posts. Without one you still get the slides and captions.

## Your data

- The skills are instructions only. They contain no scripts and collect nothing.
- If you ask app-promo to schedule posts, your slides and captions go to the scheduling service you connected. Nothing is posted until you have seen the slides, captions, accounts and time, and said yes.
- app-promo looks up your app's public Google Play and App Store pages to check which version is live.
- If you agree, it saves your company name, contact email and account names in `~/.claude/app-promo-defaults.md` on your computer. Delete that file at any time.
- The skills never upload or submit anything to the app stores.

## Good to know

- Store badges are not included. Download the official ones from [Google](https://play.google.com/intl/en_us/badges/) and [Apple](https://developer.apple.com/app-store/marketing/guidelines/).
- Store rules change. The skills give the date each rule was checked, and ask Claude to check again.
- An edition with ready-made scripts for the images and slides is on [GitHub](https://github.com/ErIMRANALAM/imranalam-skills).

Made by [Imran Alam](https://imranalam.in). MIT License. Not affiliated with Anthropic, Apple or Google.
