import AppKit
import Combine
import SwiftUI
import UniformTypeIdentifiers

@main
enum ToMP3Application {
    @MainActor
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        application.setActivationPolicy(.regular)
        application.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings = SettingsStore()
    private var mainWindowController: MainWindowController?
    private var observation: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        rebuildMenu()
        let controller = MainWindowController(settings: settings)
        mainWindowController = controller
        controller.showWindow(nil)
        controller.window?.makeKeyAndOrderFront(nil)
        observation = settings.$settings.sink { [weak self] _ in
            MainActor.assumeIsolated { self?.rebuildMenu() }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        guard !flag else { return true }
        mainWindowController?.showWindow(nil)
        mainWindowController?.window?.makeKeyAndOrderFront(nil)
        return true
    }

    @objc func showAbout(_ sender: Any?) {
        AboutWindowController.show(settings: settings)
    }

    @objc func showSettings(_ sender: Any?) {
        SettingsWindowController.show(settings: settings)
    }

    private func rebuildMenu() {
        NSApp.mainMenu = MainMenu.make(language: settings.settings.language, delegate: self)
    }
}

@MainActor
final class MainWindowController: NSWindowController {
    private var observation: AnyCancellable?

    init(settings: SettingsStore) {
        let window = UnifiedWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1040, height: 680),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        window.title = "ToMP3"
        window.minSize = NSSize(width: 900, height: 640)
        window.isReleasedWhenClosed = false
        UnifiedWindowStyle.apply(window, appearance: settings.settings.appearance.nsAppearance,
                                 backgroundColor: NSColor(ToMP3Palette(settings.settings.appearance.resolvedColorScheme).window))
        let hosting = NSHostingController(
            rootView: MainView().environmentObject(settings)
        )
        if #available(macOS 13.0, *) { hosting.sizingOptions = [] }
        window.contentViewController = hosting
        window.setContentSize(NSSize(width: 1040, height: 680))
        window.center()
        super.init(window: window)
        observation = settings.$settings.sink { [weak window] updated in
            window?.appearance = updated.appearance.nsAppearance
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

@MainActor
enum MainMenu {
    static func make(language: AppLanguage, delegate: AppDelegate) -> NSMenu {
        let mainMenu = NSMenu()
        mainMenu.addItem(appMenu(language: language, delegate: delegate))
        mainMenu.addItem(editMenu(language: language))
        let windowItem = windowMenu(language: language)
        mainMenu.addItem(windowItem)
        NSApp.windowsMenu = windowItem.submenu
        return mainMenu
    }

    private static func appMenu(language: AppLanguage, delegate: AppDelegate) -> NSMenuItem {
        let item = NSMenuItem()
        let menu = NSMenu(title: "ToMP3")
        item.submenu = menu

        let about = menu.addItem(withTitle: L10n.text("about", language: language),
                                 action: #selector(AppDelegate.showAbout(_:)), keyEquivalent: "")
        about.target = delegate
        menu.addItem(.separator())
        let settings = menu.addItem(withTitle: L10n.text("settings", language: language),
                                    action: #selector(AppDelegate.showSettings(_:)), keyEquivalent: ",")
        settings.target = delegate
        menu.addItem(.separator())
        menu.addItem(withTitle: L10n.text("menuHide", language: language),
                     action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = menu.addItem(withTitle: L10n.text("menuHideOthers", language: language),
                                      action: #selector(NSApplication.hideOtherApplications(_:)),
                                      keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        menu.addItem(withTitle: L10n.text("menuShowAll", language: language),
                     action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: L10n.text("menuQuit", language: language),
                     action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        return item
    }

    private static func editMenu(language: AppLanguage) -> NSMenuItem {
        let item = NSMenuItem()
        let menu = NSMenu(title: L10n.text("menuEdit", language: language))
        item.submenu = menu
        menu.addItem(withTitle: L10n.text("menuUndo", language: language),
                     action: Selector(("undo:")), keyEquivalent: "z")
        let redo = menu.addItem(withTitle: L10n.text("menuRedo", language: language),
                                action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(.separator())
        menu.addItem(withTitle: L10n.text("menuCut", language: language),
                     action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        menu.addItem(withTitle: L10n.text("menuCopy", language: language),
                     action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        menu.addItem(withTitle: L10n.text("menuPaste", language: language),
                     action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        menu.addItem(withTitle: L10n.text("menuSelectAll", language: language),
                     action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        return item
    }

    private static func windowMenu(language: AppLanguage) -> NSMenuItem {
        let item = NSMenuItem()
        let menu = NSMenu(title: L10n.text("menuWindow", language: language))
        item.submenu = menu
        menu.addItem(withTitle: L10n.text("menuMinimize", language: language),
                     action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        menu.addItem(withTitle: L10n.text("menuZoom", language: language),
                     action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: L10n.text("menuBringAllToFront", language: language),
                     action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")
        return item
    }
}

@MainActor
private struct MainView: View {
    @EnvironmentObject private var store: SettingsStore
    @Environment(\.colorScheme) private var colorScheme
    @State private var jobs: [ConversionJob] = []
    @State private var jobPaths: Set<String> = []
    @State private var importTasks: [UUID: Task<Void, Never>] = [:]
    @State private var selectedID: UUID?
    @State private var task: Task<Void, Never>?
    @State private var batchIndex = 0
    @State private var batchTotal = 0
    @State private var progress = 0.0
    @State private var notice = ""
    @State private var formatsExpanded = false
    @State private var showingError = false
    @State private var hoveringSettings = false
    @State private var hoveringQuality: Mp3Quality?

    private var language: AppLanguage { store.settings.language }
    private var palette: ToMP3Palette { ToMP3Palette(colorScheme) }
    private var running: Bool { task != nil }
    private var otherWindowRunning: Bool { !running && store.activeBatchID != nil }
    private var pendingJobs: [ConversionJob] { jobs.filter { $0.state != .done && $0.state != .skipped } }

    var body: some View {
        VStack(spacing: 0) {
            mainTitlebar
                .frame(height: 54)
                .background(UnifiedTitlebarRegions())
                .background(palette.window)
                .overlay(alignment: .bottom) { Rectangle().fill(palette.border).frame(height: 1) }
            HStack(spacing: 0) {
                mainColumn
                    .frame(minWidth: 580, maxWidth: .infinity, maxHeight: .infinity)
                Rectangle().fill(palette.border).frame(width: 1)
                optionsColumn
                    .frame(minWidth: 249, maxWidth: 249, maxHeight: .infinity)
                    .background(palette.card)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 900, minHeight: 640)
        .background(palette.window)
        .foregroundColor(palette.text)
        .tint(palette.primary)
        .font(.custom("PingFang SC", size: 13))
        .background(WindowChrome(initialSize: NSSize(width: 1040, height: 680),
                                 minimumSize: NSSize(width: 900, height: 640),
                                 title: "ToMP3",
                                 appearance: store.settings.appearance.nsAppearance,
                                 backgroundColor: NSColor(palette.window)))
        .ignoresSafeArea(.container, edges: .top)
        .alert(L10n.text("workspace", language: language), isPresented: $showingError) {
            Button(L10n.text("done", language: language), role: .cancel) {}
        } message: { Text(notice) }
        .onDrop(of: [UTType.fileURL], isTargeted: nil) { providers in
            for provider in providers {
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                    let url = item as? URL ?? (item as? Data).flatMap { URL(dataRepresentation: $0, relativeTo: nil) }
                    if let url { DispatchQueue.main.async { ingest([url]) } }
                }
            }
            return !providers.isEmpty
        }
        .onChange(of: store.settings.language) { _ in refreshUnsupportedNotes() }
        .onDisappear {
            task?.cancel()
            importTasks.values.forEach { $0.cancel() }
        }
        .onAppear {
            if let iconURL = Bundle.main.url(forResource: "icon", withExtension: "icns"),
               let icon = NSImage(contentsOf: iconURL) {
                NSApplication.shared.applicationIconImage = icon
            }
        }
    }
}

extension MainView {
    private var mainTitlebar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(nsImage: NSImage(contentsOfFile: Bundle.main.resourceURL!
                    .appendingPathComponent("Assets/icon.png").path) ?? NSImage())
                    .resizable().frame(width: 24, height: 24)
                Text("ToMP3").legacyFont(13, weight: .semibold)
            }
            .allowsHitTesting(false)
            Spacer(minLength: 12)
            Text(L10n.text("tagline", language: language))
                .legacyFont(11).foregroundColor(palette.secondary).padding(.trailing, 7)
                .allowsHitTesting(false)
            settingsButton
        }
        .padding(.leading, 100)
        .padding(.trailing, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var settingsButton: some View {
        settingsEntry("appearance") { settingsButtonLabel }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.text("settings", language: language))
    }

    private func settingsEntry<Label: View>(_ page: String,
                                            @ViewBuilder label: () -> Label) -> some View {
        Button { openSettings(page: page) } label: { label() }
    }

    private var settingsButtonLabel: some View {
        Image(systemName: "gearshape")
            .font(.system(size: 16, weight: .regular))
            .frame(width: 36, height: 36)
            .contentShape(Rectangle())
            .background(hoveringSettings ? palette.hover : .clear,
                        in: RoundedRectangle(cornerRadius: 7))
            .onHover { hoveringSettings = $0 }
    }

    private var mainColumn: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.text("workspace", language: language))
                        .legacyFont(22, weight: .semibold)
                    Text(L10n.text("workspaceHint", language: language))
                        .legacyFont(11).foregroundColor(palette.secondary).lineSpacing(2)
                }
                Spacer(minLength: 12)
                Button(action: pickSources) {
                    HStack(spacing: 7) {
                        Image(systemName: "plus").font(.system(size: 15, weight: .regular))
                        Text(L10n.text("addFilesFolders", language: language))
                    }
                }
                .buttonStyle(LegacyButtonStyle(palette: palette))
            }
            .padding(.bottom, 17)

            queueCard
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(footerText).legacyFont(12).lineLimit(1).help(footerText)
                    if running { ProgressView(value: progress).tint(palette.primary).frame(height: 3) }
                    Text(L10n.text("keepSource", language: language))
                        .legacyFont(10.5).foregroundColor(palette.secondary)
                }
                Spacer(minLength: 6)
                Button { formatsExpanded.toggle() } label: {
                    HStack(spacing: 7) {
                        Text(L10n.text("formats", language: language))
                        Image(systemName: formatsExpanded ? "chevron.down" : "chevron.right")
                            .font(.system(size: 10, weight: .semibold))
                    }
                }
                .buttonStyle(LegacyButtonStyle(palette: palette, kind: .link, compact: true))
            }
            .frame(minHeight: 44)
            .padding(.top, 13)

            if formatsExpanded {
                formatsCard.padding(.top, 10)
            }
        }
        .padding(EdgeInsets(top: 23, leading: 22, bottom: 16, trailing: 22))
    }

    private var queueCard: some View {
        VStack(spacing: 0) {
            HStack(spacing: 9) {
                Text(L10n.text("queue", language: language)).legacyFont(13, weight: .semibold)
                Text(L10n.format("fileCount", language: language, jobs.count))
                    .legacyFont(10.5).foregroundColor(palette.secondary)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(palette.surface, in: RoundedRectangle(cornerRadius: 5))
                Spacer()
                Button(L10n.text("removeSelected", language: language), action: removeSelected)
                    .buttonStyle(LegacyButtonStyle(palette: palette, kind: .link, compact: true))
                    .disabled(running || selectedID == nil)
                Button(L10n.text("clear", language: language), action: clearQueue)
                    .buttonStyle(LegacyButtonStyle(palette: palette, kind: .link, compact: true))
                    .disabled(running || jobs.isEmpty)
            }
            .padding(.horizontal, 15)
            .frame(height: 51)

            Rectangle().fill(palette.border).frame(height: 1)
            queueColumnHeaders

            if jobs.isEmpty {
                emptyQueue
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(jobs) { job in
                            jobRow(job)
                            Rectangle().fill(palette.border).frame(height: 1)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack(spacing: 7) {
                    Image(systemName: "tray.and.arrow.up")
                        .font(.system(size: 13, weight: .regular)).foregroundColor(palette.secondary)
                    Text(L10n.text("dropHint", language: language))
                        .legacyFont(10.5).foregroundColor(palette.secondary)
                    Spacer()
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
            }
        }
        .background(palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(palette.border, lineWidth: 1))
    }

    private var queueColumnHeaders: some View {
        GeometryReader { geometry in
            let available = max(geometry.size.width - 24, 0)
            let nameWidth = max(160, (available - 104) * 1.4 / 2.9)
            let fixedNameWidth = nameWidth + 1
            HStack(spacing: 0) {
                Text(L10n.text("fileName", language: language))
                    .frame(width: fixedNameWidth, alignment: .leading)
                Rectangle().fill(palette.border).frame(width: 1, height: 34)
                Text(L10n.text("status", language: language))
                    .padding(.leading, 12)
                    .frame(width: 104, alignment: .leading)
                Text(L10n.text("details", language: language))
                    .padding(.leading, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .legacyFont(11, weight: .medium)
            .foregroundColor(palette.secondary)
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(palette.surface)
        }
        .frame(height: 34)
        .overlay(alignment: .bottom) { Rectangle().fill(palette.border).frame(height: 1) }
    }

    private func jobRow(_ job: ConversionJob) -> some View {
        JobRow(job: job, language: language, selected: selectedID == job.id, palette: palette)
            .frame(height: 59)
            .contentShape(Rectangle())
            .onTapGesture { selectedID = job.id }
            .contextMenu { jobMenu(job) }
            .onTapGesture(count: 2) { reveal(job.output ?? job.source) }
    }

    @ViewBuilder
    private func jobMenu(_ job: ConversionJob) -> some View {
        Button(L10n.text("reveal", language: language)) { reveal(job.output ?? job.source) }
        Button(L10n.text("redo", language: language)) { redo(job) }
            .disabled(running || job.state == .waiting || job.state == .converting)
        Divider()
        Button(L10n.text("removeSelected", language: language)) { remove(job) }
            .disabled(running)
    }

    private var emptyQueue: some View {
        VStack(spacing: 11) {
            Image(systemName: "tray.and.arrow.up")
                .font(.system(size: 23, weight: .regular)).foregroundColor(palette.blueText)
                .frame(width: 50, height: 50)
                .background(palette.blueSoft, in: RoundedRectangle(cornerRadius: 13))
            Text(L10n.text("emptyTitle", language: language)).legacyFont(14, weight: .medium)
            Text(L10n.text("emptyHint", language: language)).legacyFont(11).foregroundColor(palette.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(20)
    }

    private var formatsCard: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 5) {
                Text(L10n.format("supportedCount", language: language, FormatCatalog.count))
                    .legacyFont(11, weight: .medium).foregroundColor(palette.secondary)
                ForEach(FormatCatalog.categories) { category in
                    HStack(alignment: .top, spacing: 8) {
                        Text(L10n.category(category.name, language: language))
                            .legacyFont(11, weight: .medium).foregroundColor(palette.blueText)
                            .frame(width: 105, alignment: .leading)
                        Text(category.extensions.map { String($0.dropFirst()) }.joined(separator: "  "))
                            .legacyFont(11).foregroundColor(palette.secondary)
                    }
                    .lineSpacing(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
        }
        .frame(maxHeight: 120)
        .background(palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(palette.border, lineWidth: 1))
    }

    private var optionsColumn: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "slider.horizontal.3").font(.system(size: 16)).foregroundColor(palette.secondary)
                Text(L10n.text("options", language: language)).legacyFont(13, weight: .semibold)
            }
            .padding(.bottom, 20)

            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 20) {
                    outputOption
                    qualityOption
                    keysOption
                    if running {
                        Text(L10n.text("busyOptions", language: language))
                            .legacyFont(10.5).foregroundColor(palette.secondary)
                    } else if otherWindowRunning {
                        Text(L10n.text("batchBusy", language: language))
                            .legacyFont(10.5).foregroundColor(palette.secondary)
                    }
                }
            }

            Spacer(minLength: 8)
            Rectangle().fill(palette.border).frame(height: 1).padding(.bottom, 5)
            VStack(spacing: 10) {
                if running {
                    Button(action: { task?.cancel() }) {
                        HStack(spacing: 8) {
                            Image(systemName: "stop.fill").font(.system(size: 12))
                            Text(L10n.text("stop", language: language))
                        }.frame(maxWidth: .infinity)
                    }
                    .buttonStyle(LegacyButtonStyle(palette: palette, kind: .danger))
                } else {
                    Button(action: startBatch) {
                        HStack(spacing: 8) {
                            Text(L10n.text("start", language: language))
                            Image(systemName: "arrow.right").font(.system(size: 15, weight: .medium))
                        }.frame(maxWidth: .infinity)
                    }
                    .buttonStyle(LegacyButtonStyle(palette: palette, kind: .primary))
                    .disabled(pendingJobs.isEmpty || otherWindowRunning)
                }
                Button(action: openOutput) {
                    HStack(spacing: 7) {
                        Image(systemName: "folder").font(.system(size: 15))
                        Text(L10n.text("openOutput", language: language))
                    }.frame(maxWidth: .infinity)
                }
                .buttonStyle(LegacyButtonStyle(palette: palette, kind: .quiet))
                .disabled(outputURL == nil)
            }
            .padding(.top, 14)
        }
        .padding(EdgeInsets(top: 24, leading: 19, bottom: 18, trailing: 19))
        .overlay(alignment: .leading) { Rectangle().fill(palette.border).frame(width: 1) }
    }

    private var outputOption: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(L10n.text("output", language: language)).legacyFont(11).foregroundColor(palette.secondary)
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    Text(store.settings.outputDirectory.isEmpty
                         ? L10n.text("sameFolder", language: language)
                         : store.settings.outputDirectory)
                        .legacyFont(12, weight: .medium).lineLimit(1).truncationMode(.middle)
                    Spacer(minLength: 0)
                    Image(systemName: "folder").font(.system(size: 15)).foregroundColor(palette.secondary)
                }
                Text(L10n.text(store.settings.outputDirectory.isEmpty ? "sameFolderHint" : "customFolderHint", language: language))
                    .legacyFont(11).foregroundColor(palette.secondary).fixedSize(horizontal: false, vertical: true)
                settingsEntry("output") {
                    Text(L10n.text("changeLocation", language: language))
                }
                .buttonStyle(LegacyButtonStyle(palette: palette, kind: .link, compact: true))
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(palette.surface, in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(palette.border, lineWidth: 1))
        }
    }

    private var qualityOption: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(L10n.text("quality", language: language)).legacyFont(11).foregroundColor(palette.secondary)
            HStack(spacing: 2) {
                qualitySegment(.compact)
                qualitySegment(.balanced)
                qualitySegment(.high)
            }
            .frame(height: 32)
            .padding(4)
            .background(palette.surface, in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(palette.border, lineWidth: 1))
            VStack(alignment: .leading, spacing: 3) {
                Text(qualityDescription).legacyFont(10.5).foregroundColor(palette.secondary)
                Text(L10n.text("copyHint", language: language)).legacyFont(10.5).foregroundColor(palette.secondary)
            }
            settingsEntry("quality") {
                HStack(spacing: 7) {
                    Text(L10n.text("qualitySettings", language: language))
                    Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                }
            }
            .buttonStyle(LegacyButtonStyle(palette: palette, kind: .link, compact: true))
        }
    }

    private func qualitySegment(_ quality: Mp3Quality) -> some View {
        let selected = store.settings.bitrate == 0 && store.settings.quality == quality
        let title = quality == .compact ? L10n.text("compact", language: language)
            : quality == .balanced ? L10n.text("balanced", language: language)
            : L10n.text("high", language: language)
        return Button {
            if let error = store.update({ $0.quality = quality; $0.bitrate = 0 }) {
                showError(L10n.format("saveFailed", language: language, error))
            }
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(selected ? palette.blueSoft : (hoveringQuality == quality ? palette.hover : .clear))
                Text(title).legacyFont(10.5, weight: selected ? .semibold : .medium)
                    .foregroundColor(selected ? palette.blueText : palette.secondary)
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .padding(.horizontal, 2)
            }
            .frame(maxWidth: .infinity, minHeight: 32)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contentShape(Rectangle())
        .onHover { hoveringQuality = $0 ? quality : (hoveringQuality == quality ? nil : hoveringQuality) }
    }

    private var keysOption: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(L10n.text("keySignIn", language: language)).legacyFont(11).foregroundColor(palette.secondary)
            HStack(spacing: 8) {
                Circle().fill(palette.secondary).frame(width: 6, height: 6)
                Text(L10n.text("qqAuto", language: language)).legacyFont(11)
            }
            settingsEntry("keys") {
                HStack(spacing: 7) {
                    Text(L10n.text("manageKeys", language: language))
                    Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                }
            }
            .buttonStyle(LegacyButtonStyle(palette: palette, kind: .link, compact: true))
        }
    }

    private var footerText: String {
        if running {
            return L10n.format("convertingFile", language: language, batchIndex, batchTotal, currentName)
        }
        if !notice.isEmpty { return notice }
        if jobs.isEmpty { return L10n.text("noFiles", language: language) }
        let done = jobs.filter { $0.state == .done }.count
        let failed = jobs.filter { $0.state == .failed }.count
        let waiting = jobs.filter { $0.state == .waiting }.count
        var summary = L10n.format("batchSummary", language: language, done, failed, waiting)
        let skipped = jobs.filter { $0.state == .skipped }.count
        let canceled = jobs.filter { $0.state == .canceled }.count
        if skipped + canceled > 0 { summary += L10n.format("extraSummary", language: language, skipped, canceled) }
        return summary
    }

    private var currentName: String {
        jobs.first(where: { $0.state == .converting })?.name ?? ""
    }

    private var qualityDescription: String {
        if store.settings.bitrate != 0 { return "\(store.settings.bitrate) kbps · CBR" }
        switch store.settings.quality {
        case .high: return L10n.text("highQuality", language: language)
        case .balanced: return L10n.text("balancedQuality", language: language)
        case .compact: return L10n.text("compactQuality", language: language)
        }
    }

    private var outputURL: URL? {
        if !store.settings.outputDirectory.isEmpty { return URL(fileURLWithPath: store.settings.outputDirectory) }
        return jobs.first(where: { $0.state == .done })?.output?.deletingLastPathComponent()
    }
}

extension MainView {
    private func pickSources() {
        let panel = NSOpenPanel()
        panel.title = L10n.text("selectSources", language: language)
        panel.prompt = L10n.text("select", language: language)
        panel.message = L10n.text("selectHint", language: language)
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.canCreateDirectories = false
        panel.treatsFilePackagesAsDirectories = false
        guard panel.runModal() == .OK else { return }
        ingest(panel.urls)
    }

    private func ingest(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        let id = UUID()
        importTasks[id] = Task {
            defer { importTasks[id] = nil }
            let scanned = await Task.detached(priority: .userInitiated) {
                SourceScanner.scan(urls)
            }.value
            guard !Task.isCancelled else { return }
            let outcome = SourceScanner.merge(scanned, into: &jobs, knownPaths: &jobPaths, language: language)
            if outcome.added > 0 { notice = "" }
            if let failed = scanned.failedItem {
                showError(L10n.format("readFailed", language: language, failed.name, failed.detail))
            } else if scanned.scannedDirectory && outcome.directoryAdded == 0 && outcome.added == 0 {
                notice = L10n.text("noSupportedFiles", language: language)
            }
        }
    }

    private func removeSelected() {
        guard !running, let selectedID else { return }
        if let job = jobs.first(where: { $0.id == selectedID }) {
            jobPaths.remove(job.source.path)
        }
        jobs.removeAll { $0.id == selectedID }
        self.selectedID = nil
    }

    private func remove(_ job: ConversionJob) {
        guard !running else { return }
        jobPaths.remove(job.source.path)
        jobs.removeAll { $0.id == job.id }
        if selectedID == job.id { selectedID = nil }
    }

    private func clearQueue() {
        guard !running else { return }
        jobs.removeAll()
        jobPaths.removeAll()
        selectedID = nil
        notice = ""
    }

    private func redo(_ job: ConversionJob) {
        guard !running else { return }
        job.state = .waiting
        job.note = ""
        job.output = nil
        notice = ""
    }

    private func startBatch() {
        guard !running else { return }
        let pending = pendingJobs
        guard !pending.isEmpty else {
            notice = jobs.isEmpty ? L10n.text("noFiles", language: language) : L10n.text("allDone", language: language)
            return
        }
        let batchID = UUID()
        guard store.acquireBatch(batchID) else {
            notice = L10n.text("batchBusy", language: language)
            return
        }
        let snapshot = store.settings
        let claimedOutputs = BatchOutputs()
        batchTotal = pending.count
        batchIndex = 0
        progress = 0
        notice = ""
        task = Task {
            defer {
                task = nil
                store.releaseBatch(batchID)
            }
            for (index, job) in pending.enumerated() {
                if Task.isCancelled { break }
                batchIndex = index + 1
                job.state = .converting
                job.note = ""
                job.output = nil
                do {
                    let destination = snapshot.outputDirectory.isEmpty
                        ? job.source.deletingLastPathComponent()
                        : URL(fileURLWithPath: snapshot.outputDirectory, isDirectory: true)
                    let result = try await ConversionService.shared.convert(
                        source: job.source, outputDirectory: destination, settings: snapshot,
                        claimedOutputs: claimedOutputs
                    )
                    job.state = .done
                    job.note = result.detail
                    job.output = result.output
                } catch {
                    if Task.isCancelled || isCanceled(error) {
                        job.state = .canceled
                    } else {
                        job.state = .failed
                        job.note = error.localizedDescription
                    }
                }
                progress = Double(index + 1) / Double(pending.count)
            }
            if Task.isCancelled {
                for job in pending where job.state == .waiting { job.state = .canceled }
            }
        }
    }

    private func openSettings(page: String = "appearance") {
        SettingsWindowController.show(settings: store, page: page)
    }

    private func openOutput() {
        guard let url = outputURL else { notice = L10n.text("noOutput", language: language); return }
        guard FileManager.default.fileExists(atPath: url.path) else { notice = L10n.text("noOutput", language: language); return }
        NSWorkspace.shared.open(url)
    }

    private func reveal(_ url: URL) { NSWorkspace.shared.activateFileViewerSelecting([url]) }

    private func showError(_ message: String) {
        notice = L10n.error(message, language: language)
        showingError = true
    }

    private func refreshUnsupportedNotes() {
        for job in jobs where job.state == .skipped {
            job.note = L10n.text("unsupported", language: language) + job.source.pathExtension
        }
    }
}

private struct JobRow: View {
    @ObservedObject var job: ConversionJob
    let language: AppLanguage
    let selected: Bool
    let palette: ToMP3Palette

    var body: some View {
        GeometryReader { geometry in
            let contentWidth = max(geometry.size.width - 24, 0)
            let nameWidth = max(160, (contentWidth - 104) * 1.4 / 2.9)
            let fixedNameWidth = nameWidth + 1
            HStack(spacing: 0) {
                HStack(spacing: 9) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(FormatCatalog.isVideo(job.source) ? palette.surface : palette.blueSoft)
                            .frame(width: 28, height: 31)
                        Image(systemName: FormatCatalog.isVideo(job.source) ? "film" : "music.note")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(FormatCatalog.isVideo(job.source) ? palette.secondary : palette.blueText)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(job.name).legacyFont(12, weight: .medium).lineLimit(1).help(job.name)
                        Text(job.folder).legacyFont(10.5).foregroundColor(palette.secondary).lineLimit(1).help(job.folder)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.leading, 12)
                .padding(.trailing, 12)
                .frame(width: fixedNameWidth, alignment: .leading)
                HStack(spacing: 6) {
                    statusGlyph
                    Text(L10n.state(job.state, language: language))
                        .legacyFont(11).foregroundColor(statusColor).lineLimit(1)
                }
                .padding(.leading, 12)
                .padding(.trailing, 12)
                .frame(width: 104, alignment: .leading)
                Text(L10n.error(job.note, language: language))
                    .legacyFont(11)
                    .foregroundColor(job.state == .failed ? palette.danger : palette.secondary)
                    .lineLimit(1).help(L10n.error(job.note, language: language))
                    .padding(.leading, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 12)
            .frame(width: geometry.size.width, height: geometry.size.height)
            .background(selected ? palette.blueSoft : palette.card)
            .contentShape(Rectangle())
        }
    }

    @ViewBuilder
    private var statusGlyph: some View {
        switch job.state {
        case .done:
            Image(systemName: "checkmark.circle").font(.system(size: 12)).foregroundColor(palette.success)
        case .failed:
            Image(systemName: "exclamationmark.circle").font(.system(size: 12)).foregroundColor(palette.danger)
        case .canceled:
            Image(systemName: "stop.circle").font(.system(size: 12)).foregroundColor(palette.secondary)
        default:
            Image(systemName: "clock").font(.system(size: 12)).foregroundColor(palette.text)
        }
    }

    private var statusColor: Color {
        switch job.state {
        case .done: palette.success
        case .failed: palette.danger
        default: palette.text
        }
    }
}
