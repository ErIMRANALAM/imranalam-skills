#!/usr/bin/env python3
"""Draws an app promo carousel (1080x1350 JPEGs) from a promo.json and the app's real screenshots.

    python3 carousel.py <promo.json> <output dir>
    python3 carousel.py --grid <screenshot.png> [more ...] <output dir>   # pixel rulers, to pick crop boxes

Writes <slug>-01.jpg ... and preview-all-slides.png. Image paths in promo.json are relative to that
file. If a check fails it prints the problems, writes only the preview and exits 1: text or a crop
running into the footer, a feature number missing or used twice, a crop outside its picture,
a blurry crop, weak contrast, more than 10 slides. See example_promo.json for every slide type.
"""
import concurrent.futures as cf
import html
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFont

W, H, PAD, FOOT = 1080, 1350, 84, 78
INNER = W - 2 * PAD
BADGES = {"play": ("google-play-badge", "https://play.google.com/intl/en_us/badges/"),
          "apple": ("app-store-badge", "https://developer.apple.com/app-store/marketing/guidelines/")}
ASSETS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
FONTS = os.path.join(ASSETS, "fonts")


def url(path):
    return pathlib.Path(path).resolve().as_uri()


def find_chrome():
    """Chrome, Edge or Chromium on macOS, Windows or Linux; set CHROME to use another one."""
    home, env = pathlib.Path.home(), os.environ
    places = [env.get("CHROME", ""), "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
              "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge", "/Applications/Chromium.app/Contents/MacOS/Chromium"]
    for base in (env.get("PROGRAMFILES"), env.get("PROGRAMFILES(X86)"), env.get("LOCALAPPDATA")):
        if base:
            places += [rf"{base}\Google\Chrome\Application\chrome.exe", rf"{base}\Microsoft\Edge\Application\msedge.exe"]
    places += [shutil.which(n) or "" for n in ("google-chrome", "google-chrome-stable", "chromium", "chromium-browser", "microsoft-edge")]
    for root in (env.get("PLAYWRIGHT_BROWSERS_PATH"), "/opt/pw-browsers", home / ".cache/ms-playwright", home / "Library/Caches/ms-playwright", home / "AppData/Local/ms-playwright"):
        if root and os.path.isdir(root):
            places += sorted(str(p) for pat in ("chromium-*/chrome-linux*/chrome", "chromium-*/chrome-win*/chrome.exe", "chromium-*/chrome-mac*/*.app/Contents/MacOS/*") for p in pathlib.Path(root).glob(pat))
    for p in places:
        if p and os.path.isfile(p):
            return p
    sys.exit("No Chrome, Edge or Chromium found. Install one, or run: python3 -m pip install playwright && python3 -m playwright install chromium")


CSS = f"""
@font-face{{font-family:PromoHead;src:url("{url(os.path.join(FONTS, 'BricolageGrotesque-Bold.ttf'))}");font-weight:700}}
@font-face{{font-family:PromoText;src:url("{url(os.path.join(FONTS, 'InstrumentSans.ttf'))}");font-weight:400 700}}
""" + """
*{box-sizing:border-box;margin:0;padding:0}
body{width:1080px;height:1350px;overflow:hidden;font-family:PromoText,system-ui,sans-serif;-webkit-font-smoothing:antialiased}
.s{position:absolute;inset:0;overflow:hidden;padding:84px 84px 78px;display:flex;flex-direction:column;align-items:flex-start}
.s>*{flex:none}
.top{width:100%;display:flex;align-items:center;justify-content:space-between;font-size:32px;font-weight:600;height:60px}
.top b{display:flex;align-items:center;gap:18px;font-weight:600}
.top img{width:60px;height:60px;border-radius:14px;box-shadow:0 0 0 2px rgba(255,255,255,.35)}
h1,h2{font-family:PromoHead,system-ui,sans-serif;font-weight:700;letter-spacing:-.025em;line-height:1;text-wrap:balance}
h1{font-size:112px;margin-top:62px}
h2{font-size:78px}
p{font-size:41px;line-height:1.32;font-weight:500;margin-top:30px;text-wrap:pretty}
.mid{margin-top:auto;margin-bottom:auto;padding-top:36px}
.w{position:relative;overflow:hidden;background-repeat:no-repeat}
.r{display:grid;grid-template-columns:120px 1fr;padding:38px 0;border-top:2px solid var(--line)}
.r i,.r strong{font-style:normal;font-family:PromoHead,system-ui,sans-serif;font-weight:700;font-size:62px;line-height:1;letter-spacing:-.02em}
.r strong{display:block}
.r em{font-style:normal;font-size:39px;font-weight:500;display:block;margin-top:14px}
.foot{position:absolute;left:0;right:0;bottom:0;height:78px;padding:0 84px;display:flex;align-items:center;justify-content:space-between;font-size:25px;font-weight:500}
"""
# Everything marked data-c must end above the footer and inside the right edge.
CHECK = """<script>document.fonts.ready.then(()=>{const p=[];document.querySelectorAll('[data-c]').forEach(e=>{
const r=e.getBoundingClientRect(),n=e.dataset.c;if(r.bottom>1350-78-8)p.push(n+' runs '+Math.round(r.bottom-1264)+'px into the footer');
if(e.scrollWidth>e.clientWidth+2||r.right>1080-60)p.push(n+' is too wide')});document.body.dataset.problems=JSON.stringify(p)})</script>"""


def luminance(c):
    v = [int(c.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    v = [x / 12.92 if x <= .03928 else ((x + .055) / 1.055) ** 2.4 for x in v]
    return .2126 * v[0] + .7152 * v[1] + .0722 * v[2]


def contrast(a, b):
    x, y = sorted((luminance(a), luminance(b)), reverse=True)
    return (x + .05) / (y + .05)


class Deck:
    def __init__(self, path):
        self.dir = os.path.dirname(os.path.abspath(path))
        with open(path, encoding="utf-8") as f:
            self.d = json.load(f)
        self.problems, self.sizes = [], {}

    def file(self, p):
        return os.path.normpath(os.path.join(self.dir, os.path.expanduser(p)))

    def crop(self, c, where, default_width=INNER, style=""):
        """One piece of a screenshot: box = [left, top, right, bottom] in the picture's own pixels."""
        path = self.file(self.d["images"][c["img"]])
        if path not in self.sizes:
            with Image.open(path) as im:
                self.sizes[path] = im.size
        iw, ih = self.sizes[path]
        x0, y0, x1, y1 = c.get("box") or (0, 0, iw, ih)
        if not (0 <= x0 < x1 <= iw and 0 <= y0 < y1 <= ih):
            self.problems.append(f"{where}: box {[x0, y0, x1, y1]} is outside {c['img']} ({iw}x{ih})")
        width = c.get("width", default_width)
        k = width / (x1 - x0)
        if k > 1.35:
            self.problems.append(f"{where}: {c['img']} is enlarged {k:.2f}x and will look blurry; use a bigger capture or a wider box")
        r = c.get("radius", 40)
        radius = f"{r}px {r}px 0 0" if c.get("bleed") and not c.get("frame") else f"{r}px"
        frame = "box-shadow:0 0 0 18px #0B0D12;" if c.get("frame") else ""
        mark = "" if c.get("bleed") else f' data-c="{html.escape(c["img"])} crop"'
        center = "align-self:center;" if width < INNER else ""
        return (f'<div class="w"{mark} style="width:{width}px;height:{(y1 - y0) * k:.1f}px;border-radius:{radius};'
                f'background-image:url(\'{url(path)}\');background-size:{iw * k:.2f}px {ih * k:.2f}px;'
                f'background-position:{-x0 * k:.2f}px {-y0 * k:.2f}px;{center}{frame}{style}"></div>')

    def badge(self, store, width=440):
        name, page = BADGES[store]
        for path in (os.path.join(d, name + ext) for d in (self.dir, ASSETS) for ext in (".svg", ".png")):
            if os.path.isfile(path):
                break
        else:
            sys.exit(f"Missing the official store badge: save {name}.svg or .png next to promo.json (from {page})")
        if path.endswith(".svg"):
            return f'<img src="{url(path)}" style="width:{width}px">'
        with Image.open(path) as im:  # Google's PNG has an empty border: line up what is visible
            (w, h), box = im.size, im.convert("RGBA").getchannel("A").getbbox()
        k = width / (box[2] - box[0])
        return (f'<div style="width:{width}px;height:{(box[3] - box[1]) * k:.1f}px;background:url(\'{url(path)}\') no-repeat '
                f'{-box[0] * k:.1f}px {-box[1] * k:.1f}px/{w * k:.1f}px {h * k:.1f}px"></div>')

    def top(self, s):
        count = f"{s['count']} of {self.d['features']}" if s.get("count") else ""
        return f'<div class=top><b><img src="{url(self.file(self.d["icon"]))}">{html.escape(self.d["app"])}</b><span>{count}</span></div>'

    def foot(self, bg, fg):
        a, b = (html.escape(x) for x in self.d["footer"])
        return f'<div class=foot style="background:{bg};color:{fg}"><span>{a}</span><span>{b}</span></div>'

    def head(self, s, size=112):
        muted = s.get("muted", s["fg"])
        t = f'<h1 data-c=title style="font-size:{s.get("size", size)}px">{html.escape(s["title"])}</h1>'
        return t + (f'<p data-c=text style="color:{muted}">{html.escape(s["text"])}</p>' if s.get("text") else "")

    def wrap(self, s, body, top=True):
        return (f'<div class=s style="background:{s["bg"]};color:{s["fg"]};--line:{s.get("line", s["fg"] + "33")}">'
                f'{self.top(s) if top else ""}{body}{self.foot(s["bg"], s["fg"])}</div>')

    def slide(self, n, s):
        where, kind = f"slide {n}", s["type"]
        for c in {s["fg"], s.get("muted", s["fg"])}:
            if contrast(c, s["bg"]) < 4.5:
                self.problems.append(f"{where}: {c} on {s['bg']} is hard to read ({contrast(c, s['bg']):.1f}:1, needs 4.5)")
        if kind in ("cover", "feature"):
            crops = s.get("crops", [])
            if any(c.get("bleed") for c in crops):
                body = "".join(self.crop(c, where, style=f"margin-top:{c.get('margin', 48)}px;") for c in crops)
            else:
                gap = s.get("gap", 18)
                body = f'<div class=mid style="display:flex;flex-direction:column;gap:{gap}px;width:100%">' + "".join(self.crop(c, where) for c in crops) + "</div>"
            return self.wrap(s, self.head(s, 124 if kind == "cover" else 112) + body)
        if kind == "pair":
            parts = "".join(f'<div style="width:100%"><h2 data-c=title>{html.escape(p["title"])}</h2>{self.crop(p["crop"], where, style="margin-top:32px;")}</div>' for p in s["parts"])
            return self.wrap(s, f'<div style="flex:1;width:100%;display:flex;flex-direction:column;justify-content:space-evenly">{parts}</div>')
        if kind == "list":
            muted = s.get("muted", s["fg"])
            rows = "".join(f'<div class=r><i style="color:{s.get("accent", muted)}">{html.escape(a)}</i><div><strong>{html.escape(b)}</strong><em style="color:{muted}">{html.escape(c)}</em></div></div>' for a, b, c in s["rows"])
            return self.wrap(s, self.head(s, 104) + f'<div class=mid data-c=list style="width:100%;border-bottom:2px solid var(--line)">{rows}</div>')
        if kind == "split":  # the same screen in light and dark, changing over in the middle
            right = {**s, **s["right"]}
            if contrast(right["fg"], right["bg"]) < 4.5:
                self.problems.append(f"{where}: the right half's text is hard to read")
            half = lambda x: self.wrap(x, self.head(x) + self.crop(x["crop"], where, 820, "margin-top:52px;box-shadow:0 0 0 3px rgba(128,140,170,.35);"))
            return half(s) + f'<div style="position:absolute;inset:0;clip-path:inset(0 0 0 540px)">{half(right)}</div>'
        if kind == "cta":
            stores = s.get("stores", ["play", "apple"])
            badges = "".join(self.badge(b) for b in stores)
            note = f'<p style="font-size:36px;color:{s.get("muted", s["fg"])};margin-top:52px">{html.escape(s["note"])}</p>' if s.get("note") else ""
            return self.wrap(s, f'<img src="{url(self.file(self.d["icon"]))}" style="width:230px;height:230px;border-radius:52px;box-shadow:0 0 0 4px rgba(255,255,255,.3);margin-top:56px">'
                             + self.head(s, 132) + f'<div data-c=badges style="display:flex;gap:32px;margin-top:80px">{badges}</div>{note}', top=False)
        raise SystemExit(f"{where}: unknown type {kind}")

    def check_numbers(self):
        used = []
        for s in self.d["slides"]:
            a = [int(x) for x in re.findall(r"\d+", s.get("count", ""))]
            used += range(a[0], a[-1] + 1) if a else []
        if used != list(range(1, self.d["features"] + 1)):
            self.problems.append(f"feature numbers are {used}, should be 1 to {self.d['features']} in order")
        if not 2 <= len(self.d["slides"]) <= 10:
            self.problems.append(f"{len(self.d['slides'])} slides; Instagram's API takes 2 to 10")


def chrome(tmp, n, *args):
    root = ["--no-sandbox"] if hasattr(os, "geteuid") and os.geteuid() == 0 else []
    return subprocess.run([chrome.path, *root, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                           f"--user-data-dir={tmp}/profile{n}", f"--window-size={W},{H}", "--virtual-time-budget=3000", *args, url(f"{tmp}/{n}.html")],
                          capture_output=True, text=True, encoding="utf-8", timeout=60).stdout


def grid(paths, out):
    os.makedirs(out, exist_ok=True)
    for p in paths:
        im = Image.open(p).convert("RGB")
        k = 1200 / max(im.size)
        w, h = im.size
        im = im.resize((round(w * k), round(h * k)))
        d, font = ImageDraw.Draw(im), ImageFont.load_default(15)
        for v in range(0, max(w, h), 100):
            line = "#FF00AA" if v % 500 == 0 else "#FF9AD8"
            if v < w:
                d.line([(v * k, 0), (v * k, im.height)], fill=line)
                if v % 200 == 0:
                    d.text((v * k + 2, 2), str(v), fill="#D0007F", font=font, stroke_width=2, stroke_fill="white")
            if v < h:
                d.line([(0, v * k), (im.width, v * k)], fill=line)
                d.text((2, v * k + 1), str(v), fill="#D0007F", font=font, stroke_width=2, stroke_fill="white")
        im.save(os.path.join(out, "grid-" + os.path.splitext(os.path.basename(p))[0] + ".png"))
    print(f"{len(paths)} grids: {out}")


def main():
    if len(sys.argv) > 3 and sys.argv[1] == "--grid":
        return grid(sys.argv[2:-1], sys.argv[-1])
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    deck, out = Deck(sys.argv[1]), os.path.abspath(sys.argv[2])
    slides = deck.d["slides"]
    chrome.path = find_chrome()
    deck.check_numbers()
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
        for n, s in enumerate(slides, 1):
            with open(f"{tmp}/{n}.html", "w", encoding="utf-8") as f:
                f.write(f"<!doctype html><meta charset=utf8><style>{CSS}</style><body>{deck.slide(n, s)}{CHECK}")

        def render(n):
            chrome(tmp, n, f"--screenshot={tmp}/{n}.png")
            m = re.search(r'data-problems="([^"]*)"', chrome(tmp, n, "--dump-dom"))
            return [f"slide {n}: {p}" for p in json.loads(html.unescape(m.group(1)))] if m else [f"slide {n}: the layout check did not run"]
        with cf.ThreadPoolExecutor(4) as pool:
            for found in pool.map(render, range(1, len(slides) + 1)):
                deck.problems += dict.fromkeys(found)
        pics = [Image.open(f"{tmp}/{n}.png").convert("RGB") for n in range(1, len(slides) + 1)]
        os.makedirs(out, exist_ok=True)
        cols = min(5, len(pics))
        sheet = Image.new("RGB", (cols * 550 - 10, -(-len(pics) // cols) * 685 - 10), "#888")
        for i, p in enumerate(pics):
            sheet.paste(p.resize((540, 675)), (i % cols * 550, i // cols * 685))
        sheet.save(f"{out}/preview-all-slides.png")
        if deck.problems:
            sys.exit(f"{len(deck.problems)} problems, only the preview was written:\n  " + "\n  ".join(deck.problems))
        for i, p in enumerate(pics, 1):
            p.save(f"{out}/{deck.d['slug']}-{i:02}.jpg", quality=93, subsampling=0)
    print(f"{len(pics)} slides, {deck.d['features']} features: {out}")


if __name__ == "__main__":
    main()
