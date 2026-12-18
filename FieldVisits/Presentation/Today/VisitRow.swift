import SwiftUI

struct VisitRow: View {
    let visit: Visit

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(visit.shopName)
                    .font(.headline)
                    .foregroundStyle(Palette.primaryText)
                    .lineLimit(1)
                Text("\(visit.createdAt.formatted(date: .omitted, time: .shortened)) · \(visit.outcome.title)")
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
                if !visit.note.isEmpty {
                    Text(visit.note)
                        .font(.subheadline)
                        .foregroundStyle(Palette.bodyText)
                        .lineLimit(1)
                }
                if visit.sync.status == .failed {
                    RetryCountdown(sync: visit.sync)
                        .padding(.top, 2)
                }
            }
            Spacer(minLength: 8)
            SyncBadge(status: visit.sync.status)
                .padding(.top, 2)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

/// "Server didn’t answer · retrying in 24s (try 3)", ticking every second.
struct RetryCountdown: View {
    let sync: SyncInfo

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            Text(Self.text(for: sync, at: context.date))
                .font(.caption.weight(.medium))
                .foregroundStyle(Palette.error)
        }
    }

    static func text(for sync: SyncInfo, at now: Date) -> String {
        let reason = sync.lastError ?? "Upload failed"
        let nextTry = "try \(sync.attemptCount + 1)"
        guard let next = sync.nextAttemptAt, next > now else {
            return "\(reason) · retrying now (\(nextTry))"
        }
        let seconds = Int(next.timeIntervalSince(now).rounded(.up))
        let wait = seconds < 60 ? "\(seconds)s" : "\(Int((Double(seconds) / 60).rounded(.up))) min"
        return "\(reason) · retrying in \(wait) (\(nextTry))"
    }
}
