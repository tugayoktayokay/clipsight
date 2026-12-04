import AppKit
import SwiftUI

enum ClipHUDContent: Equatable {
    case loading(title: String, subtitle: String)
    case toast(icon: String, title: String, subtitle: String?, isError: Bool)
}

@MainActor
final class FloatingHUDController {
    static let shared = FloatingHUDController()

    private var panel: NSPanel?
    private var dismissWork: DispatchWorkItem?

    func showLoading(title: String, subtitle: String) {
        dismissWork?.cancel()
        present(content: .loading(title: title, subtitle: subtitle), width: 320, height: 64, autoDismissAfter: nil)
    }

    func showToast(icon: String, title: String, subtitle: String? = nil, isError: Bool = false, duration: TimeInterval = 2.4) {
        dismissWork?.cancel()
        let h: CGFloat = subtitle == nil ? 52 : 66
        present(content: .toast(icon: icon, title: title, subtitle: subtitle, isError: isError), width: 340, height: h, autoDismissAfter: duration)
    }

    func dismiss() {
        dismissWork?.cancel()
        dismissWork = nil
        panel?.orderOut(nil)
    }

    private func present(content: ClipHUDContent, width: CGFloat, height: CGFloat, autoDismissAfter: TimeInterval?) {
        let p = ensurePanel()
        p.contentView = NSHostingView(rootView: ClipHUDView(content: content))
        if let screen = NSScreen.main ?? NSScreen.screens.first {
            let visible = screen.visibleFrame
            let x = visible.midX - width / 2
            let y = visible.maxY - height - 18
            p.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
        }
        p.orderFrontRegardless()

        if let delay = autoDismissAfter {
            let work = DispatchWorkItem { [weak self] in
                self?.dismiss()
            }
            dismissWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
        }
    }

    private func ensurePanel() -> NSPanel {
        if let panel { return panel }
        let p = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 60),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.isFloatingPanel = true
        p.level = .statusBar
        p.backgroundColor = .clear
        p.isOpaque = false
        p.hasShadow = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel = p
        return p
    }
}

private struct ClipHUDView: View {
    let content: ClipHUDContent

    var body: some View {
        Group {
            switch content {
            case let .loading(title, subtitle):
                HStack(spacing: 12) {
                    ProgressView()
                        .controlSize(.small)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 13, weight: .semibold))
                        Text(subtitle)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

            case let .toast(icon, title, subtitle, isError):
                HStack(spacing: 10) {
                    Image(systemName: icon)
                        .font(.system(size: 15))
                        .foregroundStyle(isError ? Color.red : Color.green)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 12.5, weight: .semibold))
                            .lineLimit(1)
                        if let subtitle, !subtitle.isEmpty {
                            Text(subtitle)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer()
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.ultraThickMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.primary.opacity(0.14), lineWidth: 1)
        )
    }
}
