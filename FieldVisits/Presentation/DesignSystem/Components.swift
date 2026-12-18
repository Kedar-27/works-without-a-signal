import SwiftUI

/// The sync pill on each visit. Icon + word, so colour is never the only cue.
struct SyncBadge: View {
    let status: SyncStatus

    var body: some View {
        let colors = Palette.badge(for: status)
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .imageScale(.small)
            Text(title)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(colors.foreground)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(colors.background, in: Capsule())
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sync status: \(title)")
    }

    private var title: String {
        switch status {
        case .synced: "Synced"
        case .syncing: "Syncing"
        case .pending: "Waiting"
        case .failed: "Failed"
        }
    }

    private var symbol: String {
        switch status {
        case .synced: "checkmark"
        case .syncing: "arrow.triangle.2.circlepath"
        case .pending: "clock"
        case .failed: "exclamationmark.circle"
        }
    }
}

/// Full-width filled button used for the screen's main action.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Palette.accentFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4)
    }
}

/// Pins a primary action above the home indicator, over the screen background.
struct BottomActionBar<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(Palette.background)
    }
}
