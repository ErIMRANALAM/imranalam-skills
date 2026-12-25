---
name: multi-app-screen
description: "Design and build an app's UI/UX so it works on every screen size, including iPhone, iPhone Duo (cover and unfolded inner display), iPad (portrait, landscape, Split View/Slide Over), Android phones, Android tablets and Android foldables (square 1:1 and wide 4:3 inner screens, the folded outer screen, book and tabletop posture, hinges), in both orientations and in RTL. Use when the user says \"multi_app_screen\", \"multi app screen\", \"support all screen sizes\", \"iPad/tablet/fold friendly\", \"adaptive/responsive UI\", or similar."
---

# multi_app_screen: one app, every screen

When the user asks for **multi_app_screen** (or for all screen sizes, or tablet/fold support), make the whole app adaptive in one pass: audit, design, implement, test and verify on real simulators and emulators. Don't stop at "phones stretched wider". Working code to start from, in `templates/`:
- `window_size.dart`: `WindowSize` classes, a hinge-aware `twoPaneSplit` (RTL-correct) and `ReadableWidth`/`readableInset`. Its tests are in `window_size_test.dart`.
- `two_pane_fold.dart`: `AdaptiveTwoPane` (side by side for a vertical crease, stacked for a horizontal tabletop fold) and `CenteredList`.
- `list_detail_test_example.dart`: tapping an item opens it in a side pane on wide screens and pushes a route on phones.
- `layout_matrix_test_example.dart`: fakes device sizes and folds, and scales the Ahem test font so the overflow checks mean something.
- `android_folds.dart`: every Android fold screen and posture as ready-made test devices (section 5).

**Your defaults.** If `my-defaults.md` is next to this file, or `~/.claude/multi-app-screen-defaults.md` exists, read it first: it holds the user's own reference projects and preferences, and it wins over the general rules here.

**Where this runs.** The code changes and widget tests work anywhere the project and Flutter are available, including cloud sessions. Simulator and emulator checks (section 6) need a computer with Xcode or the Android SDK; elsewhere, run the widget tests and say which device checks are still open.

## 1. Audit first
- List every screen, dialog, bottom sheet and full-screen flow (camera, editor, onboarding, lock and paywall screens).
- For each one, note:
  - what breaks or wastes space at 1032 pt (iPad Pro 13" portrait), 1376 pt (landscape), 466 pt (Duo cover), 864×864 (square fold) and 480×768 (short, wide fold cover)
  - whether anything sits under a hinge
  - hard-coded widths and heights, `MediaQuery.size` used where a `LayoutBuilder` belongs, fixed aspect ratios, and orientation locks
- Then write a short plan: which screens get two panes, which get a capped reading width, and which go edge to edge (camera, image viewer).

## 2. Layout rules (window size classes, logical px / pt)
| Class | Width | Typical devices | Layout |
|---|---|---|---|
| compact | < 600 | iPhones, iPhone Duo cover (~466), Android phones, folded foldables, narrow split-screen | one column, bottom actions, FAB |
| medium | 600–839 | iPad mini portrait (744), Android 7–8" tablets, unfolded foldable portrait (~670–700), iPad Split View | one column, content capped at ~640–720 and centred; grids gain columns; navigation rail optional |
| expanded | ≥ 840 | iPad 11"/13" in either orientation, 10" tablets, unfolded foldables in landscape, phones in landscape, desktop | **list–detail / two panes** (primary pane 40%, clamped 360–460), navigation rail |

Choose by **available width** (`LayoutBuilder` or `MediaQuery.sizeOf`), never by device model or `Platform.isIOS`. iPad Split View and Slide Over, Android multi-window and desktop resizing all change the width at runtime. Never lock orientation on tablets.

**Foldables and hinges** (`MediaQuery.displayFeaturesOf`):
- A `hinge`, or a `fold` in `postureHalfOpened`, splits the layout exactly at the feature. Leave the crease empty and give it a gap the width of its bounds.
- A vertical crease puts panes side by side (book posture). A horizontal crease stacks them: content on top, controls below (tabletop posture).
- A `fold` that lies flat (`postureFlat`) is just a big screen. Ignore `cutout`s.
- Each side needs at least ~280–330 dp to be useful, or stay one pane.

**Android fold screens** (Google's emulator profiles, measured 2026-12-25; the last row is an older tall fold):
| Fold | Open (dp) | Closed (dp) | What to design for |
|---|---|---|---|
| Square 1:1 (`foldable_1_1`) | 864×864 | 432×768 | as tall as it is wide; Google's own test list uses 802×802 |
| Wide 4:3 (`foldable_4_3`) | 1024×768, turned 768×1024 | 480×768 | opens in **landscape**; the cover is short and wide |
| Tall (7.6") | 673×841 | 337×841 | very narrow cover |

- **A square fold sits right on the 840 breakpoint**: 802 is medium and 864 is expanded, and an 80 dp navigation rail takes 864 down to 784 of content. Both layouts must look finished at this size. Decide panes from the content width left beside the rail, not the window width.
- **Orientation means nothing on a square screen.** Never branch on `Orientation` or on width > height; use the width and height classes.
- **The covers are short** (768 dp high). Check that forms, sheets, PIN pads and onboarding fit or scroll there, also with the keyboard open.
- **Opening and closing changes the size while the app runs.** Keep the tab, scroll position, typed text, open sheet and selected item. Closing with a detail pane open pushes that item as a page; opening again returns to two panes.
- **No black bars and no stretched phone layout** on either screen. Google's lowest quality tier (Tier 3) already forbids letterboxing, and Tiers 1 and 2 can earn a store badge and promotion: see the [adaptive app quality guidelines](https://developer.android.com/docs/quality-guidelines/adaptive-app-quality).
- **Tabletop** (half open, crease side to side): content above, controls below, for timers, players, cameras, calculators and keypads. **Book** (half open, crease top to bottom): one pane on each side, nothing across the crease, and dialogs on one side of it.

**RTL:** the primary pane goes on the reading-start side. Use `EdgeInsetsDirectional`, `AlignmentDirectional` and `PositionedDirectional`. When a hinge splits an RTL layout, the primary width is the space to the **right** of the hinge.

## 3. UX patterns per class
- **List–detail:**
  - On expanded widths, keep the list and show the selection in the detail pane: highlight the selected item, and show a placeholder ("Nothing selected") when empty.
  - In embedded mode the detail screen has no back button; it closes itself when the item is deleted.
  - On compact widths the same tap pushes a route.
- **Reading width:** cap text, forms and settings at ~560–720. Keep the scroll view full width, so the scrollbar and overscroll stay at the screen edge, and pad the content instead.
- **Grids:** derive the column count from the width (`SliverGridDelegateWithMaxCrossAxisExtent`), not a fixed number.
- **Sheets and dialogs:** cap bottom sheets at ~640 wide and dialogs at ~560. On expanded widths, prefer a side sheet or dialog to a full-screen route.
- **Bottom toolbars:** cap their width (~600) and centre them; spread actions out no further.
- **Navigation:** bottom bar on compact; `NavigationRail` on medium and expanded (extended rail ≥ 1200).
- **Touch targets:** at least 48 dp. Add hover, focus and keyboard shortcuts for iPad keyboards and Android tablets with a mouse.
- **Safe areas:** `SafeArea` / `MediaQuery.paddingOf` everywhere. Watch the Dynamic Island, the iPad home indicator, Android gesture navigation, display cutouts and the iPhone Duo status pill.
- **Images, camera and canvases:** fit with `BoxFit.contain` and keep the aspect ratio. Interactive overlays (crop handles, for example) need hit areas inside the widget's bounds.
- **Text scaling:** test at 1.3–2.0× and make sure layouts don't overflow.

## 4. Platform setup
- **iOS:**
  - `UISupportedInterfaceOrientations~ipad` lists all four orientations.
  - Keep `UIRequiresFullScreen` false, so Split View and Slide Over work.
  - `TARGETED_DEVICE_FAMILY = "1,2"`.
- **Android:**
  - `android:resizeableActivity="true"`, and no `screenOrientation` lock on the main activity.
  - `configChanges` should include `screenSize|smallestScreenSize|screenLayout|orientation|density`, so a fold or unfold doesn't restart the activity and lose state.
  - Flutter reports hinges and folds through `MediaQuery.displayFeatures` on Android (Jetpack WindowManager); no extra package is needed.

## 5. Tests (widget tests, no device needed)
- Fake sizes with `tester.view.physicalSize` and `devicePixelRatio = 1`, and reset them in `addTearDown`. Cover at least:
  - phone: 402×874
  - Duo cover: 466×~1000
  - iPad mini: 744×1133
  - iPad 13" portrait: 1032×1376
  - iPad 13" landscape: 1376×1032
  - landscape phone: 874×402
  - **every Android fold**: copy `templates/android_folds.dart` into the project's tests and run every screen on each entry of `androidFolds` (13: both covers, open, book and tabletop, the 802 square, the 4:3 turned, and older tall folds), once in LTR and once in RTL
- Test the change itself: open an item or type in a form, switch `physicalSize` from the inner to the outer size and back, and check that nothing is lost
- Fake folds with `tester.view.displayFeatures = [DisplayFeature(...)]`: a vertical hinge, a half-opened fold, a flat fold (expect one pane), and a horizontal tabletop fold.
- Test the pure split and size-class logic separately (as in `window_size_test.dart`). Test the screens for which panes appear, embedded mode with no back button, and that deleting the open item closes the pane (as in `list_detail_test_example.dart`). Assert there are no overflow errors.
- The Ahem test font is about 2× wider than real fonts. Scale text down in overflow tests (as in `layout_matrix_test_example.dart`) so they mean something.
- Drift and Riverpod timers: pump an empty `SizedBox` at the end of each test so it doesn't hang.

## 6. Verify on real simulators and emulators (screenshots as proof)
- iOS (`xcrun simctl list devicetypes`):
  - iPhone 18 Pro, plus Pro Max or Air
  - **iPhone Duo**: the cover display and the inner display, in both orientations.
    - Screenshots: `xcrun simctl io <udid> screenshot --display=1` is the cover and `--display=3` the inner display.
    - Fold and unfold: open `/Applications/Xcode.app/Contents/Applications/DeviceHub.app` and click its posture buttons (help text "Closed" / "Open" / "Partially Open") via `osascript` + System Events.
    - Taps on the cover are unreliable in the simulator. Navigate on the inner display, then fold.
    - The cover reports its floating status pill as a **side** safe-area inset with no top inset. Only content near the top should avoid it. Each pane of a two-pane layout should drop the inset on its inner edge (`PaneSafeArea`). Build pane content under that wrapper, not from the parent's context.
    - Folding with a document open in the detail pane should push it as a full-screen page, not drop it.
  - iPad mini, and iPad Pro 13" in portrait and landscape, including a Split View width
- Android:
  - a phone, a 10" tablet, and **both** fold profiles, `foldable_1_1` and `foldable_4_3` (names for `avdmanager create avd -d`), each closed, open, book and tabletop. Create them as temporary AVDs and delete them afterwards
    - `adb -s <serial> emu posture 1` closes, `2` half-opens, `3` opens (`emu fold` / `emu unfold` also work). Check with `adb shell cmd device_state print-state`: 0 closed, 1 half open, 2 open.
    - The crease starts top to bottom, so half-open gives book posture. For tabletop, turn the screen as well: `adb shell cmd window user-rotation lock 1` (`lock 0` turns it back).
    - After closing, the cover is locked: `input keyevent KEYCODE_WAKEUP`, then `wm dismiss-keyguard`.
    - `adb exec-out screencap -p` puts a "Multiple displays" warning before the PNG data on folds. Pass `-d <display-id>` (from `dumpsys SurfaceFlinger --display-id`) or strip it.
    - Look at each one: panes balanced on the square screen, nothing under the crease, no black bars, and the same item still open after closing and reopening.
  - a desktop or resizable emulator
- Always pass the simulator/device explicitly when more than one is running.
- Check: no overflow, nothing under a hinge or cutout, RTL (ar/ur) mirrored correctly, state kept across a rotation or fold, keyboard not covering inputs.

## 7. Finish
- Store screenshots of the fold screens are part of the `app-assets` skill (Play's "Foldable Screenshots" slot): it uses the same two profiles, so fix the layout here before capturing there.
- Run analyze and the full test suite (check the exit code). Commit, with the screenshots shown to the user.
- Summarize per device class what changed, plus any known limits (e.g. a simulator that doesn't report a safe-area inset).
- Keep one adaptive helper file as the single source of truth for breakpoints, and document it in the project's CLAUDE.md.
