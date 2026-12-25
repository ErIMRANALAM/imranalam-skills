#!/usr/bin/env python3
"""One store-text file per language, built from a fastlane metadata folder.

    python3 metadata_by_language.py <metadata dir> <output dir> [--app "App name"]

<metadata dir> holds android/<locale>/ and/or ios/<locale>/ (section 3 of the
skill). Writes <output dir>/<Language>.txt with every App Store and Google Play
field of that language, ready to copy and paste. Exits non-zero if a field is
missing or over its store limit.
"""
import argparse
import os
import sys

# (file, heading, limit, required). Apple counts keywords in BYTES, the rest in characters.
IOS = [
    ("name.txt", "App name", 30, True),
    ("subtitle.txt", "Subtitle", 30, True),
    ("keywords.txt", "Keywords", 100, True),
    ("promotional_text.txt", "Promotional text", 170, True),
    ("description.txt", "Description", 4000, True),
    ("release_notes.txt", "What's new", 4000, True),
    ("privacy_url.txt", "Privacy policy URL", None, False),
    ("support_url.txt", "Support URL", None, False),
    ("marketing_url.txt", "Marketing URL", None, False),
]
IOS_COMMON = [
    ("primary_category.txt", "Primary category (same for every language)"),
    ("secondary_category.txt", "Secondary category (same for every language)"),
    ("copyright.txt", "Copyright (same for every language)"),
]
PLAY = [
    ("title.txt", "App name", 30, True),
    ("short_description.txt", "Short description", 80, True),
    ("full_description.txt", "Full description", 4000, True),
]
NAMES = {
    "ar": "Arabic", "bn": "Bangla", "ca": "Catalan", "cs": "Czech", "da": "Danish", "de": "German",
    "el": "Greek", "en": "English", "es": "Spanish", "fa": "Persian", "fi": "Finnish", "fil": "Filipino",
    "fr": "French", "gu": "Gujarati", "he": "Hebrew", "hi": "Hindi", "hr": "Croatian", "hu": "Hungarian",
    "id": "Indonesian", "it": "Italian", "ja": "Japanese", "kn": "Kannada", "ko": "Korean",
    "ml": "Malayalam", "mr": "Marathi", "ms": "Malay", "ne": "Nepali", "nl": "Dutch", "no": "Norwegian",
    "or": "Odia", "pa": "Punjabi", "pl": "Polish", "pt": "Portuguese", "ro": "Romanian", "ru": "Russian",
    "sk": "Slovak", "sl": "Slovenian", "sv": "Swedish", "ta": "Tamil", "te": "Telugu", "th": "Thai",
    "tr": "Turkish", "uk": "Ukrainian", "ur": "Urdu", "vi": "Vietnamese",
    "zh-Hans": "Chinese (Simplified)", "zh-Hant": "Chinese (Traditional)",
}
# The two stores spell some languages differently.
ALIASES = {"iw": "he", "nb": "no", "in": "id"}
CHINESE = {"zh-CN": "zh-Hans", "zh-SG": "zh-Hans", "zh-TW": "zh-Hant", "zh-HK": "zh-Hant"}


def language(locale):
    if locale.startswith("zh"):
        return CHINESE.get(locale, locale)
    code = locale.split("-")[0]
    return ALIASES.get(code, code)


def locales(folder, marker):
    """Locale folders only: fastlane also keeps review_information/ and the like here."""
    if not os.path.isdir(folder):
        return []
    return sorted(d for d in os.listdir(folder) if os.path.isfile(os.path.join(folder, d, marker)))


def read(path):
    if not os.path.isfile(path):
        return ""
    with open(path, encoding="utf-8") as f:
        return f.read().strip()


def newest_changelog(folder):
    """The changelog of the highest version code."""
    path = os.path.join(folder, "changelogs")
    codes = [f for f in os.listdir(path) if f[:-4].isdigit() and f.endswith(".txt")] if os.path.isdir(path) else []
    return read(os.path.join(path, max(codes, key=lambda f: int(f[:-4])))) if codes else ""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("metadata")
    ap.add_argument("out")
    ap.add_argument("--app", default="")
    args = ap.parse_args()
    ios, play = os.path.join(args.metadata, "ios"), os.path.join(args.metadata, "android")
    found = {"ios": locales(ios, "description.txt"), "play": locales(play, "full_description.txt")}
    if not found["ios"] and not found["play"]:
        sys.exit(f"no ios/ or android/ locale folders under {args.metadata}")

    # A language with several regional versions in a store gets one file per region.
    split = {language(l) for ls in found.values() for l in ls
             if sum(language(o) == language(l) for o in ls) > 1}
    groups = {}
    for store, ls in found.items():
        for l in ls:
            lang = language(l)
            groups.setdefault((lang, l if lang in split else ""), {})[store] = l

    problems = []
    os.makedirs(args.out, exist_ok=True)
    for (lang, region), where in sorted(groups.items()):
        name = NAMES.get(lang, lang) + (f" ({region})" if region else "")
        bar = "=" * 60
        out = [f"{args.app} store text: {name}".strip(),
               f"App Store language: {where.get('ios', 'none')}   |   Google Play language: {where.get('play', 'none')}",
               "Numbers in brackets are the length and the store's limit; do not paste them."]

        def field(heading, text, limit, required, in_bytes=False):
            if not text:
                if required:
                    problems.append(f"{name}: {heading} is missing")
                out.append(f"\n--- {heading} ---\n(missing: add before submitting)")
                return
            count = ""
            if limit:
                n = len(text.encode("utf-8")) if in_bytes else len(text)
                count = f" [{n}/{limit}{' bytes' if in_bytes else ''}]"
                if n > limit:
                    problems.append(f"{name}: {heading} is {n}, over {limit}{' bytes' if in_bytes else ''}")
            out.append(f"\n--- {heading}{count} ---\n{text}")

        if "ios" in where:
            out.append(f"\n{bar}\nAPP STORE\n{bar}")
            base = os.path.join(ios, where["ios"])
            for file, heading, limit, required in IOS:
                text = read(os.path.join(base, file))
                if text or file != "marketing_url.txt":
                    field(heading, text, limit, required, in_bytes=file == "keywords.txt")
            for file, heading in IOS_COMMON:
                text = read(os.path.join(ios, file))
                if text:
                    field(heading, text, None, False)
        if "play" in where:
            out.append(f"\n{bar}\nGOOGLE PLAY\n{bar}")
            base = os.path.join(play, where["play"])
            for file, heading, limit, required in PLAY:
                field(heading, read(os.path.join(base, file)), limit, required)
            field("Release notes", newest_changelog(base), 500, True)
        with open(os.path.join(args.out, f"{name}.txt"), "w", encoding="utf-8") as f:
            f.write("\n".join(out) + "\n")

    print(f"wrote {len(groups)} language files to {args.out}")
    if problems:
        sys.exit("FIX THESE:\n  " + "\n  ".join(problems))


if __name__ == "__main__":
    main()
