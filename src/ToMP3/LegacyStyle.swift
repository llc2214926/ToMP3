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

extension AppAppearance {
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var resolvedColorScheme: ColorScheme {
        if let colorScheme { return colorScheme }
        return NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .dark : .light
    }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}

extension View {
    func legacyFont(_ size: CGFloat, weight: Font.Weight = .regular) -> some View {
        font(.custom("PingFang SC", size: size).weight(weight))
    }
}

struct UnifiedTitlebarRegions: NSViewRepresentable {
    var allowsZoom = true

    func makeNSView(context: Context) -> TitlebarDragView {
        let view = TitlebarDragView()
        view.allowsZoom = allowsZoom
        return view
    }

    func updateNSView(_ view: TitlebarDragView, context: Context) {
        view.allowsZoom = allowsZoom
    }
}

final class TitlebarDragView: NSView {
    var allowsZoom = true

    override var mouseDownCanMoveWindow: Bool { true }

    override func mouseUp(with event: NSEvent) {
        super.mouseUp(with: event)
        guard allowsZoom, event.clickCount == 2, let window,
              window.styleMask.contains(.resizable) else { return }
        let action = UserDefaults.standard.string(forKey: "AppleActionOnDoubleClick")
        if action == "None" { return }
        if action == "Minimize" {
            window.performMiniaturize(nil)
        } else {
            window.performZoom(nil)
        }
    }
}

@MainActor
enum UnifiedWindowStyle {
    static let titlebarHeight: CGFloat = 54
    static let buttonLeading: CGFloat = 20
    static let defaultButtonStep: CGFloat = 20

    static func apply(_ window: NSWindow, title: String? = nil, appearance: NSAppearance?,
                      backgroundColor: NSColor?) {
        window.styleMask.insert(.fullSizeContentView)
        window.titleVisibility = .hidden
        if let title, window.title != title { window.title = title }
        window.titlebarAppearsTransparent = true
        window.appearance = appearance
        if let backgroundColor { window.backgroundColor = backgroundColor }
        window.toolbar = nil
        window.titlebarSeparatorStyle = .none
        window.isMovableByWindowBackground = true
    }

    static func layoutTitlebar(in window: NSWindow) {
        guard !window.styleMask.contains(.fullScreen),
              let close = window.standardWindowButton(.closeButton),
              let titlebarView = close.superview,
              let container = titlebarView.superview,
              let themeFrame = container.superview else { return }

        // 系统标题栏自带的底色/玻璃材质视图必须隐藏，否则会在 54pt 顶栏上再叠一条独立条带。
        for subview in container.subviews where subview !== titlebarView {
            if !subview.isHidden { subview.isHidden = true }
            subview.alphaValue = 0
        }
        container.wantsLayer = true
        container.layer?.backgroundColor = NSColor.clear.cgColor
        if titlebarView.wantsLayer == false { titlebarView.wantsLayer = true }
        titlebarView.layer?.backgroundColor = NSColor.clear.cgColor

        let buttons = [close,
                       window.standardWindowButton(.miniaturizeButton),
                       window.standardWindowButton(.zoomButton)].compactMap { $0 }

        let originY = themeFrame.isFlipped ? 0 : (themeFrame.bounds.height - titlebarHeight)
        let targetContainer = NSRect(x: 0, y: originY, width: themeFrame.bounds.width, height: titlebarHeight)
        if container.frame != targetContainer { container.frame = targetContainer }
        if titlebarView.frame != container.bounds { titlebarView.frame = container.bounds }

        var step = defaultButtonStep
        if buttons.count > 1 {
            let measured = buttons[1].frame.minX - buttons[0].frame.minX
            if measured > 0 { step = measured }
        }
        for (index, button) in buttons.enumerated() {
            let buttonY = round((titlebarHeight - button.frame.height) / 2)
            let target = NSPoint(x: buttonLeading + step * CGFloat(index), y: buttonY)
            if button.frame.origin != target { button.setFrameOrigin(target) }
        }
    }
}

/// 三个窗口共用的 NSWindow 基类：每次布局、成为主窗口或调整大小时重新套用一体化顶栏，
/// 避免 AppKit 或 SwiftUI 在窗口激活后把系统标题栏样式还原。
class UnifiedWindow: NSWindow {
    private var isApplyingChrome = false
    private var didClearInitialFocus = false

    override func layoutIfNeeded() {
        super.layoutIfNeeded()
        applyUnifiedChrome()
    }

    override func becomeKey() {
        super.becomeKey()
        applyUnifiedChrome()
        clearInitialFocusRingIfNeeded()
    }

    override func becomeMain() {
        super.becomeMain()
        applyUnifiedChrome()
    }

    override func makeKeyAndOrderFront(_ sender: Any?) {
        super.makeKeyAndOrderFront(sender)
        applyUnifiedChrome()
    }

    override func orderFront(_ sender: Any?) {
        super.orderFront(sender)
        applyUnifiedChrome()
    }

    func applyUnifiedChrome() {
        guard !isApplyingChrome else { return }
        isApplyingChrome = true
        defer { isApplyingChrome = false }
        styleMask.insert(.fullSizeContentView)
        if titleVisibility != .hidden { titleVisibility = .hidden }
        if !titlebarAppearsTransparent { titlebarAppearsTransparent = true }
        if titlebarSeparatorStyle != .none { titlebarSeparatorStyle = .none }
        UnifiedWindowStyle.layoutTitlebar(in: self)
    }

    /// 启动时不显示键盘焦点蓝框（不抢占用户注意），用户按 Tab 后仍可正常键盘导航。
    private func clearInitialFocusRingIfNeeded() {
        guard !didClearInitialFocus else { return }
        didClearInitialFocus = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            guard let self, self.firstResponder is NSView else { return }
            self.makeFirstResponder(nil)
        }
    }
}

struct WindowChrome: NSViewRepresentable {
    let initialSize: NSSize
    let minimumSize: NSSize
    var title: String? = nil
    var appearance: NSAppearance? = nil
    var backgroundColor: NSColor? = nil
    var fixedWidthOnly = false

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView {
        let view = ChromeObserverView()
        let coordinator = context.coordinator
        view.onWindowReady = { [weak coordinator] window in
            guard let coordinator else { return }
            Self.configure(window, coordinator: coordinator, size: initialSize,
                           minimum: minimumSize, title: title, appearance: appearance,
                           backgroundColor: backgroundColor, fixedWidthOnly: fixedWidthOnly)
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        let coordinator = context.coordinator
        if let observer = view as? ChromeObserverView {
            observer.onWindowReady = { [weak coordinator] window in
                guard let coordinator else { return }
                Self.configure(window, coordinator: coordinator, size: initialSize,
                               minimum: minimumSize, title: title, appearance: appearance,
                               backgroundColor: backgroundColor, fixedWidthOnly: fixedWidthOnly)
            }
        }
        DispatchQueue.main.async { [weak view, weak coordinator] in
            guard let coordinator else { return }
            Self.configure(view?.window, coordinator: coordinator, size: initialSize,
                           minimum: minimumSize, title: title, appearance: appearance,
                           backgroundColor: backgroundColor, fixedWidthOnly: fixedWidthOnly)
        }
    }

    final class ChromeObserverView: NSView {
        var onWindowReady: ((NSWindow) -> Void)?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let window { onWindowReady?(window) }
        }
    }

    @MainActor
    final class Coordinator {
        weak var window: NSWindow?
        weak var observedContainer: NSView?
        var configuredWindow: ObjectIdentifier?
        nonisolated(unsafe) var observers: [NSObjectProtocol] = []
        var isAdjusting = false

        deinit {
            observers.forEach(NotificationCenter.default.removeObserver)
        }

        func attach(to targetWindow: NSWindow) {
            guard window !== targetWindow else { return }
            observers.forEach(NotificationCenter.default.removeObserver)
            observers.removeAll()
            observedContainer = nil
            window = targetWindow

            let names: [Notification.Name] = [
                NSWindow.didResizeNotification,
                NSWindow.didEndLiveResizeNotification,
                NSWindow.didExitFullScreenNotification,
                NSWindow.didDeminiaturizeNotification,
                NSWindow.didBecomeKeyNotification,
                NSWindow.didResignKeyNotification
            ]
            for name in names {
                observers.append(NotificationCenter.default.addObserver(
                    forName: name, object: targetWindow, queue: .main
                ) { [weak self] _ in
                    MainActor.assumeIsolated { self?.layoutTrafficLights() }
                })
            }
        }

        @MainActor
        func layoutTrafficLights() {
            guard !isAdjusting, let window else { return }
            isAdjusting = true
            defer { isAdjusting = false }

            if let titlebarView = window.standardWindowButton(.closeButton)?.superview,
               let container = titlebarView.superview,
               observedContainer !== container {
                observedContainer = container
                container.postsFrameChangedNotifications = true
                observers.append(NotificationCenter.default.addObserver(
                    forName: NSView.frameDidChangeNotification, object: container, queue: .main
                ) { [weak self] _ in
                    MainActor.assumeIsolated { self?.layoutTrafficLights() }
                })
            }

            UnifiedWindowStyle.layoutTitlebar(in: window)
        }
    }

    @MainActor
    private static func configure(_ window: NSWindow?, coordinator: Coordinator, size: NSSize,
                                  minimum: NSSize, title: String?, appearance: NSAppearance?,
                                  backgroundColor: NSColor?, fixedWidthOnly: Bool) {
        guard let window else { return }
        coordinator.attach(to: window)
        UnifiedWindowStyle.apply(window, title: title, appearance: appearance,
                                 backgroundColor: backgroundColor)
        window.minSize = minimum
        let identifier = ObjectIdentifier(window)
        if coordinator.configuredWindow != identifier {
            coordinator.configuredWindow = identifier
            if fixedWidthOnly {
                if let contentView = window.contentView {
                    contentView.layoutSubtreeIfNeeded()
                    let fittedHeight = max(minimum.height, ceil(contentView.fittingSize.height))
                    window.setContentSize(NSSize(width: size.width, height: fittedHeight))
                }
            } else {
                window.setContentSize(size)
            }
            DispatchQueue.main.async { [weak window, weak coordinator] in
                if !fixedWidthOnly, let window {
                    window.minSize = minimum
                    window.setContentSize(size)
                }
                window?.makeFirstResponder(nil)
                coordinator?.layoutTrafficLights()
            }
        } else if fixedWidthOnly, let contentView = window.contentView {
            contentView.layoutSubtreeIfNeeded()
            let fittedHeight = max(minimum.height, ceil(contentView.fittingSize.height))
            if abs(window.frame.height - fittedHeight) > 1 {
                window.setContentSize(NSSize(width: size.width, height: fittedHeight))
            }
        }
        coordinator.layoutTrafficLights()
    }
}
