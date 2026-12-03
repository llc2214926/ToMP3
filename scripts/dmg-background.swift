// 生成 DMG 安装窗口背景图（1x / 2x），供 scripts/package-dmg.sh 使用。
//
// 用法：swift scripts/dmg-background.swift <输出目录> [标题] [副标题] [脚注]
//   未传的文案取默认值（ToMP3 当前样式）；脚注传空字符串则不绘制底部胶囊。
// 输出：<输出目录>/background-1x.png（640×400）、background-2x.png（1280×800）

import AppKit
import CoreText

struct Spec {
    static let width: CGFloat = 640
    static let height: CGFloat = 400
    static let appIconX: CGFloat = 170
    static let applicationsIconX: CGFloat = 470
    static let iconCenterY: CGFloat = 196

    // 与界面同一套配色（见 LegacyStyle.swift）
    static let textPrimary = rgb(0x1F, 0x2B, 0x3F)
    static let textSecondary = rgb(0x65, 0x76, 0x8F)
    static let textTertiary = rgb(0x8A, 0x98, 0xAC)
    static let accent = rgb(0x34, 0x69, 0xE8)
    static let sheetTop = rgb(0xFC, 0xFD, 0xFF)
    static let sheetBottom = rgb(0xEC, 0xF2, 0xFC)
}

func rgb(_ r: Int, _ g: Int, _ b: Int) -> NSColor {
    let divisor: CGFloat = 255
    return NSColor(srgbRed: CGFloat(r) / divisor, green: CGFloat(g) / divisor,
                   blue: CGFloat(b) / divisor, alpha: 1)
}

func font(_ size: CGFloat, weight: NSFont.Weight) -> NSFont {
    if let custom = NSFont(name: "PingFang SC", size: size) {
        let descriptor = custom.fontDescriptor.addingAttributes([
            .traits: [NSFontDescriptor.TraitKey.weight: weight.rawValue]
        ])
        if let adjusted = NSFont(descriptor: descriptor, size: size) { return adjusted }
    }
    return NSFont.systemFont(ofSize: size, weight: weight)
}

func drawText(_ string: String, font: NSFont, color: NSColor, centerX: CGFloat, top: CGFloat) {
    let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
    let size = (string as NSString).size(withAttributes: attributes)
    let rect = NSRect(x: centerX - size.width / 2, y: Spec.height - top - size.height,
                      width: size.width, height: size.height)
    (string as NSString).draw(in: rect, withAttributes: attributes)
}

/// 两条渐隐弧线组成的“转换/流向”箭头，落在两个图标之间
func drawTransferArrow(centerY: CGFloat) {
    let theme = NSGraphicsContext.current!.cgContext
    theme.saveGState()

    let startX: CGFloat = 272
    let tipX: CGFloat = 384
    let headLength: CGFloat = 19
    let lineEnd = tipX - headLength + 2

    let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [Spec.accent.withAlphaComponent(0.12).cgColor,
                                       Spec.accent.withAlphaComponent(0.55).cgColor] as CFArray,
                              locations: [0, 1])!

    let shaft = CGMutablePath()
    shaft.move(to: CGPoint(x: startX, y: centerY))
    shaft.addLine(to: CGPoint(x: lineEnd, y: centerY))
    theme.addPath(shaft)
    theme.setLineWidth(3)
    theme.setLineCap(.round)
    theme.replacePathWithStrokedPath()
    theme.clip()
    theme.drawLinearGradient(gradient, start: CGPoint(x: startX, y: centerY),
                             end: CGPoint(x: tipX, y: centerY), options: [])
    theme.resetClip()

    let head = CGMutablePath()
    head.move(to: CGPoint(x: tipX, y: centerY))
    head.addLine(to: CGPoint(x: tipX - headLength, y: centerY + 10))
    head.addCurve(to: CGPoint(x: tipX - headLength, y: centerY - 10),
                  control1: CGPoint(x: tipX - headLength + 5, y: centerY + 4),
                  control2: CGPoint(x: tipX - headLength + 5, y: centerY - 4))
    head.closeSubpath()
    theme.addPath(head)
    theme.setFillColor(Spec.accent.withAlphaComponent(0.55).cgColor)
    theme.fillPath()
    theme.restoreGState()
}

struct Copy {
    let title: String
    let subtitle: String
    let footnote: String
}

func render(scale: CGFloat, copy: Copy, to url: URL) {
    let pixelWidth = Int(Spec.width * scale)
    let pixelHeight = Int(Spec.height * scale)
    guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil,
                                     pixelsWide: pixelWidth, pixelsHigh: pixelHeight,
                                     bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                     isPlanar: false, colorSpaceName: .deviceRGB,
                                     bytesPerRow: 0, bitsPerPixel: 0) else { return }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: scale, y: scale)

    // 底色：竖向淡渐变
    let background = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                colors: [Spec.sheetTop.cgColor, Spec.sheetBottom.cgColor] as CFArray,
                                locations: [0, 1])!
    ctx.drawLinearGradient(background,
                           start: CGPoint(x: 0, y: Spec.height),
                           end: CGPoint(x: 0, y: 0),
                           options: [])

    // 两个图标位置下的柔光，避免图标“浮”在纯色上
    for centerX in [Spec.appIconX, Spec.applicationsIconX] {
        let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [Spec.accent.withAlphaComponent(0.10).cgColor,
                                       Spec.accent.withAlphaComponent(0).cgColor] as CFArray,
                              locations: [0, 1])!
        ctx.drawRadialGradient(glow,
                               startCenter: CGPoint(x: centerX, y: Spec.height - Spec.iconCenterY),
                               startRadius: 0,
                               endCenter: CGPoint(x: centerX, y: Spec.height - Spec.iconCenterY),
                               endRadius: 120, options: [])
    }

    drawText(copy.title, font: font(22, weight: .semibold), color: Spec.textPrimary,
             centerX: Spec.width / 2, top: 32)
    drawText(copy.subtitle,
             font: font(12, weight: .regular), color: Spec.textSecondary,
             centerX: Spec.width / 2, top: 70)

    drawTransferArrow(centerY: Spec.height - Spec.iconCenterY)

    if !copy.footnote.isEmpty {
        let footnote = copy.footnote
        let footnoteFont = font(11, weight: .regular)
        let footnoteSize = (footnote as NSString).size(withAttributes: [.font: footnoteFont])
        let pillHeight = footnoteSize.height + 11
        let pill = NSRect(x: (Spec.width - footnoteSize.width) / 2 - 15,
                          y: Spec.height - 330 - 7,
                          width: footnoteSize.width + 30,
                          height: pillHeight)
        let pillPath = NSBezierPath(roundedRect: pill, xRadius: pill.height / 2, yRadius: pill.height / 2)
        NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.72).setFill()
        pillPath.fill()
        NSColor(srgbRed: 0xE1 / 255.0, green: 0xE7 / 255.0, blue: 0xF0 / 255.0, alpha: 0.9).setStroke()
        pillPath.lineWidth = 1
        pillPath.stroke()
        let footnoteAttributes: [NSAttributedString.Key: Any] = [.font: footnoteFont,
                                                                .foregroundColor: Spec.textTertiary]
        let footnoteRect = NSRect(x: pill.minX + 15,
                                  y: pill.minY + (pillHeight - footnoteSize.height) / 2,
                                  width: footnoteSize.width, height: footnoteSize.height)
        (footnote as NSString).draw(in: footnoteRect, withAttributes: footnoteAttributes)
    }

    NSGraphicsContext.restoreGraphicsState()

    if let data = rep.representation(using: .png, properties: [:]) {
        try? data.write(to: url)
        print("saved \(url.path) \(pixelWidth)x\(pixelHeight)")
    }
}

let args = CommandLine.arguments
let outputDirectory = URL(fileURLWithPath: args.count > 1
                          ? args[1]
                          : FileManager.default.currentDirectoryPath)
let copy = Copy(title: args.count > 2 ? args[2] : "安装 ToMP3",
                subtitle: args.count > 3 ? args[3] : "把左边的应用拖到右边的「应用程序」文件夹",
                footnote: args.count > 4
                    ? args[4]
                    : "已内置 ncmdump · Unlock Music · FFmpeg，无需另装转换工具")
try? FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
render(scale: 1, copy: copy, to: outputDirectory.appendingPathComponent("background-1x.png"))
render(scale: 2, copy: copy, to: outputDirectory.appendingPathComponent("background-2x.png"))
