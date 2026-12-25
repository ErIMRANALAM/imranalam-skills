#!/usr/bin/env python3
"""EXAMPLE: copy to the project's tool/store/ and edit SCREENS, the size
tables and plan() to match that project's files. Needs captions.json with a name, play
and asc locale per language. Empty DUO only if no Duo simulator exists, and say so.
DUO's turned poses, FOLDABLE and the plain phone files need captures of their
own: the project's image generator must write them too.

Sorts the finished store kit into one folder per language, all laid out alike.

    python3 tool/store/language_folders.py <output dir>

    <output dir>/en/
      English.txt                          every text field, both stores
      app-store/
        header_3840x1646.png  search_3840x2560.jpg  universal_5244x2950.png
        screenshots/<size>/1_dashboard.jpg ...          with captions
        screenshots-plain/<size>/1_dashboard.jpg ...    without captions
        screenshots[-plain]/iphone-duo/01_inner-landscape_dashboard.jpg ...
      google-play/
        feature-graphic_1024x500.jpg  icon_512x512.png
        screenshots/<size>/...
        screenshots-plain/<size>/...
        screenshots[-plain]/foldable/1_square_dashboard.jpg ...

Run after listing.py and store_assets. Every language must have every file at
its exact size, or nothing is written: a missing file is never left out quietly
or filled in from another language. An existing <output dir> is replaced only
if this script made it.
"""
import json
import os
import shutil
import struct
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
STORE = os.path.join(ROOT, "store")
SCREENS = ["1_dashboard", "2_history", "3_add", "4_reports", "5_loans", "6_dark"]
MARKER = ".made-by-language_folders"

# folder name -> (file prefix, width, height)
APPLE = {
    "iphone-6.3": ("iPhone63", 1206, 2622),
    "ipad-13-portrait": ("iPad13", 2064, 2752),
    "ipad-13-landscape": ("iPad13L", 2752, 2064),
}
# App Store Connect has one iPhone Duo slot for all four sizes, at most 10 images:
# (file prefix, name, screen, width, height), in upload order.
DUO = [
    ("DuoInner", "inner-landscape", "1_dashboard", 2853, 2007),
    ("DuoInner", "inner-landscape", "5_loans", 2853, 2007),
    ("DuoInner", "inner-landscape", "4_reports", 2853, 2007),
    ("DuoInner", "inner-landscape", "2_history", 2853, 2007),
    ("DuoInnerP", "inner-portrait", "1_dashboard", 2007, 2853),
    ("DuoInnerP", "inner-portrait", "4_reports", 2007, 2853),
    ("DuoCover", "cover-portrait", "1_dashboard", 1398, 2034),
    ("DuoCover", "cover-portrait", "3_add", 1398, 2034),
    ("DuoCoverL", "cover-landscape", "2_history", 2034, 1398),
    ("DuoCoverL", "cover-landscape", "6_dark", 2034, 1398),
]
# folder name -> (fastlane folder, width, height)
PLAY = {
    "phone": ("phoneScreenshots", 1080, 1920),
    "tablet-7": ("sevenInchScreenshots", 1200, 1920),
    "tablet-10": ("tenInchScreenshots", 2560, 1600),
}
# Play's one "Foldable Screenshots" slot takes 3-8 images with at least one of each shape:
# (file prefix, screen, width, height), in upload order. Needs all of 1:1, 4:3 and 10:16.
FOLDABLE = [
    ("FoldSquare", "1_dashboard", 2106, 2106),
    ("FoldSquare", "5_loans", 2106, 2106),
    ("FoldSquare", "4_reports", 2106, 2106),
    ("FoldWide", "1_dashboard", 2688, 2016),
    ("FoldWide", "5_loans", 2688, 2016),
    ("FoldWide", "4_reports", 2688, 2016),
    ("FoldOuter", "2_history", 1260, 2016),
    ("FoldOuter", "3_add", 1260, 2016),
]
# Play allows a longest side of up to 2.3x the shortest, so a plain 1080x2424 phone fits.
PLAY_PLAIN = {"phone": ("AndroidPhone", 1080, 2424), "tablet-7": ("AndroidTablet7", 1200, 1920), "tablet-10": ("AndroidTablet10", 2560, 1600)}
CREATIVE = {
    "header_3840x1646.png": (3840, 1646),
    "search_3840x2560.jpg": (3840, 2560),
    "universal_5244x2950.png": (5244, 2950),
}


def image_size(path):
    """(width, height) of a JPEG or PNG, from its header."""
    with open(path, "rb") as f:
        data = f.read(262144)
    if data[:8] == b"\x89PNG\r\n\x1a\n":
        return struct.unpack(">II", data[16:24])
    i = 2
    while i + 9 < len(data):
        marker, length = data[i + 1], struct.unpack(">H", data[i + 2:i + 4])[0]
        if 0xC0 <= marker <= 0xCF and marker not in (0xC4, 0xC8, 0xCC):
            h, w = struct.unpack(">HH", data[i + 5:i + 9])
            return w, h
        i += 2 + length
    return None


def plan(lang, info):
    """[(source, path inside the language folder, size or None)]"""
    asc, play = info["asc"], info["play"]
    apple = os.path.join(STORE, "app-store")
    images = os.path.join(STORE, "fastlane", "metadata", "android", play, "images")
    plain = os.path.join(STORE, "plain", asc)
    files = [(os.path.join(STORE, "metadata", f"{info['name']}.txt"), f"{info['name']}.txt", None)]
    for name, size in CREATIVE.items():
        files.append((os.path.join(apple, "creative", asc, name), f"app-store/{name}", size))
    files.append((os.path.join(images, "featureGraphic.jpg"), "google-play/feature-graphic_1024x500.jpg", (1024, 500)))
    files.append((os.path.join(STORE, "fastlane", "metadata", "android", "en-US", "images", "icon.png"),
                  "google-play/icon_512x512.png", (512, 512)))
    for s in SCREENS:
        for folder, (prefix, w, h) in APPLE.items():
            framed = os.path.join(STORE, "fastlane", "screenshots", asc)
            files.append((os.path.join(framed, f"{prefix}_{s}.jpg"), f"app-store/screenshots/{folder}/{s}.jpg", (w, h)))
            files.append((os.path.join(plain, f"{prefix}_{s}.jpg"), f"app-store/screenshots-plain/{folder}/{s}.jpg", (w, h)))
        for folder, (source, w, h) in PLAY.items():
            files.append((os.path.join(images, source, f"{s}.jpg"), f"google-play/screenshots/{folder}/{s}.jpg", (w, h)))
        for folder, (prefix, w, h) in PLAY_PLAIN.items():
            files.append((os.path.join(plain, f"{prefix}_{s}.jpg"), f"google-play/screenshots-plain/{folder}/{s}.jpg", (w, h)))
    for n, (prefix, pose, s, w, h) in enumerate(DUO, 1):
        name = f"{n:02}_{pose}_{s.split('_', 1)[1]}.jpg"
        files.append((os.path.join(apple, "duo", asc, f"{prefix}_{s}.jpg"), f"app-store/screenshots/iphone-duo/{name}", (w, h)))
        files.append((os.path.join(plain, f"{prefix}_{s}.jpg"), f"app-store/screenshots-plain/iphone-duo/{name}", (w, h)))
    for n, (prefix, s, w, h) in enumerate(FOLDABLE, 1):
        name = f"{n}_{prefix.replace('Fold', '').lower()}_{s.split('_', 1)[1]}.jpg"
        files.append((os.path.join(STORE, "google-play", "foldable", play, f"{prefix}_{s}.jpg"),
                      f"google-play/screenshots/foldable/{name}", (w, h)))
        files.append((os.path.join(plain, f"{prefix}_{s}.jpg"), f"google-play/screenshots-plain/foldable/{name}", (w, h)))
    return files


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    out = os.path.abspath(sys.argv[1])
    with open(os.path.join(ROOT, "tool", "store", "captions.json"), encoding="utf-8") as f:
        languages = json.load(f)
    plans = {lang: plan(lang, info) for lang, info in languages.items()}

    problems = []
    for lang, files in plans.items():
        for source, target, size in files:
            if not os.path.isfile(source):
                problems.append(f"{lang}/{target}: missing ({os.path.relpath(source, ROOT)})")
            elif size and image_size(source) != size:
                problems.append(f"{lang}/{target}: is {image_size(source)}, should be {size}")
    if problems:
        sys.exit(f"{len(problems)} problems, nothing written:\n  " + "\n  ".join(problems[:40]))

    if os.path.exists(out) and os.listdir(out) and not os.path.exists(os.path.join(out, MARKER)):
        sys.exit(f"{out} was not made by this script; choose another folder")
    shutil.rmtree(out, ignore_errors=True)
    for lang, files in plans.items():
        for source, target, _ in files:
            path = os.path.join(out, lang, target)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            shutil.copyfile(source, path)
    open(os.path.join(out, MARKER), "w").close()
    print(f"{len(plans)} languages, {len(plans['en'])} files each: {out}")


if __name__ == "__main__":
    main()
