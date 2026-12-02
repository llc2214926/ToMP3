import AppKit
import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: 1)
    }
}

struct ToMP3Palette {
    let window: Color
    let card: Color
    let surface: Color
    let border: Color
    let text: Color
    let secondary: Color
    let primary: Color
    let primaryHover: Color
    let primaryPressed: Color
    let onPrimary: Color
    let blueSoft: Color
    let blueText: Color
    let hover: Color
    let pressed: Color
    let success: Color
    let danger: Color
    let dangerSurface: Color
    let dangerHover: Color
    let disabled: Color
    let disabledText: Color

    init(_ scheme: ColorScheme) {
        if scheme == .dark {
            window = Color(hex: 0x191D25)
            card = Color(hex: 0x232832)
            surface = Color(hex: 0x282E39)
            border = Color(hex: 0x3A424F)
            text = Color(hex: 0xEEF2F8)
            secondary = Color(hex: 0xAFBACB)
            primary = Color(hex: 0x80A5FF)
            primaryHover = Color(hex: 0x9BB8FF)
            primaryPressed = Color(hex: 0x6D93ED)
            onPrimary = Color(hex: 0x13213B)
            blueSoft = Color(hex: 0x2B3C5D)
            blueText = Color(hex: 0xA8C4FF)
            hover = Color(hex: 0x303949)
            pressed = Color(hex: 0x3C4760)
            success = Color(hex: 0x8BDAAA)
            danger = Color(hex: 0xFFAAAD)
            dangerSurface = Color(hex: 0x462E34)
            dangerHover = Color(hex: 0x5B363F)
            disabled = Color(hex: 0x292E37)
            disabledText = Color(hex: 0x8995A7)
        } else {
            window = Color(hex: 0xF5F7FA)
            card = Color(hex: 0xFFFFFF)
            surface = Color(hex: 0xF8FAFD)
            border = Color(hex: 0xE1E7F0)
            text = Color(hex: 0x202C40)
            secondary = Color(hex: 0x65768F)
            primary = Color(hex: 0x3469E8)
            primaryHover = Color(hex: 0x285AD2)
            primaryPressed = Color(hex: 0x204CB5)
            onPrimary = Color(hex: 0xFFFFFF)
            blueSoft = Color(hex: 0xEAF1FF)
            blueText = Color(hex: 0x315EC6)
            hover = Color(hex: 0xEDF2FA)
            pressed = Color(hex: 0xDFE8F6)
            success = Color(hex: 0x20834C)
            danger = Color(hex: 0xBC353E)
            dangerSurface = Color(hex: 0xFFF0F1)
            dangerHover = Color(hex: 0xFCE0E3)
            disabled = Color(hex: 0xEEF1F5)
            disabledText = Color(hex: 0x8591A3)
        }
    }
}

enum LegacyButtonKind {
    case standard, primary, quiet, danger, link
}

struct LegacyButtonStyle: ButtonStyle {
    let palette: ToMP3Palette
    var kind: LegacyButtonKind = .standard
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.custom("PingFang SC", size: compact ? 11 : 12)
                .weight(kind == .primary ? .semibold : .medium))
            .frame(minWidth: compact ? (kind == .link ? 0 : 60) : 76,
                   minHeight: compact ? 32 : 40)
            .padding(.horizontal, kind == .link ? 8 : (compact ? 10 : 14))
            .modifier(LegacyButtonAppearance(palette: palette, kind: kind, compact: compact,
                                             isPressed: configuration.isPressed))
    }
}

private struct LegacyButtonAppearance: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isFocused) private var isFocused
    @State private var isHovered = false
    let palette: ToMP3Palette
    let kind: LegacyButtonKind
    let compact: Bool
    let isPressed: Bool

    func body(content: Content) -> some View {
        let foreground = isEnabled ? normalForeground : palette.disabledText
        let fill = isEnabled ? normalFill : palette.disabled
        let cornerRadius: CGFloat = compact ? (kind == .link ? 5 : 7) : 9
        return content
            .foregroundColor(foreground)
            .background(isPressed && isEnabled ? pressedFill : (isHovered && isEnabled ? hoverFill : fill),
                        in: RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius)
                .stroke(isFocused ? palette.primary : (isEnabled ? border : palette.border), lineWidth: isFocused ? 2 : 1))
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius))
            .onHover { isHovered = $0 }
    }

    private var normalForeground: Color {
        switch kind {
        case .primary: palette.onPrimary
        case .quiet, .link: palette.secondary
        case .danger: palette.danger
        case .standard: palette.text
        }
    }

    private var normalFill: Color {
        switch kind {
        case .primary: palette.primary
        case .quiet: palette.surface
        case .danger: palette.dangerSurface
        case .standard, .link: .clear
        }
    }

    private var border: Color {
        switch kind {
        case .standard: palette.border
        case .primary: palette.primary
        case .link, .quiet, .danger: .clear
        }
    }

    private var hoverFill: Color {
        switch kind {
        case .primary: palette.primaryHover
        case .danger: palette.dangerHover
        case .link: palette.hover
        default: palette.hover
        }
    }

    private var pressedFill: Color {
        switch kind {
        case .primary: palette.primaryPressed
        case .danger: palette.dangerHover
        case .link: .clear
        default: palette.pressed
        }
    }
}

extension View {
    func legacyFont(_ size: CGFloat, weight: Font.Weight = .regular) -> some View {
        font(.custom("PingFang SC", size: size).weight(weight))
    }
}

struct WindowChrome: NSViewRepresentable {
    let initialSize: NSSize
    let minimumSize: NSSize
    var title: String? = nil
    var backgroundColor: NSColor? = nil
    var leadingAccessory: AnyView? = nil
    var trailingAccessory: AnyView? = nil

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            Self.configure(view.window, coordinator: context.coordinator, size: initialSize,
                           minimum: minimumSize, title: title, backgroundColor: backgroundColor,
                           leadingAccessory: leadingAccessory, trailingAccessory: trailingAccessory)
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        DispatchQueue.main.async {
            Self.configure(view.window, coordinator: context.coordinator, size: initialSize,
                           minimum: minimumSize, title: title, backgroundColor: backgroundColor,
                           leadingAccessory: leadingAccessory, trailingAccessory: trailingAccessory)
        }
    }

    final class Coordinator {
        var configuredWindow: ObjectIdentifier?
        var leadingAccessory: NSTitlebarAccessoryViewController?
        var trailingAccessory: NSTitlebarAccessoryViewController?
    }

    private static func configure(_ window: NSWindow?, coordinator: Coordinator, size: NSSize,
                                  minimum: NSSize, title: String?, backgroundColor: NSColor?,
                                  leadingAccessory: AnyView?, trailingAccessory: AnyView?) {
        guard let window else { return }
        window.titleVisibility = title == nil ? .hidden : .visible
        if let title { window.title = title }
        window.titlebarAppearsTransparent = true
        if let backgroundColor { window.backgroundColor = backgroundColor }
        window.toolbar = nil
        window.titlebarSeparatorStyle = .line
        window.isMovableByWindowBackground = true
        window.minSize = minimum
        let identifier = ObjectIdentifier(window)
        if coordinator.configuredWindow != identifier {
            coordinator.configuredWindow = identifier
            window.setContentSize(size)
        }
        install(leadingAccessory, at: .left, on: window, backgroundColor: backgroundColor,
                controller: &coordinator.leadingAccessory)
        install(trailingAccessory, at: .right, on: window, backgroundColor: backgroundColor,
                controller: &coordinator.trailingAccessory)
    }

    private static func install(_ content: AnyView?, at position: NSLayoutConstraint.Attribute,
                                on window: NSWindow, backgroundColor: NSColor?,
                                controller: inout NSTitlebarAccessoryViewController?) {
        guard let content else { return }
        if let controller, let hostingView = controller.view as? NSHostingView<AnyView> {
            hostingView.rootView = content
            hostingView.wantsLayer = true
            hostingView.layer?.backgroundColor = backgroundColor?.cgColor
            hostingView.frame.size.width = hostingView.fittingSize.width
            return
        }
        let hostingView = NSHostingView(rootView: content)
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = backgroundColor?.cgColor
        hostingView.frame = NSRect(x: 0, y: 0, width: hostingView.fittingSize.width, height: 54)
        let accessory = NSTitlebarAccessoryViewController()
        accessory.view = hostingView
        accessory.layoutAttribute = position
        window.addTitlebarAccessoryViewController(accessory)
        controller = accessory
    }
}
