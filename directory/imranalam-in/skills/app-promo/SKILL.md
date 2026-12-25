---
name: app-promo
description: "Make a promo carousel (banner slides) for any of the user's apps from its real screenshots, with the app icon, numbered features, a Google Play / App Store call to action, captions and hashtags, then schedule it on Instagram, X and the LinkedIn page through the Schedulr connector (MCP). Use when the user says \"app promo\", \"promo banner\", \"promo post\", \"instagram carousel\", \"social media post for this app\", \"schedule a post for this app\", or similar."
---

# App promo: carousel, captions and scheduling in one go

For the app in the current project (or the one the user names), make the slides, write a caption for each network, save drafts in Schedulr, show everything, and schedule after the user's yes. Do it in one turn up to that yes. `templates/example_promo.json` is a complete example of a slide plan.

**Your defaults.** If `my-defaults.md` is next to this file, or `~/.claude/app-promo-defaults.md` exists, read it first: it holds the user's own company name, contact email, accounts and folders, and it wins over the general rules here.

If there is none, ask once, in one question, for the company name and contact email for the small print and which accounts to post to. Offer to save the answers as `~/.claude/app-promo-defaults.md`.

**Unless the user says otherwise**
- 12 features on 10 slides: cover, 8 feature slides, store slide. Instagram's API takes at most 10 images. If the app honestly has fewer good features, use fewer and say so; never pad.
- 1080×1350 JPEG. Small text at the bottom of every slide: "© <current year> <company>" on the left and the contact email on the right.
- Instagram, X and a LinkedIn **Page**. A connector often holds several brands and personal accounts, so match the handle in `list_accounts` every time and take the id from there. For an app with its own brand account, ask which to use.
- English.

**Where this runs.** Drawing the slides needs Chrome, Edge or Chromium, or Playwright with a browser. In a browser or phone chat, a cloud session or another computer:
- The user's local projects aren't there. Work from the GitHub repository if one is connected; otherwise ask for the app's name, 4 to 8 full-size screenshots and the icon. Raw captures are usually not in git.
- If there is no browser to draw with, say so and ask the user whether to install one. Either way, still deliver the captions and the plan for each slide.
- If uploading to Schedulr is blocked by the network settings, hand over the slides and captions, and let the user add the pictures at https://schedulr.in/media; then make the drafts with those `media_id`s from `list_media`.

## 1. Check the facts first
- Read the project's CLAUDE.md, store text (`store/metadata`, `LISTING.md`) and app name. Use only the current name; look for notes about a rename or a trademark.
- **Is it live, and which version?** Google Play: `https://play.google.com/store/apps/details?id=<applicationId>`. App Store: `https://itunes.apple.com/lookup?bundleId=<bundle id>&country=<two-letter store country>` (gives the version and the app's id).
  - Show a store button and link only for a store where the app is live. If it is live nowhere, tell the user and ask before going on.
  - The two stores often have different versions. **Promise only features that are in the live version on every store shown**; check older versions with `git show <commit>:<path>`. Tell the user what you left out.
- No claims you can't back up: no ratings, download numbers, "best" or "#1". Say "your records stay on your phone", not "no data collected", if the app has analytics. Say "free" only if it is.

## 2. Pictures
- Use real screenshots: `store/raw/`, `store/screens/`, `store/plain/` in the project or the main checkout. If there are none, capture them on a simulator with demo data (the `app-assets` skill explains how). Never show real people's data.
- Look at them on one contact sheet, then draw pixel rulers over a copy of each one to find the crop positions.
- **Crop to the part that proves the headline** and show it large. A whole phone screen is unreadable in a feed. Leave out status bars, floating buttons and half-cut numbers.
- The screen must agree with the headline: no "Repeat: Never" under "Set rent to repeat", no switched-off toggle under "Lock it with your face". Recapture, or crop differently.

## 3. Slides
Copy `templates/example_promo.json` to `<project>/release/<App>-social-carousel/promo.json` (the main checkout, gitignored; if the project has no ignored release folder, ask where to put it), rewrite it for the app, then draw it.

**How to draw.** Write one HTML page per slide and take a 1080×1350 screenshot of each with a headless browser. Save as JPEG, quality about 93, named `<slug>-01.jpg` and so on, plus `preview-all-slides.png` with every slide side by side.
- Margins 84 px, footer band 78 px. Top row: the icon at 60 px, the app's name, and "3 of 12" on the right.
- Headline 104 to 124 px, bold, line height 1, slightly tight letter spacing, balanced line breaks. Text under it 41 px. Footer 25 px. Use one characterful headline font and one plain text font whose licences allow it, and wait until the fonts have loaded.
- `box` in the plan is left, top, right, bottom in the screenshot's own pixels. Show that part only, with rounded corners, at most 1.35 times its real size.
- Give each slide a solid background colour. Text contrast must be at least 4.5 to 1.

- Slide types: `cover`, `feature` (one or more crops), `pair` (two features), `list` (features best told in words), `split` (light and dark), `cta` (store buttons). Crop options: `box`, `width`, `radius`, `bleed` (runs off the bottom), `frame` (tablet bezel), `margin`.
- **Don't reuse the example's look.** Take colours from the app's own icon and screens, and give each slide a colour that means something in that app. Vary the slide types.
- **Cover:** the problem the app solves, as a question or a plain statement the reader recognises, over a real crop. Not the app's name or "Introducing…".
- **Headlines:** say what the person can do, in 3 to 7 words ("Remember who owes whom."). The line under it is optional: one fact, never a repeat.
- Check in the page itself that nothing runs into the footer or past the right edge. Also check that the features are numbered in order with none missing, every crop is inside its picture, and there are 2 to 10 slides. Fix the cause. Then **look at `preview-all-slides.png` yourself**, and at one or two slides at full size.

## 4. Captions: one per network, not one for all
| | Instagram | X | LinkedIn page |
|---|---|---|---|
| Images | all 10 | 4: cover, two strongest, store slide | all 10 |
| Length | up to 2,200 characters | 280, counting links in full | up to 3,000 |
| Store links | can't be tapped: "Search "<App>" on Google Play or the App Store" | both links | both links |
| Hashtags | 5 | 2 | 5 |

- Start with the cover's question. Then the numbered features (Instagram, LinkedIn) or one sentence (X), the call to action, and one easy question to answer in the comments.
- End Instagram and LinkedIn with the copyright line; put the contact email there too.
- Hashtags: the app's name, then what people search for. Not `#love` or `#instagood`.
- Say "link in bio" only if that account's bio really has the link. Open every link once before using it.

## 5. Schedule with Schedulr
The tools come from the **Schedulr** connector (https://schedulr.in, needs the user's own account); their names end in the words below. Load them with ToolSearch (`schedule_post upload_media list_accounts create_draft reschedule_post`). If the user has a different scheduling connector, follow the same order with its tools: check, save as drafts, show, get the yes, schedule. With no connector, stop after section 4 and hand over the slides and captions.

1. `get_overview` (time zone, time now, limits), `list_accounts`, and `list_posts` around the planned day, so posts to the same account don't clash.
2. `upload_media` once per image: each call returns an address for **one** file that lasts 10 minutes. Then send the file to that address as the form field `file`, and note each `media_id` in slide order.
3. `preview_post` for each network. Fix anything under `problem`, `warnings` or `shortened`.
4. `create_draft` for each network, **three separate posts**. Drafts are never published on their own.
5. Show the preview picture (SendUserFile), the captions or draft links, the exact accounts, and what you left out. Then ask **once** for the go-ahead with a date and time. If the user gave a time, use it; if not, suggest the next evening at 7:30 pm in their time zone.
6. After a clear yes, `reschedule_post` on the drafts (this gives them the time). Don't use `schedule_post` as well, or it goes out twice. Check that every answer says `scheduled` with the right account and time.

A scheduled post goes public by itself, so never skip the yes in step 5, unless the user said in this request to schedule without checking and gave the time. To change a post later: `update_post`, `reschedule_post`, or `cancel_post` (back to a draft).

## 6. Finish
Give the date, time, accounts and the three Schedulr links, and where the slides are saved. Remind the user to answer the first comments that evening. `get_results` shows the numbers a day or two later, if they ask.

**Store buttons.** Use only the official badges, and never redraw, recolour or stretch them. Ask the user before downloading them, then save them next to `promo.json`. Google's picture has an empty border: line the two badges up by what is visible.
- Google Play: `https://play.google.com/intl/en_us/badges/static/images/badges/en_badge_web_generic.png` ([rules](https://play.google.com/intl/en_us/badges/))
- App Store: `https://toolbox.marketingtools.apple.com/api/v2/badges/download-on-the-app-store/black/en-us`, an SVG ([rules](https://developer.apple.com/app-store/marketing/guidelines/))
