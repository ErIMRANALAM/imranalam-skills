#!/usr/bin/env python3
"""The two all-languages files that Play Console takes in one go.

    python3 play_import.py <metadata dir> <output dir> [--default en-US]

Reads <metadata dir>/android/<locale>/ (section 3 of the skill) and writes:
  play-import.csv         app name, short and full description of every language,
                          for "Import translations with AI" on the store listing
  play-release-notes.txt  <en-US>...</en-US> blocks, to paste whole into the
                          release's "Release notes" box
Writes nothing if a field is missing or over Google's limit. Keep
metadata_by_language.py beside this file: it shares the language names.
"""
import argparse
import csv
import os
import sys

from metadata_by_language import NAMES, PLAY, language, locales, newest_changelog, read


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("metadata")
    ap.add_argument("out")
    ap.add_argument("--default", default="en-US", help="the listing's default language, put first")
    args = ap.parse_args()
    play = os.path.join(args.metadata, "android")
    found = [d for d in os.listdir(play) if os.path.isdir(os.path.join(play, d))] if os.path.isdir(play) else []
    # Any locale folder with text counts, so one missing file is reported instead of dropping the language.
    found = sorted({l for file, *_ in PLAY for l in locales(play, file)} & set(found),
                   key=lambda l: (l != args.default, l))
    if not found:
        sys.exit(f"no android/ locale folders under {args.metadata}")

    problems, rows, notes = [], [], []
    if args.default not in found:
        problems.append(f"{args.default}: the default language has no folder")
    codes = [language(l) for l in found]
    for locale in found:
        base = os.path.join(play, locale)
        code = language(locale)
        name = NAMES.get(code, code) + (f" ({locale})" if codes.count(code) > 1 else "")
        texts = [(heading, read(os.path.join(base, file)), limit) for file, heading, limit, _ in PLAY]
        note = newest_changelog(base)
        for heading, text, limit in texts + [("Release notes", note, 500)]:
            if not text:
                problems.append(f"{locale}: {heading} is missing")
            elif len(text) > limit:
                problems.append(f"{locale}: {heading} is {len(text)}, over {limit}")
        rows.append([locale, name] + [text for _, text, _ in texts])
        notes.append(f"<{locale}>\n{note}\n</{locale}>")
    if problems:
        sys.exit("nothing written:\n  " + "\n  ".join(problems))

    os.makedirs(args.out, exist_ok=True)
    with open(os.path.join(args.out, "play-import.csv"), "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f)
        w.writerow(["Language code", "Language"] + [heading for _, heading, _, _ in PLAY])
        w.writerows(rows)
    with open(os.path.join(args.out, "play-release-notes.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(notes) + "\n")
    print(f"{len(rows)} languages: play-import.csv and play-release-notes.txt in {args.out}")


if __name__ == "__main__":
    main()
