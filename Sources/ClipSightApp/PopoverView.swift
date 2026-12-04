import SwiftUI
import AppKit
import ClipSightCore

struct PopoverView: View {
    @ObservedObject var state: AppState
    @State private var query = ""
    @State private var filter: ClipFilter = .all
    @State private var showSettings = false
    @State private var showAbout = false

    private var lang: AppLanguage { state.settings.language }

    var body: some View {
        VStack(spacing: 0) {
            header
            if state.screenCaptureNeedsPermission {
                permissionBanner
            }
            Divider().opacity(0.4)

            if let banner = state.statusBanner {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.system(size: 11))
                    Text(banner)
                        .font(.system(size: 11, weight: .medium))
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.green.opacity(0.12))
            }

            if showAbout {
                aboutView
            } else if showSettings {
                settingsView
            } else {
                mainHistoryView
            }
        }
        .frame(width: 370, height: 510)
        .background(Color(NSColor.windowBackgroundColor))
    }

    // MARK: - Screen Recording Permission Banner
    private var permissionBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "rectangle.dashed.badge.record")
                .font(.system(size: 11))
                .foregroundColor(.orange)
            VStack(alignment: .leading, spacing: 1) {
                Text(L10n.t("⌥⇧O Ekran OCR İzni Gerekli", "⌥⇧O Needs Screen Recording", lang: lang))
                    .font(.system(size: 10.5, weight: .semibold))
                Text(state.permissionRequestedThisSession
                     ? L10n.t("İzni açtıktan sonra Yeniden Başlat'a tıklayın.", "Restart app after toggling permission.", lang: lang)
                     : L10n.t("İzin verdikten sonra yeniden başlatın.", "Grant permission then restart.", lang: lang))
                    .font(.system(size: 9.5))
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button(L10n.t("İzin Ver", "Grant", lang: lang)) {
                state.requestScreenRecordingPermission()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.mini)

            Button {
                state.relaunchApp()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 10, weight: .semibold))
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)
            .help(L10n.t("İzni aktifleştirmek için ClipSight'ı yeniden başlat", "Restart ClipSight to apply permission", lang: lang))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Color.orange.opacity(0.11))
    }

    // MARK: - Header
    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "doc.viewfinder")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.accentColor)
            Text("ClipSight")
                .font(.system(size: 14, weight: .semibold))

            if state.blockedSecretsCount > 0 {
                HStack(spacing: 3) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 9))
                        .foregroundColor(.green)
                    Text("\(state.blockedSecretsCount)")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.green.opacity(0.12))
                .clipShape(Capsule())
                .help(L10n.t("Engellenen hassas veri sayısı", "Blocked sensitive secrets", lang: lang))
            }

            Spacer()

            Button {
                state.runScreenCaptureOCR()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "text.viewfinder")
                    Text("OCR")
                }
                .font(.system(size: 11, weight: .semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.accentColor.opacity(0.16))
                .foregroundColor(.accentColor)
                .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)
            .help(L10n.t("Ekrandan alan seçip metin oku (Offline Apple Vision)", "Capture screen region & extract text (Offline Vision OCR)", lang: lang))

            Button {
                showAbout = false
                showSettings.toggle()
            } label: {
                Image(systemName: showSettings ? "xmark.circle.fill" : "slider.horizontal.3")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)

            Button {
                showSettings = false
                showAbout.toggle()
            } label: {
                Image(systemName: showAbout ? "xmark.circle.fill" : "info.circle")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Image(systemName: "power")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    // MARK: - Main History View
    private var mainHistoryView: some View {
        let filtered = state.filteredItems(query: query, filter: filter)
        return VStack(spacing: 8) {
            HStack(spacing: 6) {
                TextField(L10n.t("Geçmişte ara...", "Search history...", lang: lang), text: $query)
                    .textFieldStyle(.roundedBorder)
                    .controlSize(.small)
                if !query.isEmpty {
                    Button { query = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 9)

            // Filter Pills
            HStack(spacing: 5) {
                filterPill(.all, title: L10n.t("Tümü", "All", lang: lang))
                filterPill(.pinned, title: L10n.t("Pinli", "Pinned", lang: lang))
                filterPill(.ocr, title: "OCR")
                filterPill(.code, title: L10n.t("Kod/URL", "Code/URL", lang: lang))
            }
            .padding(.horizontal, 12)

            if filtered.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "clipboard")
                        .font(.system(size: 28))
                        .foregroundColor(.secondary.opacity(0.6))
                    Text(L10n.t("Kayıtlı pano öğesi yok", "No clipboard items yet", lang: lang))
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                Spacer()
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(filtered) { item in
                            clipRow(item)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                }
            }

            Divider().opacity(0.35)

            // Bottom Action Bar
            HStack(spacing: 8) {
                Button {
                    state.runClipboardImageOCR()
                } label: {
                    Label(L10n.t("Panodaki Görselden OCR", "OCR Clipboard Image", lang: lang), systemImage: "photo.badge.checkmark")
                        .font(.system(size: 11))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Spacer()

                Button {
                    state.clearUnpinned()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help(L10n.t("Pinliler hariç temizle", "Clear unpinned", lang: lang))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
    }

    private func filterPill(_ target: ClipFilter, title: String) -> some View {
        let active = filter == target
        return Button {
            filter = target
        } label: {
            Text(title)
                .font(.system(size: 11, weight: active ? .semibold : .regular))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
                .background(active ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.05))
                .foregroundColor(active ? .accentColor : .secondary)
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }

    private func clipRow(_ item: ClipItem) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .top, spacing: 6) {
                Text(item.text.trimmingCharacters(in: .whitespacesAndNewlines))
                    .font(.system(size: 11.5, design: item.looksLikeCode ? .monospaced : .default))
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 6) {
                    Button {
                        state.togglePin(item)
                    } label: {
                        Image(systemName: item.isPinned ? "pin.fill" : "pin")
                            .font(.system(size: 10))
                            .foregroundColor(item.isPinned ? .orange : .secondary)
                    }
                    .buttonStyle(.plain)

                    Button {
                        state.delete(item)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 6) {
                if item.origin == .ocr {
                    Text("OCR")
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color.purple.opacity(0.18))
                        .foregroundColor(.purple)
                        .clipShape(Capsule())
                }
                if let app = item.sourceApp, !app.isEmpty {
                    Text(app)
                        .font(.system(size: 9.5))
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text("\(item.text.count) \(L10n.t("krk", "ch", lang: lang))")
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundColor(.secondary)
            }
        }
        .padding(9)
        .background(Color.primary.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
        .onTapGesture {
            state.copyToClipboard(item)
        }
    }

    // MARK: - Settings View
    private var settingsView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(L10n.t("Dil", "Language", lang: lang)).font(.system(size: 12))
                    Spacer()
                    Picker("", selection: Binding(
                        get: { state.settings.language },
                        set: { v in state.updateSettings { $0.language = v } }
                    )) {
                        Text(L10n.t("Sistem", "System", lang: lang)).tag(AppLanguage.system)
                        Text("Türkçe").tag(AppLanguage.tr)
                        Text("English").tag(AppLanguage.en)
                    }
                    .labelsHidden()
                    .frame(width: 120)
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text(L10n.t("Hassas Veri Filtresi (İsteğe Bağlı)", "Secret Filter (Optional)", lang: lang))
                        .font(.system(size: 12, weight: .medium))
                    Picker("", selection: Binding(
                        get: { state.settings.secretPolicy },
                        set: { v in state.updateSettings { $0.secretPolicy = v } }
                    )) {
                        Text(L10n.t("Kapalı — Her Şeyi Kaydet", "Off — Save Everything", lang: lang)).tag(SecretPolicy.off)
                        Text(L10n.t("Maskeleyerek Kaydet", "Redact & Save", lang: lang)).tag(SecretPolicy.redact)
                        Text(L10n.t("Hiç Kaydetme", "Skip Completely", lang: lang)).tag(SecretPolicy.skip)
                    }
                    .labelsHidden()
                    .pickerStyle(.radioGroup)
                }

                HStack {
                    Text(L10n.t("Maks. Geçmiş", "Max History", lang: lang)).font(.system(size: 12))
                    Spacer()
                    Picker("", selection: Binding(
                        get: { state.settings.maxHistory },
                        set: { v in state.updateSettings { $0.maxHistory = v } }
                    )) {
                        Text("50").tag(50)
                        Text("150").tag(150)
                        Text("300").tag(300)
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .frame(width: 140)
                }

                Divider().opacity(0.4)

                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.t("Kurulum & Kısayollar", "Setup & Shortcuts", lang: lang))
                        .font(.system(size: 12, weight: .semibold))

                    HStack {
                        Label(L10n.t("Ekran OCR Başlat", "Start Screen OCR", lang: lang), systemImage: "text.viewfinder")
                            .font(.system(size: 11.5))
                        Spacer()
                        Text("⌥ ⇧ O")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.accentColor.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }

                    HStack {
                        Label(L10n.t("Pano Geçmişini Aç", "Toggle History", lang: lang), systemImage: "clock.arrow.circlepath")
                            .font(.system(size: 11.5))
                        Spacer()
                        Text("⌥ ⇧ V")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.accentColor.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }

                    HStack {
                        Image(systemName: state.screenRecordingGranted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundColor(state.screenRecordingGranted ? .green : .orange)
                            .font(.system(size: 11))
                        Text(L10n.t("Ekran Kaydı İzni (OCR)", "Screen Recording (OCR)", lang: lang))
                            .font(.system(size: 11.5))
                        Spacer()
                        if !state.screenRecordingGranted {
                            HStack(spacing: 4) {
                                Button(L10n.t("Tetikle", "Request", lang: lang)) {
                                    state.requestScreenRecordingPermission()
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.mini)

                                Button(L10n.t("Yeniden Başlat", "Restart", lang: lang)) {
                                    state.relaunchApp()
                                }
                                .buttonStyle(.borderedProminent)
                                .controlSize(.mini)
                            }
                        } else {
                            Text(L10n.t("Aktif", "Granted", lang: lang))
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundColor(.green)
                        }
                    }

                    HStack {
                        Image(systemName: state.isInApplicationsFolder ? "checkmark.circle.fill" : "info.circle.fill")
                            .foregroundColor(state.isInApplicationsFolder ? .green : .secondary)
                            .font(.system(size: 11))
                        Text(state.isInApplicationsFolder
                             ? L10n.t("/Applications içinde kurulu", "Installed in /Applications", lang: lang)
                             : L10n.t("Girişte başlatma için /Applications'a taşıyın", "Move to /Applications for Login Item", lang: lang))
                            .font(.system(size: 10.5))
                            .foregroundColor(.secondary)
                    }
                }

                Divider().opacity(0.4)

                Toggle(L10n.t("Oturum açıldığında başlat", "Launch at login", lang: lang), isOn: Binding(
                    get: { state.launchAtLogin },
                    set: { state.setLaunchAtLogin($0) }
                ))
                .font(.system(size: 12))

                if let loginErr = state.launchAtLoginError {
                    Text(loginErr)
                        .font(.system(size: 10.5))
                        .foregroundColor(.orange)
                }
            }
            .padding(14)
        }
    }

    // MARK: - About View
    private var aboutView: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "doc.viewfinder")
                .font(.system(size: 38, weight: .semibold))
                .foregroundColor(.accentColor)
            Text("ClipSight v\(L10n.appVersion)")
                .font(.system(size: 16, weight: .bold))
            Text(L10n.t(
                "Şifre ve API anahtarı sızdırmayan %100 yerel pano geçmişi ve offline Apple Vision OCR aracı.",
                "Privacy-first 100% local clipboard history with secret filtering & offline Apple Vision OCR.",
                lang: lang
            ))
            .font(.system(size: 12))
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)

            Button {
                NSWorkspace.shared.open(L10n.repoURL)
            } label: {
                Label("GitHub · tugayoktayokay/clipsight", systemImage: "arrow.up.right.square")
                    .font(.system(size: 12, weight: .medium))
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)

            Text("MIT License · Tugay Oktay Okay")
                .font(.system(size: 10))
                .foregroundColor(.secondary)
            Spacer()
        }
        .padding()
    }
}
