import SwiftUI

struct SessionRowView: View {
    let session: SessionData
    let title: String
    let isSelected: Bool
    let isHovered: Bool
    let onTap: () -> Void
    let onHover: (Bool) -> Void
    let onDelete: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isTrashHovered = false

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                stateIndicator
                    .frame(width: 12, height: 12)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title)
                            .panelFont(size: 12, weight: .medium)
                            .foregroundColor(isAwaitingAnswer ? TerminalColors.amber : TerminalColors.primaryText)
                            .lineLimit(1)
                            .layoutPriority(1)

                        if let account = badgeAccount {
                            ClaudeAccountBadge(account: account)
                        }
                    }

                    if let preview = session.activityPreview {
                        Text(preview)
                            .panelFont(size: 10)
                            .foregroundColor(TerminalColors.dimmedText)
                            .lineLimit(1)
                    }
                }

                Spacer()

                if let contextTokens = session.contextTokens {
                    ContextUsageBar(usage: ContextUsage(usedTokens: contextTokens, windowTokens: session.contextWindowTokens))
                }

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .panelFont(size: 11)
                        .foregroundColor(TerminalColors.dimmedText.opacity(isTrashHovered ? 1 : 0.9))
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "Remove session"))
                .onHover { isTrashHovered = $0 }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
            .background(rowBackground)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(TerminalColors.amber.opacity(awaitingBorderOpacity), lineWidth: 1)
            )
            .cornerRadius(6)
        }
        .buttonStyle(.plain)
        .onHover(perform: onHover)
    }

    /// A session that asked a question (or wants permission) and is waiting on an answer.
    private var isAwaitingAnswer: Bool {
        session.task == .waiting || !session.pendingQuestions.isEmpty
    }

    private var rowBackground: Color {
        if isSelected || isHovered { return TerminalColors.hoverBackground }
        if isAwaitingAnswer { return TerminalColors.amber.opacity(0.14) }
        return .clear
    }

    private var awaitingBorderOpacity: Double {
        isAwaitingAnswer && !isSelected ? 0.45 : 0
    }

    @ViewBuilder
    private var stateIndicator: some View {
        if isAwaitingAnswer {
            AttentionIndicator(reduceMotion: reduceMotion)
        } else if session.isProcessing {
            ProcessingSpinner(color: providerAccentColor)
        } else {
            Circle()
                .fill(stateColor)
        }
    }

    private var stateColor: Color {
        providerAccentColor
    }

    private var providerAccentColor: Color {
        session.provider.accentColor
    }

    private var badgeAccount: ClaudeAccount? {
        let accounts = ClaudeAccountStore.shared
        guard session.provider == .claude, accounts.showsAccountBadges else { return nil }
        return accounts.account(forSessionDirectory: session.claudeConfigDirectory)
    }
}

/// A pulsing amber question mark: the session asked something and is waiting on you.
private struct AttentionIndicator: View {
    let reduceMotion: Bool

    @State private var haloExpanded = false

    private var pulse: Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.8).repeatForever(autoreverses: true)
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(TerminalColors.amber.opacity(haloExpanded ? 0.10 : 0.45))
                .frame(width: 10, height: 10)
                .scaleEffect(haloExpanded ? 1.6 : 0.9)
                .animation(pulse, value: haloExpanded)

            Image(systemName: "questionmark.circle.fill")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(TerminalColors.amber)
                .scaleEffect(haloExpanded ? 1.1 : 0.92)
                .animation(pulse, value: haloExpanded)
        }
        .frame(width: 12, height: 12)
        .onAppear { haloExpanded = !reduceMotion }
        .onChange(of: reduceMotion) { _, isReduced in
            haloExpanded = !isReduced
        }
    }
}

private struct ClaudeAccountBadge: View {
    let account: ClaudeAccount

    @Environment(\.panelScale) private var panelScale

    private static let horizontalPadding: CGFloat = 5
    private static let verticalPadding: CGFloat = 1
    private static let backgroundOpacity = 0.18

    var body: some View {
        Text(account.name)
            .panelFont(size: 9, weight: .semibold)
            .foregroundColor(account.color.color)
            .lineLimit(1)
            .padding(.horizontal, Self.horizontalPadding * panelScale)
            .padding(.vertical, Self.verticalPadding * panelScale)
            .background(account.color.color.opacity(Self.backgroundOpacity), in: Capsule())
            .fixedSize()
    }
}
