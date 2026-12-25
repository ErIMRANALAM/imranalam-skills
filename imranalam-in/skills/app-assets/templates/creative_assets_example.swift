// EXAMPLE: a full generator that also draws the App Store
// header, universal and search images inside Apple's safe areas. Reuse `Creative`, `creatives`,
// `drawBrand` and `renderCreative`; replace the app name, colours, screens and captions.json.
// Composes the App Store and Google Play images from the raw captures.
//
//   python3 tool/store/listing.py        # writes tool/store/captions.json
//   swiftc -O tool/store/store_assets.swift -o /tmp/store_assets && /tmp/store_assets
//
// Run from the repository root. Inputs:
//   store/raw/<device>/<locale>__<n>_<screen>.png   (tool/store/capture.sh)
//   tool/store/captions.json                        (tool/store/listing.py)
//   assets/icon/app_icon.png
// Outputs (JPEG unless Apple wants PNG, always opaque: App Store Connect rejects alpha channels):
//   store/fastlane/screenshots/<asc-locale>/{iPhone63,iPad13}_<screen>.jpg   framed (iPad13L_: landscape)
//   store/plain/<asc-locale>/{iPhone63,iPad13,iPad13L,DuoCover,DuoCoverL,DuoInner,DuoInnerP,AndroidTablet7,AndroidTablet10}_<screen>.jpg   raw, exact size
//   store/app-store/creative/<asc-locale>/{header_3840x1646.png,universal_5244x2950.png,search_3840x2560.jpg}
//   store/app-store/duo/<asc-locale>/{DuoCover,DuoCoverL,DuoInner,DuoInnerP}_<screen>.jpg               framed
//   store/fastlane/metadata/android/<play-locale>/images/
//       {phoneScreenshots,sevenInchScreenshots,tenInchScreenshots}/<screen>.jpg, featureGraphic.jpg
//   store/fastlane/metadata/android/en-US/images/icon.png
// Then tool/store/language_folders.py sorts all of it into one folder per language.
// CoreText shapes every script (Devanagari, Bengali, Tamil, Telugu, Gujarati, Arabic).
import AppKit
import CoreText
import Foundation

let brandLight = CGColor(srgbRed: 0x1A / 255, green: 0x62 / 255, blue: 0xE3 / 255, alpha: 1)
let brandDeep = CGColor(srgbRed: 0x0A / 255, green: 0x40 / 255, blue: 0xB5 / 255, alpha: 1)
let glow = CGColor(srgbRed: 0x5C / 255, green: 0x9D / 255, blue: 0xFF / 255, alpha: 1)
let screens = ["1_dashboard", "2_history", "3_add", "4_reports", "5_loans", "6_dark"]
let root = FileManager.default.currentDirectoryPath

// ------------------------------------------------------------------ captions

struct LocaleInfo {
  let lang: String, play: String, asc: String, rtl: Bool
  let captions: [(String, String)]
  let tagline: String
}

func loadLocales() -> [LocaleInfo] {
  let data = try! Data(contentsOf: URL(fileURLWithPath: "\(root)/tool/store/captions.json"))
  let json = try! JSONSerialization.jsonObject(with: data) as! [String: [String: Any]]
  let order = ["en", "hi", "bn", "ta", "te", "mr", "gu", "es", "fr", "de", "pt", "ar"]
  return order.map { lang in
    let d = json[lang]!
    let caps = (d["captions"] as! [[String]]).map { ($0[0], $0[1]) }
    return LocaleInfo(lang: lang, play: d["play"] as! String, asc: d["asc"] as! String,
                      rtl: d["rtl"] as! Bool, captions: caps, tagline: d["tagline"] as! String)
  }
}

// ------------------------------------------------------------------ helpers

func loadImage(_ path: String) -> CGImage? {
  guard FileManager.default.fileExists(atPath: path),
        let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
        let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { return nil }
  return img
}

func makeContext(_ w: Int, _ h: Int) -> CGContext {
  let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
  ctx.interpolationQuality = .high
  ctx.setShouldAntialias(true)
  return ctx
}

func ensureDir(_ path: String) {
  try? FileManager.default.createDirectory(
    at: URL(fileURLWithPath: path).deletingLastPathComponent(), withIntermediateDirectories: true)
}

func save(_ img: CGImage, _ path: String, quality: Double = 0.72, png: Bool = false) {
  ensureDir(path)
  let dest = CGImageDestinationCreateWithURL(
    URL(fileURLWithPath: path) as CFURL, (png ? "public.png" : "public.jpeg") as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, img, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
  CGImageDestinationFinalize(dest)
}

func save(_ ctx: CGContext, _ path: String, quality: Double = 0.72) { save(ctx.makeImage()!, path, quality: quality) }

/// The raw capture flattened onto white, same pixel size, no alpha.
func flattened(_ img: CGImage) -> CGImage {
  let ctx = makeContext(img.width, img.height)
  ctx.setFillColor(CGColor(gray: 1, alpha: 1))
  ctx.fill(CGRect(x: 0, y: 0, width: img.width, height: img.height))
  ctx.draw(img, in: CGRect(x: 0, y: 0, width: img.width, height: img.height))
  return ctx.makeImage()!
}

func gradient(_ ctx: CGContext, _ w: CGFloat, _ h: CGFloat) {
  let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                     colors: [brandLight, brandDeep] as CFArray, locations: [0, 1])!
  ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: h), end: CGPoint(x: w, y: 0), options: [])
}

func attrs(size: CGFloat, weight: NSFont.Weight, color: CGColor, rtl: Bool, align: NSTextAlignment)
  -> [NSAttributedString.Key: Any] {
  let para = NSMutableParagraphStyle()
  para.alignment = align
  para.baseWritingDirection = rtl ? .rightToLeft : .leftToRight
  para.lineHeightMultiple = 1.12
  return [.font: NSFont.systemFont(ofSize: size, weight: weight),
          .foregroundColor: NSColor(cgColor: color)!, .paragraphStyle: para]
}

func measure(_ text: String, size: CGFloat, weight: NSFont.Weight, width: CGFloat) -> CGFloat {
  let str = NSAttributedString(string: text, attributes: attrs(size: size, weight: weight,
                                                               color: CGColor(gray: 1, alpha: 1), rtl: false, align: .left))
  let setter = CTFramesetterCreateWithAttributedString(str)
  return ceil(CTFramesetterSuggestFrameSizeWithConstraints(
    setter, CFRange(location: 0, length: 0), nil, CGSize(width: width, height: 10000), nil).height)
}

/// Draws wrapped text with its top at [rect.minY] (top-left origin).
func drawText(_ ctx: CGContext, _ text: String, size: CGFloat, weight: NSFont.Weight, color: CGColor,
              rect: CGRect, canvasHeight: CGFloat, rtl: Bool, align: NSTextAlignment) {
  let str = NSAttributedString(string: text, attributes: attrs(size: size, weight: weight, color: color, rtl: rtl, align: align))
  let setter = CTFramesetterCreateWithAttributedString(str)
  let cgRect = CGRect(x: rect.minX, y: canvasHeight - rect.maxY, width: rect.width, height: rect.height)
  let frame = CTFramesetterCreateFrame(setter, CFRange(location: 0, length: 0), CGPath(rect: cgRect, transform: nil), nil)
  CTFrameDraw(frame, ctx)
}

func roundedPath(_ r: CGRect, _ radius: CGFloat) -> CGPath {
  CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

func topColor(_ img: CGImage) -> CGColor {
  let ctx = makeContext(1, 1)
  ctx.draw(img, in: CGRect(x: 0, y: 1 - CGFloat(img.height), width: CGFloat(img.width), height: CGFloat(img.height)))
  let p = ctx.data!.assumingMemoryBound(to: UInt8.self)
  return CGColor(srgbRed: CGFloat(p[0]) / 255, green: CGFloat(p[1]) / 255, blue: CGFloat(p[2]) / 255, alpha: 1)
}

// ------------------------------------------------------------------ device frame

enum Kind { case phone, tablet }

/// A device's captures and how much blank system area to cut off the top
/// (Flutter's screenshot has no status bar, but keeps the safe-area gap).
struct Source {
  let dir: String
  let kind: Kind
  let cropTop: Int
}

let iphone63 = Source(dir: "iphone63", kind: .phone, cropTop: 165)
let ipad13 = Source(dir: "ipad13", kind: .tablet, cropTop: 40)
let ipad13Landscape = Source(dir: "ipad13_landscape", kind: .tablet, cropTop: 40)
let androidPhone = Source(dir: "android_phone", kind: .phone, cropTop: 60)
let androidTablet10 = Source(dir: "android_tablet10", kind: .tablet, cropTop: 40)
let androidTablet7 = Source(dir: "android_tablet7", kind: .tablet, cropTop: 40)
let duoCover = Source(dir: "duo_cover", kind: .phone, cropTop: 0)
let duoInner = Source(dir: "duo_inner", kind: .tablet, cropTop: 0)
// The same two displays with the device turned: 2034x1398 and 2007x2853.
let duoCoverTurned = Source(dir: "duo_cover_landscape", kind: .tablet, cropTop: 0)
let duoInnerTurned = Source(dir: "duo_inner_portrait", kind: .tablet, cropTop: 0)

func bezel(_ width: CGFloat, _ kind: Kind) -> CGFloat { width * (kind == .phone ? 0.019 : 0.016) }

/// Frame height for a frame of [width] showing a screen of [screen] size in full.
func frameHeight(width: CGFloat, screen: CGSize, kind: Kind) -> CGFloat {
  let b = bezel(width, kind)
  let inner = width - 2 * b
  let top = inner * (kind == .phone ? 0.058 * 0.9 : 0.028 * 0.6)
  return inner * screen.height / screen.width + top + 2 * b
}

func drawDevice(_ ctx: CGContext, shot: CGImage, source: Source, frame: CGRect) {
  let crop = CGRect(x: 0, y: source.cropTop, width: shot.width, height: shot.height - source.cropTop)
  let screen = shot.cropping(to: crop)!
  let phone = source.kind == .phone
  let b = bezel(frame.width, source.kind)
  ctx.saveGState()
  ctx.setShadow(offset: CGSize(width: 0, height: -frame.width * 0.028), blur: frame.width * 0.07,
                color: CGColor(gray: 0, alpha: 0.35))
  ctx.addPath(roundedPath(frame, frame.width * (phone ? 0.075 : 0.04)))
  ctx.setFillColor(CGColor(srgbRed: 0.055, green: 0.06, blue: 0.08, alpha: 1))
  ctx.fillPath()
  ctx.restoreGState()
  let inner = frame.insetBy(dx: b, dy: b)
  let radius = inner.width * (phone ? 0.058 : 0.028)
  ctx.saveGState()
  ctx.addPath(roundedPath(inner, radius))
  ctx.clip()
  ctx.setFillColor(topColor(screen))
  ctx.fill(inner)
  let scale = inner.width / CGFloat(screen.width)
  let h = CGFloat(screen.height) * scale
  let top = phone ? radius * 0.9 : radius * 0.6
  ctx.draw(screen, in: CGRect(x: inner.minX, y: inner.maxY - top - h, width: inner.width, height: h))
  ctx.restoreGState()
}

// ------------------------------------------------------------------ screenshots

/// One captioned screenshot on the brand gradient. Phones may bleed off the
/// bottom a little; tablets are shown in full.
func renderScreenshot(W: CGFloat, H: CGFloat, shot: CGImage, source: Source,
                      headline: String, sub: String, rtl: Bool) -> CGContext {
  let ctx = makeContext(Int(W), Int(H))
  gradient(ctx, W, H)
  let phone = source.kind == .phone
  let s = min(W, H * 0.56) / 1080 * (phone ? 1 : 0.85)
  let margin = 70 * s
  let headSize = 68 * s, subSize = 38 * s, gap = 20 * s
  let headH = measure(headline, size: headSize, weight: .bold, width: W - 2 * margin)
  let subH = measure(sub, size: subSize, weight: .medium, width: W - 2 * margin - 40 * s)
  let band = max(H * (phone ? 0.2 : 0.17), headH + gap + subH + 110 * s)
  let y0 = (band - headH - gap - subH) / 2
  drawText(ctx, headline, size: headSize, weight: .bold, color: CGColor(gray: 1, alpha: 1),
           rect: CGRect(x: margin, y: y0, width: W - 2 * margin, height: headH + 10), canvasHeight: H, rtl: rtl, align: .center)
  drawText(ctx, sub, size: subSize, weight: .medium, color: CGColor(gray: 1, alpha: 0.82),
           rect: CGRect(x: margin + 20 * s, y: y0 + headH + gap, width: W - 2 * margin - 40 * s, height: subH + 10),
           canvasHeight: H, rtl: rtl, align: .center)
  let screen = CGSize(width: shot.width, height: shot.height - source.cropTop)
  var fw = W * (phone ? 0.8 : 0.88)
  let avail = H - band + (phone ? H * 0.08 : -H * 0.03)
  let natural = frameHeight(width: fw, screen: screen, kind: source.kind)
  if natural > avail { fw *= avail / natural }
  let fh = frameHeight(width: fw, screen: screen, kind: source.kind)
  drawDevice(ctx, shot: shot, source: source, frame: CGRect(x: (W - fw) / 2, y: H - band - fh, width: fw, height: fh))
  return ctx
}

// ------------------------------------------------------------------ creative assets

func drawIcon(_ ctx: CGContext, _ icon: CGImage, _ rect: CGRect) {
  ctx.saveGState()
  ctx.setShadow(offset: CGSize(width: 0, height: -rect.width * 0.05), blur: rect.width * 0.14,
                color: CGColor(gray: 0, alpha: 0.3))
  ctx.addPath(roundedPath(rect, rect.width * 0.225))
  ctx.clip()
  ctx.draw(icon, in: rect)
  ctx.restoreGState()
}

/// Draws a device frame of [width] whose top edge is [top] from the canvas top.
func place(_ ctx: CGContext, _ canvasH: CGFloat, _ shot: CGImage, _ source: Source, x: CGFloat, top: CGFloat, width: CGFloat) {
  let fh = frameHeight(width: width, screen: CGSize(width: shot.width, height: shot.height - source.cropTop), kind: source.kind)
  drawDevice(ctx, shot: shot, source: source, frame: CGRect(x: x, y: canvasH - top - fh, width: width, height: fh))
}

/// Apple's creative-asset templates: canvas and art safe area (top-left origin).
/// Only the safe area is sure to survive cropping on every device, so the icon,
/// name and tagline must stay inside it.
/// developer.apple.com/help/app-store-connect/reference/app-information/creative-assets-specifications/
struct Creative { let file: String; let w: CGFloat; let h: CGFloat; let safe: CGRect; let centred: Bool }

let creatives = [
  // The header and universal placements accept PNG only.
  Creative(file: "header_3840x1646.png", w: 3840, h: 1646, safe: CGRect(x: 1097, y: 493, width: 1646, height: 661), centred: true),
  Creative(file: "universal_5244x2950.png", w: 5244, h: 2950, safe: CGRect(x: 1921, y: 660, width: 1402, height: 962), centred: true),
  Creative(file: "search_3840x2560.jpg", w: 3840, h: 2560, safe: CGRect(x: 836, y: 765, width: 2168, height: 1030), centred: false),
]

/// Icon, name and tagline stacked and vertically centred in [box], as large as fits.
func drawBrand(_ ctx: CGContext, _ canvasH: CGFloat, loc: LocaleInfo, icon: CGImage, box: CGRect, align: NSTextAlignment) {
  var u: CGFloat = 1.6
  func tagH() -> CGFloat { measure(loc.tagline, size: 84 * u, weight: .medium, width: box.width) }
  func nameH() -> CGFloat { measure("YourApp", size: 190 * u, weight: .heavy, width: 100000) }
  func nameW() -> CGFloat {
    NSAttributedString(string: "YourApp", attributes: [.font: NSFont.systemFont(ofSize: 190 * u, weight: .heavy)]).size().width
  }
  func total() -> CGFloat { (260 + 36 + 16) * u + nameH() + tagH() }
  while (total() > box.height || nameW() > box.width) && u > 0.3 { u -= 0.02 }
  let ico = 260 * u
  var y = box.minY + (box.height - total()) / 2
  let icoX = align == .center ? box.midX - ico / 2 : (align == .right ? box.maxX - ico : box.minX)
  drawIcon(ctx, icon, CGRect(x: icoX, y: canvasH - y - ico, width: ico, height: ico))
  y += ico + 36 * u
  drawText(ctx, "YourApp", size: 190 * u, weight: .heavy, color: CGColor(gray: 1, alpha: 1),
           rect: CGRect(x: box.minX, y: y, width: box.width, height: nameH() + 10), canvasHeight: canvasH, rtl: false, align: align)
  y += nameH() + 16 * u
  drawText(ctx, loc.tagline, size: 84 * u, weight: .medium, color: CGColor(gray: 1, alpha: 0.9),
           rect: CGRect(x: box.minX, y: y, width: box.width, height: tagH() + 10), canvasHeight: canvasH, rtl: loc.rtl, align: align)
}

/// App Store creative asset. The centred ones flank the brand with a phone and a
/// tablet; search results put the brand beside a phone, both in the safe area.
func renderCreative(_ c: Creative, loc: LocaleInfo, icon: CGImage) -> CGContext {
  let (W, H, safe, rtl) = (c.w, c.h, c.safe, loc.rtl)
  let ctx = makeContext(Int(W), Int(H))
  gradient(ctx, W, H)
  ctx.setFillColor(glow.copy(alpha: 0.16)!)
  ctx.fillEllipse(in: CGRect(x: rtl ? W * 0.5 - H * 1.3 : W * 0.5, y: -H * 0.4, width: H * 1.3, height: H * 1.3))
  let phone = raw(iphone63, loc.lang, screens[0])
  let reports = raw(iphone63, loc.lang, screens[3])
  let tablet = raw(ipad13, loc.lang, screens[0])
  /// Mirrors a left edge for right-to-left languages.
  func x(_ left: CGFloat, _ width: CGFloat) -> CGFloat { rtl ? W - left - width : left }

  if c.centred {
    let side = safe.minX  // free width on each side of the safe area
    if let p = reports {
      let w = side * 0.6
      place(ctx, H, p, iphone63, x: x((side - w) / 2, w), top: H * 0.17, width: w)
    }
    if let t = tablet {
      let w = side * 0.84
      place(ctx, H, t, ipad13, x: x(W - side + (side - w) / 2, w), top: H * 0.17, width: w)
    }
    drawBrand(ctx, H, loc: loc, icon: icon, box: safe.insetBy(dx: safe.width * 0.02, dy: safe.height * 0.03), align: .center)
  } else {
    let pw = safe.width * 0.4
    let px = safe.maxX - pw
    if let r = reports { place(ctx, H, r, iphone63, x: x(px + pw * 0.72, pw * 0.88), top: H * 0.24, width: pw * 0.88) }
    if let p = phone { place(ctx, H, p, iphone63, x: x(px, pw), top: H * 0.14, width: pw) }
    let w = safe.width - pw - 140
    drawBrand(ctx, H, loc: loc, icon: icon, box: CGRect(x: x(safe.minX + 30, w), y: safe.minY, width: w, height: safe.height),
              align: rtl ? .right : .left)
  }
  return ctx
}

// ------------------------------------------------------------------ Play feature graphic

func renderFeature(loc: LocaleInfo, icon: CGImage, phone: CGImage?) -> CGContext {
  let (W, H): (CGFloat, CGFloat) = (1024, 500)
  let ctx = makeContext(Int(W), Int(H))
  gradient(ctx, W, H)
  let rtl = loc.rtl
  ctx.setFillColor(glow.copy(alpha: 0.18)!)
  ctx.fillEllipse(in: CGRect(x: rtl ? -200 : 620, y: -140, width: 560, height: 560))
  if let p = phone {
    drawDevice(ctx, shot: p, source: iphone63, frame: CGRect(x: rtl ? 70 : 690, y: -250, width: 290, height: 640))
  }
  let textX: CGFloat = rtl ? 400 : 70, textW: CGFloat = 560
  let icoRect = CGRect(x: rtl ? textX + textW - 150 : textX, y: H - 110 - 150, width: 150, height: 150)
  drawIcon(ctx, icon, icoRect)
  let align: NSTextAlignment = rtl ? .right : .left
  drawText(ctx, "YourApp", size: 72, weight: .heavy, color: CGColor(gray: 1, alpha: 1),
           rect: CGRect(x: textX, y: 280, width: textW, height: 100), canvasHeight: H, rtl: false, align: align)
  drawText(ctx, loc.tagline, size: 29, weight: .medium, color: CGColor(gray: 1, alpha: 0.9),
           rect: CGRect(x: textX, y: 375, width: textW, height: 100), canvasHeight: H, rtl: rtl, align: align)
  return ctx
}

// ------------------------------------------------------------------ run

/// `store_assets [creative] [lang ...]`: `creative` redraws only the App Store header, universal
/// and search images; naming languages lets several runs share the work.
let creativeOnly = CommandLine.arguments.contains("creative")
let onlyLangs = Set(CommandLine.arguments.dropFirst().filter { $0 != "creative" })
let locales = loadLocales().filter { onlyLangs.isEmpty || onlyLangs.contains($0.lang) }
let icon = loadImage("\(root)/assets/icon/app_icon.png")!

func raw(_ src: Source, _ lang: String, _ screen: String) -> CGImage? {
  loadImage("\(root)/store/raw/\(src.dir)/\(lang)__\(screen).png")
}

let fl = "\(root)/store/fastlane"
let app = "\(root)/store/app-store"

// Play icon: 512x512 PNG.
do {
  let ctx = makeContext(512, 512)
  ctx.draw(icon, in: CGRect(x: 0, y: 0, width: 512, height: 512))
  save(ctx.makeImage()!, "\(fl)/metadata/android/en-US/images/icon.png", png: true)
}

/// (source, canvas size, output path for a locale+screen)
struct Job { let src: Source; let w: CGFloat; let h: CGFloat; let path: (LocaleInfo, String) -> String }

func landscape(_ src: Source, _ lang: String) -> Bool {
  if let i = raw(src, lang, screens[0]) { return i.width > i.height }
  return false
}

var jobs: [Job] = [
  Job(src: iphone63, w: 1206, h: 2622, path: { "\(fl)/screenshots/\($0.asc)/iPhone63_\($1).jpg" }),
  Job(src: ipad13, w: 2064, h: 2752, path: { "\(fl)/screenshots/\($0.asc)/iPad13_\($1).jpg" }),
  Job(src: ipad13Landscape, w: 2752, h: 2064, path: { "\(fl)/screenshots/\($0.asc)/iPad13L_\($1).jpg" }),
  Job(src: androidPhone, w: 1080, h: 1920, path: { "\(fl)/metadata/android/\($0.play)/images/phoneScreenshots/\($1).jpg" }),
]
// Android tablets are captured in the emulator's own orientation.
let tabletLandscape10 = landscape(androidTablet10, "en")
let tabletLandscape7 = landscape(androidTablet7, "en")
jobs.append(Job(src: androidTablet10, w: tabletLandscape10 ? 2560 : 1600, h: tabletLandscape10 ? 1600 : 2560,
                path: { "\(fl)/metadata/android/\($0.play)/images/tenInchScreenshots/\($1).jpg" }))
jobs.append(Job(src: androidTablet7, w: tabletLandscape7 ? 1920 : 1200, h: tabletLandscape7 ? 1200 : 1920,
                path: { "\(fl)/metadata/android/\($0.play)/images/sevenInchScreenshots/\($1).jpg" }))

for loc in locales {
  for job in creativeOnly ? [] : jobs {
    for (i, screen) in screens.enumerated() {
      guard let shot = raw(job.src, loc.lang, screen) else { continue }
      let ctx = renderScreenshot(W: job.w, H: job.h, shot: shot, source: job.src,
                                 headline: loc.captions[i].0, sub: loc.captions[i].1, rtl: loc.rtl)
      save(ctx, job.path(loc, screen))
    }
  }
  // Creative assets and the Play feature graphic.
  let phone = raw(iphone63, loc.lang, screens[0])
  for c in creatives {
    let png = c.file.hasSuffix(".png")
    save(renderCreative(c, loc: loc, icon: icon).makeImage()!, "\(app)/creative/\(loc.asc)/\(c.file)", quality: 0.8, png: png)
  }
  if creativeOnly { print("✓ \(loc.lang)"); continue }
  save(renderFeature(loc: loc, icon: icon, phone: phone), "\(fl)/metadata/android/\(loc.play)/images/featureGraphic.jpg", quality: 0.9)
  print("✓ \(loc.lang)")
}

if creativeOnly { print("done"); exit(0) }

// Plain (uncaptioned, exact size) sets, and the iPhone Duo (cover and inner display),
// which fastlane does not know, so it is uploaded by hand.
let plain = [(iphone63, "iPhone63"), (ipad13, "iPad13"), (ipad13Landscape, "iPad13L"),
             (duoCover, "DuoCover"), (duoCoverTurned, "DuoCoverL"), (duoInner, "DuoInner"), (duoInnerTurned, "DuoInnerP"),
             (androidTablet7, "AndroidTablet7"), (androidTablet10, "AndroidTablet10")]
for loc in locales {
  for (i, screen) in screens.enumerated() {
    for (src, prefix) in plain {
      if let shot = raw(src, loc.lang, screen) { save(flattened(shot), "\(root)/store/plain/\(loc.asc)/\(prefix)_\(screen).jpg", quality: 0.85) }
    }
    for (src, prefix) in [(duoCover, "DuoCover"), (duoCoverTurned, "DuoCoverL"), (duoInner, "DuoInner"), (duoInnerTurned, "DuoInnerP")] {
      guard let shot = raw(src, loc.lang, screen) else { continue }
      let ctx = renderScreenshot(W: CGFloat(shot.width), H: CGFloat(shot.height), shot: shot, source: src,
                                 headline: loc.captions[i].0, sub: loc.captions[i].1, rtl: loc.rtl)
      save(ctx, "\(app)/duo/\(loc.asc)/\(prefix)_\(screen).jpg")
    }
  }
}
print("done")
