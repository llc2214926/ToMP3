import AppKit
import Combine
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: SettingsStore
    @Environment(\.colorScheme) private var colorScheme
    @State private var loginState = "notChecked"
    @State private var loginGuideExpanded = false
    @State private var hoveredNav = ""
    @State private var hoveredTheme: AppAppearance?
    @State private var hoveredQuality: Mp3Quality?
    @State private var hoveredChoice = ""
    @FocusState private var focusedNavigation: String?
    @FocusState private var focusedChoice: String?
    @State private var saveError = ""

    private var language: AppLanguage { store.settings.language }
    private var palette: ToMP3Palette { ToMP3Palette(colorScheme) }
    private var page: String { store.activeSettingsPage }

    var body: some View {
        VStack(spacing: 0) {
            settingsTitlebar
                .frame(height: 54)
                .background(UnifiedTitlebarRegions())
                .background(palette.card)
                .overlay(alignment: .bottom) { Rectangle().fill(palette.border).frame(height: 1) }
            HStack(spacing: 0) {
                sidebar.frame(width: 158)
                Rectangle().fill(palette.border).frame(width: 1)
                ScrollView(.vertical) {
                    pageContent
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(EdgeInsets(top: 25, leading: 25, bottom: 18, trailing: 25))
                }
                .background(palette.card)
            }
            footer
        }
        .frame(minWidth: 700, minHeight: 530)
        .background(palette.card)
        .foregroundColor(palette.text)
        .tint(palette.primary)
        .font(.custom("PingFang SC", size: 13))
        .preferredColorScheme(store.settings.appearance.colorScheme)
        .background(WindowChrome(initialSize: NSSize(width: 760, height: 556),
                                 minimumSize: NSSize(width: 700, height: 530),
                                 title: L10n.text("settingsTitle", language: language),
                                 appearance: store.settings.appearance.nsAppearance,
                                 backgroundColor: NSColor(palette.card)))
        .ignoresSafeArea(.container, edges: .top)
    }
}

private extension SettingsView {
    private var settingsTitlebar: some View {
        Text(L10n.text("settingsTitle", language: language))
            .legacyFont(16, weight: .semibold)
            .lineLimit(1)
            .padding(.horizontal, 100)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .allowsHitTesting(false)
    }
    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 5) {
                navButton("appearance", "appearanceLanguage", "sun.max")
                navButton("output", "output", "folder")
                navButton("quality", "quality", "slider.horizontal.3")
                navButton("keys", "keys", "key")
            }
            Spacer()
            Text(L10n.text("preferencesRemembered", language: language))
                .legacyFont(10.5).foregroundColor(palette.secondary)
                .padding(.horizontal, 8).padding(.bottom, 14)
        }
        .padding(EdgeInsets(top: 18, leading: 11, bottom: 0, trailing: 11))
        .frame(maxHeight: .infinity)
        .background(palette.surface)
    }

    private func navButton(_ id: String, _ title: String, _ symbol: String) -> some View {
        let selected = page == id
        return Button {
            store.activeSettingsPage = id
        } label: {
            HStack(spacing: 9) {
                Image(systemName: symbol).font(.system(size: 16, weight: .regular)).frame(width: 16)
                Text(L10n.text(title, language: language)).legacyFont(12, weight: selected ? .semibold : .regular)
                Spacer(minLength: 0)
            }
            .foregroundColor(selected ? palette.blueText : palette.secondary)
            .padding(.horizontal, 11).frame(height: 40)
            .background(selected ? palette.blueSoft : (hoveredNav == id ? palette.hover : .clear),
                        in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9)
                .stroke(focusedNavigation == id ? palette.primary : .clear, lineWidth: 2).padding(2))
            .contentShape(RoundedRectangle(cornerRadius: 9))
            .onHover { hoveredNav = $0 ? id : "" }
        }
        .buttonStyle(.plain)
        .focused($focusedNavigation, equals: id)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder
    private var pageContent: some View {
        switch page {
        case "output": outputPage
        case "quality": qualityPage
        case "keys": keysPage
        default: appearancePage
        }
    }
}

private extension SettingsView {
    private var appearancePage: some View {
        VStack(alignment: .leading, spacing: 16) {
            pageHeading("appearanceTitle", "appearanceHint")
            Text(L10n.text("theme", language: language)).legacyFont(11, weight: .medium)
            HStack(spacing: 0) {
                themeCard(.light).padding(.trailing, 5)
                themeCard(.dark).padding(.horizontal, 5)
                themeCard(.system).padding(.leading, 5)
            }
            Divider().overlay(palette.border)
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(L10n.text("language", language: language)).legacyFont(11, weight: .medium)
                    Text(L10n.text("languageHint", language: language)).legacyFont(10.5).foregroundColor(palette.secondary)
                }
                Spacer(minLength: 8)
                SettingsDropdown(
                    label: L10n.text("language", language: language),
                    title: L10n.text(language == .chinese ? "chinese" : "english", language: language),
                    width: 148,
                    palette: palette,
                    options: AppLanguage.allCases.map { value in
                        SettingsDropdownOption(
                            id: value == .chinese ? "chinese" : "english",
                            title: L10n.text(value == .chinese ? "chinese" : "english", language: language),
                            selected: language == value,
                            action: { save { $0.language = value } }
                        )
                    }
                )
            }
            .padding(.bottom, 13)
            Rectangle().fill(palette.border).frame(height: 1)
            informationCard("systemHint", symbol: "info.circle")
        }
    }

    private func themeCard(_ appearance: AppAppearance) -> some View {
        let selected = store.settings.appearance == appearance
        let hovered = hoveredTheme == appearance
        let label = L10n.text(appearance == .light ? "light" : appearance == .dark ? "dark" : "system", language: language)
        return Button {
            save { $0.appearance = appearance }
        } label: {
            VStack(spacing: 9) {
                themePreview(appearance)
                    .frame(height: 71)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(themePreviewBorder(appearance), lineWidth: 1))
                Text(label).legacyFont(11).foregroundColor(palette.text).frame(maxWidth: .infinity)
            }
            .padding(10)
            .background(hovered && !selected ? palette.hover : palette.card,
                        in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9)
                .stroke(selected ? palette.primary : palette.border, lineWidth: 1))
            .overlay(RoundedRectangle(cornerRadius: 9)
                .stroke(focusedChoice == "theme-\(appearance)" ? palette.primary : .clear, lineWidth: 2).padding(2))
            .contentShape(RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(.plain)
        .focused($focusedChoice, equals: "theme-\(appearance)")
        .onHover { hoveredTheme = $0 ? appearance : nil }
        .frame(maxWidth: .infinity)
    }

    private func themePreviewBorder(_ appearance: AppAppearance) -> Color {
        switch appearance {
        case .light: Color(hex: 0xD5DBE5)
        case .dark: Color(hex: 0x3B4557)
        case .system: Color(hex: 0xA5B1C3)
        }
    }

    @ViewBuilder
    private func themePreview(_ appearance: AppAppearance) -> some View {
        let light = Color(hex: 0xEEF1F7)
        let dark = Color(hex: 0x1B202A)
        let lightBar = Color(hex: 0xACBAD0)
        let darkBar = Color(hex: 0x657892)
        let lightCard = Color.white
        let darkCard = Color(hex: 0x303848)
        switch appearance {
        case .light:
            previewSingle(background: light, bar: lightBar, card: lightCard, cardBorder: Color(hex: 0xDBE1EC))
        case .dark:
            previewSingle(background: dark, bar: darkBar, card: darkCard, cardBorder: Color(hex: 0x424B5D))
        case .system:
            ZStack(alignment: .topLeading) {
                HStack(spacing: 0) { light; dark }
                VStack(alignment: .leading, spacing: 8) {
                    RoundedRectangle(cornerRadius: 2).fill(lightBar).frame(width: 32, height: 4)
                    HStack(spacing: 0) { lightCard; darkCard }
                        .frame(height: 34)
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                }
                .padding(9)
            }
        }
    }

    private func previewSingle(background: Color, bar: Color, card: Color, cardBorder: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            RoundedRectangle(cornerRadius: 2).fill(bar).frame(width: 32, height: 4)
            RoundedRectangle(cornerRadius: 3).fill(card)
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(cardBorder, lineWidth: 1))
                .frame(height: 34)
        }
        .padding(9).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(background)
    }
}

private extension SettingsView {
    private var outputPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            pageHeading("outputSettings", "outputHint")
                .padding(.bottom, 4)
            choiceCard("sameFolder", "sameFolderHint", selected: store.settings.outputDirectory.isEmpty) {
                save { $0.outputDirectory = "" }
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 10) {
                    Button(action: chooseOutput) {
                        HStack(alignment: .top, spacing: 7) {
                            radioMark(selected: !store.settings.outputDirectory.isEmpty).padding(.top, 2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(L10n.text("customFolder", language: language))
                                    .legacyFont(11, weight: .medium).foregroundColor(palette.text)
                                Text(L10n.text("customFolderHint", language: language))
                                    .legacyFont(10.5).foregroundColor(palette.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .buttonStyle(.plain)
                    .focused($focusedChoice, equals: "customFolder")
                    Button(L10n.text("select", language: language), action: chooseOutput)
                        .buttonStyle(LegacyButtonStyle(palette: palette, compact: true))
                }
                if !store.settings.outputDirectory.isEmpty {
                    Text(store.settings.outputDirectory).legacyFont(10.5).foregroundColor(palette.secondary)
                        .textSelection(.enabled).padding(.leading, 25)
                }
            }
            .padding(12)
            .background(store.settings.outputDirectory.isEmpty ? (hoveredChoice == "customFolder" ? palette.hover : palette.surface) : palette.blueSoft,
                        in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9)
                .stroke(store.settings.outputDirectory.isEmpty ? palette.border : palette.primary, lineWidth: 1))
            .overlay(RoundedRectangle(cornerRadius: 9)
                .stroke(focusedChoice == "customFolder" ? palette.primary : .clear, lineWidth: 2).padding(2))
            .onHover { hoveredChoice = $0 ? "customFolder" : "" }
            settingDivider
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(L10n.text("overwrite", language: language)).legacyFont(11, weight: .medium)
                    Text(L10n.text("overwriteHint", language: language)).legacyFont(10.5).foregroundColor(palette.secondary)
                }
                Spacer(minLength: 8)
                Text(L10n.text("overwriteValue", language: language)).legacyFont(10.5).foregroundColor(palette.secondary)
            }
            .padding(.bottom, 13)
            settingDivider
            informationCard("outputProtection", symbol: "info.circle")
        }
    }
}

private extension SettingsView {
    private var qualityPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            pageHeading("qualitySettings", "qualityHint")
            HStack(spacing: 0) {
                qualityCard(.compact, "compact", "compactDetail", "vbrCompact").padding(.trailing, 5)
                qualityCard(.balanced, "balancedCard", "balancedDetail", "vbrBalanced").padding(.horizontal, 4)
                qualityCard(.high, "highCard", "highDetail", "vbrHigh", recommended: true).padding(.leading, 5)
            }
            Text(L10n.text("vbrHint", language: language)).legacyFont(10.5)
                .foregroundColor(palette.secondary).fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(L10n.text("bitrate", language: language)).legacyFont(11, weight: .medium)
                    Text(L10n.text("bitrateHint", language: language)).legacyFont(10.5).foregroundColor(palette.secondary)
                }
                Spacer(minLength: 8)
                SettingsDropdown(
                    label: L10n.text("bitrate", language: language),
                    title: store.settings.bitrate == 0
                        ? L10n.text("useVbr", language: language)
                        : "\(store.settings.bitrate) kbps · CBR",
                    width: 170,
                    palette: palette,
                    options: [0, 128, 192, 256, 320].map { rate in
                        SettingsDropdownOption(
                            id: "\(rate)",
                            title: rate == 0 ? L10n.text("useVbr", language: language) : "\(rate) kbps · CBR",
                            selected: store.settings.bitrate == rate,
                            action: { save { $0.bitrate = rate } }
                        )
                    }
                )
            }
            .padding(.bottom, 13)
            settingDivider
            informationCard("copyLossyHint", symbol: "info.circle")
        }
    }

    private func qualityCard(_ quality: Mp3Quality, _ title: String, _ detail: String, _ vbr: String,
                             recommended: Bool = false) -> some View {
        let selected = store.settings.bitrate == 0 && store.settings.quality == quality
        let hovered = hoveredQuality == quality
        return Button {
            save { $0.quality = quality; $0.bitrate = 0 }
        } label: {
            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .top, spacing: 4) {
                    Text(L10n.text(title, language: language)).legacyFont(12, weight: .semibold)
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    if selected {
                        Image(systemName: "checkmark.circle").font(.system(size: 13)).foregroundColor(palette.primary)
                    }
                }
                Text(L10n.text(detail, language: language)).legacyFont(10.5).foregroundColor(palette.secondary).lineLimit(2)
                Text(L10n.text(vbr, language: language)).legacyFont(10.5).foregroundColor(palette.secondary)
                if recommended {
                    Text(L10n.text("defaultQuality", language: language)).legacyFont(10)
                        .foregroundColor(palette.blueText).lineLimit(1).minimumScaleFactor(0.8)
                } else {
                    Text(" ").legacyFont(10)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 11).padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 116, alignment: .topLeading)
            .background(selected ? palette.blueSoft : (hovered ? palette.hover : palette.surface),
                        in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9)
                .stroke(selected ? palette.primary : palette.border, lineWidth: 1))
            .overlay(RoundedRectangle(cornerRadius: 9)
                .stroke(focusedChoice == "quality-\(quality.rawValue)" ? palette.primary : .clear, lineWidth: 2).padding(2))
            .contentShape(RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(.plain)
        .focused($focusedChoice, equals: "quality-\(quality.rawValue)")
        .onHover { hoveredQuality = $0 ? quality : nil }
    }

    private var keysPage: some View {
        VStack(alignment: .leading, spacing: 16) {
            pageHeading("keysTitle", "keysHint")
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "key.horizontal").font(.system(size: 16)).foregroundColor(palette.secondary)
                    Text(L10n.text("qqAuto", language: language)).legacyFont(12, weight: .semibold)
                    Spacer(minLength: 0)
                    Text(L10n.text(loginState, language: language)).legacyFont(10.5).foregroundColor(palette.secondary)
                        .padding(.horizontal, 7).padding(.vertical, 4)
                        .background(palette.surface, in: RoundedRectangle(cornerRadius: 5))
                }
                Text(L10n.text("qqExplanation", language: language)).legacyFont(10.5).foregroundColor(palette.secondary)
                if loginState == "loginAvailable" {
                    Text(L10n.text("loginDetail", language: language)).legacyFont(10.5).foregroundColor(palette.secondary)
                }
                HStack(spacing: 8) {
                    Button(action: checkLogin) {
                        HStack(spacing: 7) {
                            Image(systemName: "arrow.clockwise").font(.system(size: 13))
                            Text(L10n.text("checkLogin", language: language))
                        }
                    }
                    .buttonStyle(LegacyButtonStyle(palette: palette, compact: true))
                    Button(L10n.text("loginHelp", language: language)) { loginGuideExpanded.toggle() }
                        .buttonStyle(LegacyButtonStyle(palette: palette, kind: .quiet, compact: true))
                }
                if loginGuideExpanded {
                    Text(L10n.text("loginGuide", language: language)).legacyFont(10.5)
                        .foregroundColor(palette.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(14)
            .background(palette.card, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(palette.border, lineWidth: 1))
            informationCard("keyPrivacy", symbol: "info.circle")
        }
    }

    private var footer: some View {
        VStack(spacing: saveError.isEmpty ? 0 : 6) {
            if !saveError.isEmpty {
                Text(saveError).legacyFont(10.5).foregroundColor(palette.danger)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Button(L10n.text("resetPage", language: language), action: resetCurrentPage)
                    .buttonStyle(LegacyButtonStyle(palette: palette, kind: .link, compact: true))
                Spacer()
                Text(L10n.text("settingsSaved", language: language)).legacyFont(10.5)
                    .foregroundColor(palette.secondary)
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 8)
        .background(palette.card)
        .overlay(alignment: .top) { Rectangle().fill(palette.border).frame(height: 1) }
    }
}

private extension SettingsView {
    private func pageHeading(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L10n.text(title, language: language)).legacyFont(17, weight: .semibold)
            Text(L10n.text(subtitle, language: language)).legacyFont(11).foregroundColor(palette.secondary)
                .lineSpacing(2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.bottom, 2)
    }

    private func informationCard(_ key: String, symbol: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: symbol).font(.system(size: 14)).foregroundColor(palette.secondary).padding(.top, 2)
            Text(L10n.text(key, language: language)).legacyFont(10.5).foregroundColor(palette.secondary)
                .lineSpacing(2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 8))
    }

    private var settingDivider: some View {
        Rectangle().fill(palette.border).frame(height: 1)
    }

    private func radioMark(selected: Bool) -> some View {
        Circle().stroke(selected ? palette.primary : palette.secondary, lineWidth: selected ? 1.5 : 1)
            .frame(width: 14, height: 14)
            .overlay(Circle().fill(selected ? palette.primary : .clear).frame(width: 8, height: 8))
    }

    private func choiceCard(_ title: String, _ subtitle: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 7) {
                Circle().stroke(selected ? palette.primary : palette.secondary, lineWidth: selected ? 1.5 : 1)
                    .frame(width: 14, height: 14)
                    .overlay(Circle().fill(selected ? palette.primary : .clear).frame(width: 8, height: 8))
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.text(title, language: language)).legacyFont(11, weight: .medium).foregroundColor(palette.text)
                    Text(L10n.text(subtitle, language: language)).legacyFont(10.5).foregroundColor(palette.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(selected ? palette.blueSoft : (hoveredChoice == title ? palette.hover : palette.surface),
                        in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9)
                .stroke(selected ? palette.primary : palette.border, lineWidth: 1))
            .overlay(RoundedRectangle(cornerRadius: 9)
                .stroke(focusedChoice == "choice-\(title)" ? palette.primary : .clear, lineWidth: 2).padding(2))
            .contentShape(RoundedRectangle(cornerRadius: 9))
        }
        .buttonStyle(.plain)
        .focused($focusedChoice, equals: "choice-\(title)")
        .onHover { hoveredChoice = $0 ? title : "" }
    }
}

private extension SettingsView {
    private func save(_ mutation: (inout AppSettings) -> Void) {
        if let error = store.update(mutation) {
            saveError = L10n.format("saveFailed", language: language, error)
        } else {
            saveError = ""
        }
    }

    private func resetCurrentPage() {
        switch page {
        case "output": save { $0.outputDirectory = "" }
        case "quality": save { $0.quality = .high; $0.bitrate = 0 }
        case "appearance": save { $0.appearance = .system; $0.language = .chinese }
        case "keys":
            loginState = "notChecked"
            loginGuideExpanded = false
            saveError = ""
        default: break
        }
    }

    private func chooseOutput() {
        let panel = NSOpenPanel()
        panel.title = L10n.text("selectOutput", language: language)
        panel.prompt = L10n.text("chooseFolder", language: language)
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url { save { $0.outputDirectory = url.path } }
    }

    private func checkLogin() {
        guard loginState != "checking" else { return }
        loginState = "checking"
        saveError = ""
        Task {
            do {
                try await ConversionService.shared.checkQQLogin(language: language)
                loginState = "loginAvailable"
                saveError = ""
            } catch {
                loginState = "notChecked"
                saveError = L10n.error(error.localizedDescription, language: language)
            }
        }
    }
}

struct AboutView: View {
    @EnvironmentObject private var store: SettingsStore
    @Environment(\.colorScheme) private var colorScheme
    private var language: AppLanguage { store.settings.language }
    private var palette: ToMP3Palette { ToMP3Palette(colorScheme) }
    private var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "" }
    private var build: String { Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "" }

    var body: some View {
        VStack(spacing: 0) {
            Text(L10n.text("about", language: language))
                .legacyFont(16, weight: .semibold)
                .lineLimit(1)
                .padding(.horizontal, 90)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .allowsHitTesting(false)
                .background(UnifiedTitlebarRegions(allowsZoom: false))
            VStack(spacing: 12) {
                Image(nsImage: NSImage(contentsOfFile: Bundle.main.resourceURL!
                    .appendingPathComponent("Assets/icon.png").path) ?? NSImage())
                    .resizable().frame(width: 88, height: 88)
                Text("ToMP3").legacyFont(28, weight: .semibold)
                Text(L10n.format("versionLine", language: language, version, build))
                    .legacyFont(11).foregroundColor(palette.secondary)
                Text(L10n.text("aboutSubtitle", language: language)).legacyFont(15)
                Text(L10n.text("aboutDescription", language: language))
                    .legacyFont(11).foregroundColor(palette.secondary).multilineTextAlignment(.center)
                    .lineSpacing(5).fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 8) {
                    Text(L10n.format("aboutPlatform", language: language, FormatCatalog.count))
                        .legacyFont(11).foregroundColor(palette.secondary)
                    Text(L10n.text("bundledTools", language: language))
                        .legacyFont(11).foregroundColor(palette.secondary).multilineTextAlignment(.center)
                    Text(L10n.text("mp3Lossy", language: language))
                        .legacyFont(11).foregroundColor(palette.secondary).multilineTextAlignment(.center)
                }
                .padding(14)
                .frame(maxWidth: .infinity)
                .background(palette.surface, in: RoundedRectangle(cornerRadius: 10))
                Button(L10n.text("closeWindow", language: language)) { NSApp.keyWindow?.performClose(nil) }
                    .buttonStyle(LegacyButtonStyle(palette: palette, kind: .primary))
                    .frame(width: 112)
            }
            .padding(EdgeInsets(top: 12, leading: 28, bottom: 28, trailing: 28))
            .frame(width: 420)
        }
        .background(palette.card)
        .foregroundColor(palette.text)
        .preferredColorScheme(store.settings.appearance.colorScheme)
        .background(WindowChrome(initialSize: NSSize(width: 420, height: 536),
                                 minimumSize: NSSize(width: 420, height: 500),
                                 title: L10n.text("about", language: language),
                                 appearance: store.settings.appearance.nsAppearance,
                                 backgroundColor: NSColor(palette.card),
                                 fixedWidthOnly: true))
        .ignoresSafeArea(.container, edges: .top)
    }
}

private final class EscapeClosableWindow: UnifiedWindow {
    override func cancelOperation(_ sender: Any?) {
        performClose(nil)
    }
}

@MainActor
final class SettingsWindowController: NSWindowController {
    private static var shared: SettingsWindowController?
    private var observation: AnyCancellable?

    static func show(settings: SettingsStore, page: String? = nil) {
        if let page { settings.activeSettingsPage = page }
        let controller = shared ?? {
            let created = SettingsWindowController(settings: settings)
            shared = created
            return created
        }()
        if let window = controller.window, window.isMiniaturized {
            window.deminiaturize(nil)
        }
        controller.showWindow(nil)
        controller.window?.makeKeyAndOrderFront(nil)
    }

    init(settings: SettingsStore) {
        let window = EscapeClosableWindow(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 556),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        window.title = L10n.text("settingsTitle", language: settings.settings.language)
        window.minSize = NSSize(width: 700, height: 530)
        window.isReleasedWhenClosed = false
        UnifiedWindowStyle.apply(window, title: L10n.text("settingsTitle", language: settings.settings.language),
                                 appearance: settings.settings.appearance.nsAppearance,
                                 backgroundColor: NSColor(ToMP3Palette(settings.settings.appearance.resolvedColorScheme).card))
        let hosting = NSHostingController(
            rootView: SettingsView().environmentObject(settings)
        )
        if #available(macOS 13.0, *) { hosting.sizingOptions = [] }
        window.contentViewController = hosting
        window.setContentSize(NSSize(width: 760, height: 556))
        window.center()
        super.init(window: window)
        observation = settings.$settings.sink { [weak window] updated in
            window?.appearance = updated.appearance.nsAppearance
            window?.title = L10n.text("settingsTitle", language: updated.language)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

@MainActor
final class AboutWindowController: NSWindowController {
    private static var shared: AboutWindowController?
    private var observation: AnyCancellable?

    static func show(settings: SettingsStore) {
        let controller = shared ?? {
            let created = AboutWindowController(settings: settings)
            shared = created
            return created
        }()
        controller.showWindow(nil)
        controller.window?.makeKeyAndOrderFront(nil)
    }

    init(settings: SettingsStore) {
        let window = EscapeClosableWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 536),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        window.title = L10n.text("about", language: settings.settings.language)
        window.isReleasedWhenClosed = false
        UnifiedWindowStyle.apply(window, title: L10n.text("about", language: settings.settings.language),
                                 appearance: settings.settings.appearance.nsAppearance,
                                 backgroundColor: NSColor(ToMP3Palette(settings.settings.appearance.resolvedColorScheme).card))
        window.contentViewController = NSHostingController(
            rootView: AboutView().environmentObject(settings)
        )
        window.center()
        super.init(window: window)
        observation = settings.$settings.sink { [weak window] updated in
            window?.appearance = updated.appearance.nsAppearance
            window?.title = L10n.text("about", language: updated.language)
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

private struct SettingsDropdownOption: Identifiable {
    let id: String
    let title: String
    let selected: Bool
    let action: () -> Void
}

private struct SettingsDropdown: View {
    let label: String
    let title: String
    let width: CGFloat
    let palette: ToMP3Palette
    let options: [SettingsDropdownOption]
    @State private var isPresented = false
    @State private var hoveredOption: String?
    @FocusState private var isFocused: Bool
    @FocusState private var focusedOption: String?

    var body: some View {
        Button { isPresented.toggle() } label: {
            HStack(spacing: 8) {
                Text(title).lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .semibold))
            }
            .legacyFont(11).foregroundColor(palette.text)
            .padding(.horizontal, 10).frame(width: width, height: 34)
            .background(palette.surface, in: RoundedRectangle(cornerRadius: 7))
            .overlay(RoundedRectangle(cornerRadius: 7)
                .stroke(isFocused || isPresented ? palette.primary : palette.border, lineWidth: isFocused ? 2 : 1))
            .contentShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
        .focused($isFocused)
        .accessibilityLabel(label)
        .accessibilityValue(title)
        .onMoveCommand { direction in
            if direction == .down || direction == .up { isPresented = true }
        }
        .onChange(of: isPresented) { shown in
            if !shown {
                hoveredOption = nil
                isFocused = true
            }
        }
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            VStack(spacing: 3) {
                ForEach(options) { option in
                    Button {
                        option.action()
                        isPresented = false
                    } label: {
                        HStack(spacing: 8) {
                            Text(option.title).lineLimit(1)
                            Spacer(minLength: 4)
                            if option.selected {
                                Image(systemName: "checkmark").font(.system(size: 10, weight: .semibold))
                            }
                        }
                        .legacyFont(11)
                        .foregroundColor(option.selected ? palette.blueText : palette.text)
                        .padding(.horizontal, 9)
                        .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
                        .background(option.selected ? palette.blueSoft
                            : (hoveredOption == option.id ? palette.hover : .clear),
                            in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6)
                            .stroke(focusedOption == option.id ? palette.primary : .clear, lineWidth: 2).padding(1))
                        .contentShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .focused($focusedOption, equals: option.id)
                    .accessibilityLabel(option.title)
                    .accessibilityAddTraits(option.selected ? .isSelected : [])
                    .onHover { hovering in
                        hoveredOption = hovering ? option.id
                            : (hoveredOption == option.id ? nil : hoveredOption)
                    }
                }
            }
            .padding(6)
            .frame(width: width)
            .background(palette.card, in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(palette.border, lineWidth: 1))
            .onAppear { focusedOption = options.first(where: \.selected)?.id ?? options.first?.id }
            .onMoveCommand { direction in
                guard direction == .down || direction == .up,
                      let index = options.firstIndex(where: { $0.id == focusedOption }) else { return }
                let next = min(max(index + (direction == .down ? 1 : -1), 0), options.count - 1)
                focusedOption = options[next].id
            }
            .onExitCommand { isPresented = false }
        }
    }
}
