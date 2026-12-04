import SwiftUI
import AppKit
import ClipSightCore

struct PopoverView: View {
    @ObservedObject var state: AppState
    @State private var query = ""
    @State private var filter: ClipFilter = .all
    @State private var selectedTab: Tab = .history

    enum Tab: Hashable {
        case history, settings, about
    }

    private var lang: AppLanguage { state.settings.language }

    var body: some View {
        VStack(spacing: 0) {
            header
            UpdateBannerView(isTurkish: L10n.isTurkish(lang))
            Divider()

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

            Group {
                switch selectedTab {
                case .history: mainHistoryView
                case .settings: settingsView
                case .about: aboutView
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()
            footer
        }
        .frame(width: 410, height: 510)
        .background(.thickMaterial)
        .scrollIndicators(.hidden)
    }

    // MARK: - Header
    private var header: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "doc.viewfinder")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Color.accentColor.gradient, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                Text("ClipSight")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)

                if state.blockedSecretsCount > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 9))
                            .foregroundColor(.green)
                        Text("\(state.blockedSecretsCount)")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.primary.opacity(0.85))
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.green.opacity(0.18), in: Capsule())
                    .help(L10n.t("Engellenen hassas veri sayısı", "Blocked sensitive secrets", lang: lang))
                }

                Spacer()
            }

            HStack(spacing: 6) {
                tabPill(.history, icon: "clock.arrow.circlepath", title: L10n.t("Geçmiş", "History", lang: lang))
                tabPill(.settings, icon: "slider.horizontal.3", title: L10n.t("Ayarlar", "Settings", lang: lang))
                tabPill(.about, icon: "info.circle", title: L10n.t("Hakkında", "About", lang: lang))
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    private func tabPill(_ target: Tab, icon: String, title: String) -> some View {
        let active = selectedTab == target
        return Button {
            selectedTab = target
        } label: {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 10.5, weight: .semibold))
                Text(title)
                    .font(.system(size: 11, weight: active ? .semibold : .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 5)
            .background(active ? AnyShapeStyle(Color.accentColor.gradient) : AnyShapeStyle(Color.primary.opacity(0.06)))
            .foregroundStyle(active ? Color.white : Color.primary.opacity(0.82))
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var footer: some View {
        HStack {
            Text("v\(L10n.appVersion)")
                .font(.system(size: 10.5, design: .monospaced))
                .foregroundStyle(.primary.opacity(0.65))
            Spacer()
            Button(L10n.t("Çıkış", "Quit", lang: lang)) {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(.primary.opacity(0.75))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    // MARK: - Main History View
    private var mainHistoryView: some View {
        let filtered = state.filteredItems(query: query, filter: filter)
        return VStack(spacing: 8) {
            HStack(spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    TextField(L10n.t("Geçmişte ara...", "Search history...", lang: lang), text: $query)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                    if !query.isEmpty {
                        Button { query = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.14), lineWidth: 1)
                )

                Button {
                    state.runScreenCaptureOCR()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "text.viewfinder")
                        Text("OCR")
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Color.accentColor.gradient, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
                .help(L10n.t("Ekrandan alan seçip metin oku (Offline Apple Vision)", "Capture screen region & extract text (Offline Vision OCR)", lang: lang))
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
                .font(.system(size: 11.5, weight: active ? .semibold : .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(active ? AnyShapeStyle(Color.accentColor.gradient) : AnyShapeStyle(Color.primary.opacity(0.08)))
                .foregroundStyle(active ? Color.white : Color.primary.opacity(0.88))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(active ? Color.white.opacity(0.18) : Color.primary.opacity(0.12), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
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
                    if state.settings.llmEnabled {
                        Menu {
                            Button {
                                state.runAIAction(.summarize, on: item)
                            } label: {
                                Label(L10n.t("Özetle", "Summarize", lang: lang), systemImage: "text.alignleft")
                            }
                            Button {
                                state.runAIAction(.clean, on: item)
                            } label: {
                                Label(L10n.t("Düzelt / Toparla", "Clean & Fix", lang: lang), systemImage: "wand.and.stars")
                            }
                            Button {
                                state.runAIAction(.translate, on: item)
                            } label: {
                                Label(L10n.t("Çevir (TR ↔ EN)", "Translate (TR ↔ EN)", lang: lang), systemImage: "character.book.closed")
                            }
                            Button {
                                state.runAIAction(.explain, on: item)
                            } label: {
                                Label(L10n.t("Açıkla", "Explain", lang: lang), systemImage: "questionmark.bubble")
                            }
                        } label: {
                            Image(systemName: "sparkles")
                                .font(.system(size: 10))
                                .foregroundColor(.purple)
                        }
                        .menuStyle(.borderlessButton)
                        .menuIndicator(.hidden)
                        .fixedSize()
                        .help(L10n.t("AI Aksiyonları (LLM)", "AI Actions (LLM)", lang: lang))
                    }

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

                VStack(alignment: .leading, spacing: 8) {
                    Toggle(L10n.t("Yerel / Özel LLM (AI Aksiyonları)", "Local / Custom LLM (AI Actions)", lang: lang), isOn: Binding(
                        get: { state.settings.llmEnabled },
                        set: { v in state.updateSettings { $0.llmEnabled = v } }
                    ))
                    .font(.system(size: 12, weight: .medium))

                    if state.settings.llmEnabled {
                        HStack(spacing: 6) {
                            TextField("http://localhost:11434/v1/chat/completions", text: Binding(
                                get: { state.settings.llmEndpoint },
                                set: { v in state.updateSettings { $0.llmEndpoint = v } }
                            ))
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 11, design: .monospaced))

                            Button {
                                state.autoDiscoverLocalLLM()
                            } label: {
                                Image(systemName: "dot.radiowaves.left.and.right")
                                    .font(.system(size: 10.5))
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .disabled(state.isLoadingModels)
                            .help(L10n.t("Yerel LLM sunucularını tara (Ollama / LM Studio / MLX)", "Auto-discover local LLM servers", lang: lang))
                        }

                        HStack(spacing: 6) {
                            TextField("qwen2.5:7b", text: Binding(
                                get: { state.settings.llmModel },
                                set: { v in state.updateSettings { $0.llmModel = v } }
                            ))
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 11, design: .monospaced))

                            Button {
                                state.fetchAvailableModels()
                            } label: {
                                if state.isLoadingModels {
                                    ProgressView().controlSize(.mini)
                                } else {
                                    Image(systemName: "arrow.clockwise")
                                        .font(.system(size: 10.5))
                                }
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .disabled(state.isLoadingModels)
                            .help(L10n.t("Endpoint'teki alt modelleri çek", "Fetch models from endpoint", lang: lang))
                        }

                        if !state.availableModels.isEmpty {
                            Picker(L10n.t("Bulunan Modeller", "Detected Models", lang: lang), selection: Binding(
                                get: { state.settings.llmModel },
                                set: { v in state.updateSettings { $0.llmModel = v } }
                            )) {
                                ForEach(state.availableModels, id: \.self) { m in
                                    Text(m).tag(m)
                                }
                            }
                            .font(.system(size: 11))
                        }

                        if let status = state.modelFetchStatus {
                            Text(status)
                                .font(.system(size: 10))
                                .foregroundColor(.secondary)
                        }

                        SecureField(L10n.t("API Key (opsiyonel · Keychain)", "API Key (optional · Keychain)", lang: lang), text: Binding(
                            get: { state.settings.llmAPIKey },
                            set: { v in state.updateSettings { $0.llmAPIKey = v } }
                        ))
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 11))

                        Toggle(L10n.t("OCR çıktısını AI ile otomatik düzelt", "Auto-clean OCR output with AI", lang: lang), isOn: Binding(
                            get: { state.settings.autoCleanOCRWithLLM },
                            set: { v in state.updateSettings { $0.autoCleanOCRWithLLM = v } }
                        ))
                        .font(.system(size: 11))
                    }
                }
                .onAppear {
                    if state.settings.llmEnabled && state.availableModels.isEmpty {
                        state.fetchAvailableModels()
                    }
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

            UpdateCheckButton(isTurkish: L10n.isTurkish(lang))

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
