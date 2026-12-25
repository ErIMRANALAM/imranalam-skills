// Generates App Store and Google Play screenshots and the Play feature
// graphic from raw simulator captures.
//
//   swift tool/store_assets.swift
//
// NOTE: captures must be taken per language, with the app switched to that
// language through its own language setting (not only captioned). Adapt the
// loader below to read store/raw/<locale>/<device>/ per locale, for every app
// language, and fail if a locale's folder is missing.
// Inputs:  store/screens/iphone/<screen>.png (iPhone 6.3", 1206×2622)
//          store/screens/ipad/<screen>.png   (iPad 13" portrait, 2064×2752)
//          assets/branding/icon.png
//          Capture with a clean status bar:
//          xcrun simctl status_bar booted override --time 9:41 --batteryState charged --batteryLevel 100
// Outputs, with captions per locale:
//   fastlane/screenshots/ios/<asc-locale>/{iPhone63,iPad13}_<screen>.jpg
//   fastlane/metadata/android/<locale>/images/{phone,sevenInch,tenInch}Screenshots/<screen>.jpg
//     (1080×1920, 1200×1920, 1600×2560) and featureGraphic.jpg (1024×500)
// Status bars and home indicators are cropped off, so the same captures
// serve both stores. CoreText shapes every script (Devanagari, Arabic, CJK).
import AppKit
import CoreText
import Foundation

let indigoLight = CGColor(srgbRed: 0x63 / 255, green: 0x66 / 255, blue: 0xF1 / 255, alpha: 1)
let indigoDeep = CGColor(srgbRed: 0x43 / 255, green: 0x38 / 255, blue: 0xCA / 255, alpha: 1)
let amber = CGColor(srgbRed: 0xF5 / 255, green: 0x9E / 255, blue: 0x0B / 255, alpha: 1)

let screens = ["1_home", "2_text", "3_search", "4_crop", "5_viewer", "6_settings"]

/// (headline, subline) per screen, per locale (Play locale names).
let captions: [String: [(String, String)]] = [
  "en-US": [
    ("Every document, every language", "Scan, organize and find anything"),
    ("Reads text in 29 languages", "Edit, copy or share it, right-to-left included"),
    ("Search inside your scans", "Find the words, not just file names"),
    ("Crop & straighten", "Drag the corners, get a flat page"),
    ("Crisp, clean pages", "Enhance, black & white and more"),
    ("Private by design", "App lock and optional backup to your own Google Drive"),
  ],
  "es-ES": [
    ("Cada documento, cada idioma", "Escanea, organiza y encuentra todo"),
    ("Lee texto en 29 idiomas", "Edítalo, cópialo o compártelo, también de derecha a izquierda"),
    ("Busca dentro de tus escaneos", "Encuentra palabras, no solo nombres"),
    ("Recorta y endereza", "Arrastra las esquinas y la página queda recta"),
    ("Páginas nítidas y limpias", "Mejorar, blanco y negro y más"),
    ("Privado por diseño", "Bloqueo de la app y copia opcional en tu propio Google Drive"),
  ],
  "hi-IN": [
    ("हर दस्तावेज़, हर भाषा", "स्कैन करें, व्यवस्थित करें, कुछ भी खोजें"),
    ("29 भाषाओं में टेक्स्ट पढ़ें", "टेक्स्ट बदलें, कॉपी करें या शेयर करें"),
    ("स्कैन के अंदर खोजें", "शब्द ढूंढें, सिर्फ़ फ़ाइल नाम नहीं"),
    ("काटें और सीधा करें", "कोने खींचें, पेज बिल्कुल सीधा"),
    ("साफ़, स्पष्ट पेज", "बेहतर करें, श्वेत-श्याम और अधिक"),
    ("निजता सबसे पहले", "ऐप लॉक, और अपने Google Drive पर वैकल्पिक बैकअप"),
  ],
  "ar": [
    ("كل مستند، بكل لغة", "امسح ونظّم واعثر على أي شيء"),
    ("يقرأ النصوص بـ 29 لغة", "عدّل النص وانسخه وشاركه، بما فيه العربية"),
    ("ابحث داخل مستنداتك", "اعثر على الكلمات، لا أسماء الملفات فقط"),
    ("قصّ وتقويم", "اسحب الزوايا لتحصل على صفحة مستوية"),
    ("صفحات واضحة ونقية", "تحسين، أبيض وأسود والمزيد"),
    ("الخصوصية أولًا", "قفل التطبيق ونسخ احتياطي اختياري إلى Google Drive الخاص بك"),
  ],
  "ur": [
    ("ہر دستاویز، ہر زبان", "اسکین کریں، ترتیب دیں، کچھ بھی تلاش کریں"),
    ("29 زبانوں میں متن پڑھیں", "متن میں ترمیم کریں، کاپی یا شیئر کریں"),
    ("اسکین کے اندر تلاش کریں", "الفاظ تلاش کریں، صرف فائل کے نام نہیں"),
    ("کراپ کریں اور سیدھا کریں", "کونے کھینچیں، صفحہ بالکل سیدھا"),
    ("صاف اور واضح صفحات", "بہتر بنائیں، سیاہ و سفید اور مزید"),
    ("رازداری پہلے", "ایپ لاک، اور اپنی Google Drive پر اختیاری بیک اپ"),
  ],
]

/// App Store Connect locale for each caption locale. Urdu has no App Store
/// localization, so it only gets Play assets.
let appStoreLocale: [String: String] = ["en-US": "en-US", "es-ES": "es-ES", "hi-IN": "hi", "ar": "ar-SA"]


let featureTagline: [String: String] = [
  "en-US": "Scan · Read · Search, in any language",
  "es-ES": "Escanea · Lee · Busca, en cualquier idioma",
  "hi-IN": "स्कैन करें · पढ़ें · खोजें, किसी भी भाषा में",
  "ar": "امسح · اقرأ · ابحث، بأي لغة",
  "ur": "اسکین · پڑھیں · تلاش، کسی بھی زبان میں",
]

let rtlLocales: Set = ["ar", "ur"]

// ------------------------------------------------------------------ helpers

func loadImage(_ path: String) -> CGImage {
  guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
        let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
    fatalError("Cannot read \(path)")
  }
  return img
}

func makeContext(_ w: Int, _ h: Int) -> CGContext {
  let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  ctx.interpolationQuality = .high
  ctx.setShouldAntialias(true)
  return ctx
}

/// Writes JPEG (no alpha channel, which App Store Connect rejects, and far
/// smaller than PNG for these gradients and photos).
func save(_ ctx: CGContext, _ path: String) {
  let url = URL(fileURLWithPath: path)
  try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
  let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.jpeg" as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, ctx.makeImage()!, [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary)
  CGImageDestinationFinalize(dest)
}

func gradient(_ ctx: CGContext, _ w: CGFloat, _ h: CGFloat) {
  let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [indigoLight, indigoDeep] as CFArray, locations: [0, 1])!
  // CoreGraphics' origin is bottom-left: top-left → bottom-right diagonal.
  ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: h), end: CGPoint(x: w, y: 0), options: [])
}

/// Draws wrapped text in [rect] (top-left origin semantics via flipped y) and
/// returns the height it used, so the next block can follow it.
@discardableResult
func drawText(_ ctx: CGContext, _ text: String, size: CGFloat, weight: NSFont.Weight, color: CGColor,
              rect: CGRect, canvasHeight: CGFloat, rtl: Bool, align: NSTextAlignment) -> CGFloat {
  let para = NSMutableParagraphStyle()
  para.alignment = align
  para.baseWritingDirection = rtl ? .rightToLeft : .leftToRight
  para.lineHeightMultiple = 1.08
  let attrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: size, weight: weight),
    .foregroundColor: NSColor(cgColor: color)!,
    .paragraphStyle: para,
  ]
  let str = NSAttributedString(string: text, attributes: attrs)
  let setter = CTFramesetterCreateWithAttributedString(str)
  let used = CTFramesetterSuggestFrameSizeWithConstraints(
    setter, CFRange(location: 0, length: 0), nil, CGSize(width: rect.width, height: rect.height), nil).height
  let cgRect = CGRect(x: rect.minX, y: canvasHeight - rect.maxY, width: rect.width, height: rect.height)
  let frame = CTFramesetterCreateFrame(setter, CFRange(location: 0, length: 0), CGPath(rect: cgRect, transform: nil), nil)
  CTFrameDraw(frame, ctx)
  return ceil(used)
}

func measure(_ text: String, size: CGFloat, weight: NSFont.Weight, width: CGFloat) -> CGFloat {
  let para = NSMutableParagraphStyle()
  para.lineHeightMultiple = 1.08
  let str = NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: size, weight: weight), .paragraphStyle: para])
  let setter = CTFramesetterCreateWithAttributedString(str)
  return ceil(CTFramesetterSuggestFrameSizeWithConstraints(
    setter, CFRange(location: 0, length: 0), nil, CGSize(width: width, height: 1000), nil).height)
}

func roundedPath(_ r: CGRect, _ radius: CGFloat) -> CGPath {
  CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)
}


/// Colour of the screenshot's top-left pixel (the app bar background).
func topColor(_ img: CGImage) -> CGColor {
  let ctx = makeContext(1, 1)
  ctx.draw(img, in: CGRect(x: 0, y: 1 - CGFloat(img.height), width: CGFloat(img.width), height: CGFloat(img.height)))
  let p = ctx.data!.assumingMemoryBound(to: UInt8.self)
  return CGColor(srgbRed: CGFloat(p[0]) / 255, green: CGFloat(p[1]) / 255, blue: CGFloat(p[2]) / 255, alpha: 1)
}

enum Device { case phone, tablet }

/// A raw capture plus how much system chrome to cut off it (pixels).
struct Source {
  let dir: String
  let device: Device
  let cropTop: Int
  let cropBottom: Int
}

// iPhone 18 Pro Max (3x): 62 pt status bar, 34 pt home indicator.
// iPad Pro 13" (2x): 24 pt status bar, 20 pt home indicator.
let iphone = Source(dir: "iphone", device: .phone, cropTop: 186, cropBottom: 102)
let ipad = Source(dir: "ipad", device: .tablet, cropTop: 48, cropBottom: 40)

/// Device frame: dark bezel with shadow, screenshot clipped to rounded
/// corners. The capture fills the frame's width; if the frame is shorter the
/// bottom is cut, if it's taller the screen's own background continues.
func drawDevice(_ ctx: CGContext, shot: CGImage, source: Source, frame: CGRect) {
  let crop = CGRect(x: 0, y: source.cropTop, width: shot.width, height: shot.height - source.cropTop - source.cropBottom)
  let screen = shot.cropping(to: crop)!
  let phone = source.device == .phone
  let bezel = frame.width * (phone ? 0.019 : 0.016)
  ctx.saveGState()
  ctx.setShadow(offset: CGSize(width: 0, height: -frame.width * 0.028), blur: frame.width * 0.07,
                color: CGColor(gray: 0, alpha: 0.35))
  ctx.addPath(roundedPath(frame, frame.width * (phone ? 0.075 : 0.04)))
  ctx.setFillColor(CGColor(srgbRed: 0.055, green: 0.06, blue: 0.08, alpha: 1))
  ctx.fillPath()
  ctx.restoreGState()
  let inner = frame.insetBy(dx: bezel, dy: bezel)
  let radius = inner.width * (phone ? 0.058 : 0.028)
  ctx.saveGState()
  ctx.addPath(roundedPath(inner, radius))
  ctx.clip()
  // A blank status-bar strip in the app's own background keeps the header
  // clear of the rounded corners.
  ctx.setFillColor(topColor(screen))
  ctx.fill(inner)
  let scale = inner.width / CGFloat(screen.width)
  let h = CGFloat(screen.height) * scale
  let top = phone ? radius * 0.9 : radius * 0.6
  ctx.draw(screen, in: CGRect(x: inner.minX, y: inner.maxY - top - h, width: inner.width, height: h))
  ctx.restoreGState()
}

/// Natural frame height for a frame of [width] showing [screen] in full.
func frameHeight(width: CGFloat, screen: CGSize, device: Device) -> CGFloat {
  let phone = device == .phone
  let bezel = width * (phone ? 0.019 : 0.016)
  let inner = width - 2 * bezel
  let top = inner * (phone ? 0.058 * 0.9 : 0.028 * 0.6)
  return inner * screen.height / screen.width + top + 2 * bezel
}

/// One screenshot size for one store.
struct Format {
  let label: String
  let width: CGFloat
  let height: CGFloat
  let source: Source
  /// Output path for a locale and screen, or nil to skip that locale.
  let path: (_ locale: String, _ screen: String) -> String?
}

let root = FileManager.default.currentDirectoryPath
let play = { (locale: String, folder: String, screen: String) in
  "\(root)/fastlane/metadata/android/\(locale)/images/\(folder)/\(screen).jpg"
}
let appStore = { (locale: String, prefix: String, screen: String) -> String? in
  appStoreLocale[locale].map { "\(root)/fastlane/screenshots/ios/\($0)/\(prefix)_\(screen).jpg" }
}

let formats: [Format] = [
  Format(label: "App Store iPhone 6.3\"", width: 1206, height: 2622, source: iphone) { appStore($0, "iPhone63", $1) },
  Format(label: "App Store iPad 13\"", width: 2064, height: 2752, source: ipad) { appStore($0, "iPad13", $1) },
  Format(label: "Play phone", width: 1080, height: 1920, source: iphone) { play($0, "phoneScreenshots", $1) },
  Format(label: "Play 7\" tablet", width: 1200, height: 1920, source: ipad) { play($0, "sevenInchScreenshots", $1) },
  Format(label: "Play 10\" tablet", width: 1600, height: 2560, source: ipad) { play($0, "tenInchScreenshots", $1) },
]

func renderScreenshot(_ f: Format, shot: CGImage, headline: String, sub: String, rtl: Bool) -> CGContext {
  let (W, H) = (f.width, f.height)
  let ctx = makeContext(Int(W), Int(H))
  gradient(ctx, W, H)
  let phone = f.source.device == .phone
  let s = W / 1080 * (phone ? 1 : 0.85)
  // Play: taglines may take at most 20% of a screenshot. Play tablet sets
  // should be plain captures with no caption at all (render without a band).
  let band = H * (phone ? 0.19 : 0.2)
  // Caption block, vertically centred in the band above the device.
  let margin = 70 * s
  let headSize = 68 * s, subSize = 38 * s, gap = 20 * s
  let headH = measure(headline, size: headSize, weight: .bold, width: W - 2 * margin)
  let subH = measure(sub, size: subSize, weight: .medium, width: W - 2 * margin - 40 * s)
  var y = max(50 * s, (band - headH - gap - subH) / 2)
  y += drawText(ctx, headline, size: headSize, weight: .bold, color: CGColor(gray: 1, alpha: 1),
                rect: CGRect(x: margin, y: y, width: W - 2 * margin, height: headH + 10), canvasHeight: H,
                rtl: rtl, align: .center) + gap
  drawText(ctx, sub, size: subSize, weight: .medium, color: CGColor(gray: 1, alpha: 0.82),
           rect: CGRect(x: margin + 20 * s, y: y, width: W - 2 * margin - 40 * s, height: subH + 10),
           canvasHeight: H, rtl: rtl, align: .center)
  // Device: as wide as allowed. Phones may bleed off the bottom by up to 8%;
  // tablets show in full, so their bottom toolbar and Scan button stay visible.
  let screen = CGSize(width: shot.width, height: shot.height - f.source.cropTop - f.source.cropBottom)
  var fw = W * (phone ? 0.8 : 0.86)
  let avail = H - band + (phone ? H * 0.08 : -H * 0.04)
  let natural = frameHeight(width: fw, screen: screen, device: f.source.device)
  if natural > avail { fw *= avail / natural }
  let fh = frameHeight(width: fw, screen: screen, device: f.source.device)
  drawDevice(ctx, shot: shot, source: f.source, frame: CGRect(x: (W - fw) / 2, y: H - band - fh, width: fw, height: fh))
  return ctx
}

// ------------------------------------------------------------------ assets

let icon = loadImage("\(root)/assets/branding/icon.png")
var shots: [String: [CGImage]] = [:]
for src in [iphone, ipad] {
  shots[src.dir] = screens.map { loadImage("\(root)/store/screens/\(src.dir)/\($0).png") }
}

for (locale, lines) in captions.sorted(by: { $0.key < $1.key }) {
  let rtl = rtlLocales.contains(locale)
  for f in formats {
    for (i, screen) in screens.enumerated() {
      guard let path = f.path(locale, screen) else { continue }
      let ctx = renderScreenshot(f, shot: shots[f.source.dir]![i], headline: lines[i].0, sub: lines[i].1, rtl: rtl)
      save(ctx, path)
    }
  }

  // Play feature graphic, 1024×500.
  let (FW, FH): (CGFloat, CGFloat) = (1024, 500)
  let ctx = makeContext(Int(FW), Int(FH))
  gradient(ctx, FW, FH)
  // Soft amber glow behind the phone.
  ctx.saveGState()
  ctx.setFillColor(amber.copy(alpha: 0.18)!)
  ctx.fillEllipse(in: CGRect(x: 640, y: -120, width: 520, height: 520))
  ctx.restoreGState()
  // Phone peeking from the bottom-right, showing the home screen.
  drawDevice(ctx, shot: shots["iphone"]![0], source: iphone, frame: CGRect(x: 690, y: -260, width: 300, height: 640))
  // Icon + wordmark + tagline on the left.
  ctx.saveGState()
  let iconRect = CGRect(x: 70, y: FH - 120 - 150, width: 150, height: 150)
  ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 30, color: CGColor(gray: 0, alpha: 0.3))
  ctx.addPath(roundedPath(iconRect, 36))
  ctx.clip()
  ctx.draw(icon, in: iconRect)
  ctx.restoreGState()
  drawText(ctx, "YourApp", size: 76, weight: .heavy, color: CGColor(gray: 1, alpha: 1),
           rect: CGRect(x: 70, y: 290, width: 600, height: 100), canvasHeight: FH, rtl: false, align: .left)
  drawText(ctx, featureTagline[locale]!, size: 30, weight: .medium, color: CGColor(gray: 1, alpha: 0.88),
           rect: CGRect(x: 70, y: 385, width: 600, height: 90), canvasHeight: FH, rtl: rtl,
           align: rtl ? .right : .left)
  save(ctx, "\(root)/fastlane/metadata/android/\(locale)/images/featureGraphic.jpg")
  print("✓ \(locale)")
}
