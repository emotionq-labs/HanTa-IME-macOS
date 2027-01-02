import AppKit
import HanTaEngine
import SwiftUI

struct GeneralPane: View {
    @AppStorage(Preference.switchKey) private var switchKey = SwitchKey.shiftSpace.rawValue
    @AppStorage(Preference.showsModeIndicator) private var showsIndicator = true
    @AppStorage(Preference.safeMode) private var isSafe = false
    @State private var language = AppLanguage.chosen
    @State private var languageAtLaunch = AppLanguage.chosen

    var body: some View {
        Form {
            Section {
                Picker("general.switchKey", selection: $switchKey) {
                    Text(verbatim: "⇧ space").tag(SwitchKey.shiftSpace.rawValue)
                    Text("general.rightCommand").tag(SwitchKey.rightCommand.rawValue)
                }
                .pickerStyle(.radioGroup)
                if switchKey == SwitchKey.rightCommand.rawValue { Caption("general.rightCommand.note") }
                Toggle("general.indicator", isOn: $showsIndicator)
            }
            Section {
                Toggle("general.safeMode", isOn: $isSafe)
                Caption("general.safeMode.note")
            }
            Section {
                Picker("general.language", selection: $language) {
                    Text("general.language.system").tag(String?.none)
                    ForEach(AppLanguage.available, id: \.self) { Text(verbatim: AppLanguage.name(of: $0)).tag(Optional($0)) }
                }
                .onChange(of: language) { AppLanguage.chosen = $0 }
                if language != languageAtLaunch {
                    HStack {
                        Caption("general.language.note")
                        Spacer()
                        // macOS starts HanTa again at the next key press.
                        Button("general.restart") { NSApp.terminate(nil) }
                    }
                }
            }
        }
        .settingsForm()
    }
}

struct HanjaPane: View {
    @AppStorage(Preference.learnsHanja) private var learns = true
    @State private var asksToForget = false

    var body: some View {
        Form {
            Section {
                LabeledContent("hanja.key") { Text(verbatim: "⌥ ↩") }
                Caption("hanja.key.note")
            }
            Section {
                Toggle("hanja.learn", isOn: $learns)
                Caption("hanja.learn.note")
                Button("hanja.forget") { asksToForget = true }
                    .confirmationDialog("hanja.forget.question", isPresented: $asksToForget) {
                        Button("common.delete", role: .destructive) { HanjaStore.shared.forgetAll() }
                        Button("common.cancel", role: .cancel) {}
                    }
            }
        }
        .settingsForm()
    }
}

struct AppsPane: View {
    @AppStorage(Preference.remembersAppModes) private var remembers = true
    @State private var apps = AppEntry.all
    @State private var asksToForget = false

    var body: some View {
        Form {
            Section {
                Toggle("apps.remember", isOn: $remembers)
                Caption("apps.remember.note")
            }
            Section {
                if apps.isEmpty { Text("apps.empty").foregroundStyle(.secondary) }
                ForEach(apps) { app in
                    HStack {
                        Text(verbatim: app.name)
                        Spacer()
                        Text(app.mode == .hangul ? "mode.hangul" : "mode.latin").foregroundStyle(.secondary)
                        Button("common.delete") { ModeController.shared.forget(app.id) }
                            .accessibilityLabel(Text("apps.forget \(app.name)"))
                    }
                }
                if !apps.isEmpty {
                    Button("apps.forgetAll") { asksToForget = true }
                        .confirmationDialog("apps.forgetAll.question", isPresented: $asksToForget) {
                            Button("common.delete", role: .destructive) { ModeController.shared.forgetAllApps() }
                            Button("common.cancel", role: .cancel) {}
                        }
                }
            }
        }
        .settingsForm()
        .onAppear { apps = AppEntry.all }
        .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification).receive(on: RunLoop.main)) { _ in
            apps = AppEntry.all
        }
    }
}

private struct AppEntry: Identifiable {
    let id: String
    let name: String
    let mode: InputMode

    static var all: [AppEntry] {
        ModeController.shared.apps.modes
            .map { AppEntry(id: $0, name: name(of: $0), mode: $1) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private static func name(of id: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) else { return id }
        let name = FileManager.default.displayName(atPath: url.path)
        return name.hasSuffix(".app") ? String(name.dropLast(4)) : name
    }
}

struct AboutPane: View {
    private static let repository = "https://github.com/emotionq-labs/HanTa-IME-macOS"
    private static let unused: [LocalizedStringKey] = [
        "about.inputMonitoring", "about.accessibility", "about.network", "about.folders",
    ]

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: "한타 HanTa").font(.title2.bold())
                    Text("about.tagline")
                    Text("about.version \(version)").foregroundStyle(.secondary)
                }
            }
            Section("about.permissions") {
                ForEach(Self.unused.indices, id: \.self) { index in
                    LabeledContent(Self.unused[index]) { Text("about.notUsed") }
                }
            }
            Section {
                link("about.releases", "/releases")
                link("about.source", "")
                link("about.license", "#readme")
                link("about.hanjaData", "/blob/develop/NOTICE")
            } footer: {
                Caption(verbatim: "Copyright (C) 2026 EmotionQ Labs. MIT OR Apache-2.0")
            }
        }
        .settingsForm()
    }

    /// Opens in the browser: HanTa itself never uses the network.
    private func link(_ title: LocalizedStringKey, _ path: String) -> some View {
        Link(title, destination: URL(string: Self.repository + path)!)
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }
}

private struct Caption: View {
    private let text: Text

    init(_ key: LocalizedStringKey) { text = Text(key) }
    init(verbatim: String) { text = Text(verbatim: verbatim) }

    var body: some View {
        text.font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
}

private extension View {
    func settingsForm() -> some View {
        formStyle(.grouped).frame(maxHeight: 560).fixedSize(horizontal: false, vertical: true)
    }
}
