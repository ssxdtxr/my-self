import SwiftUI

/// The summary did not load and nothing is shown yet: what happened and «Повторить».
struct HomeErrorView: View {
    let content: HomeErrorContent
    let isRetrying: Bool
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            BrokenBookArt()
                .frame(width: 160)
            Text(content.title)
                .font(.display(20, relativeTo: .title3))
                .accessibilityAddTraits(.isHeader)
            Text(content.message)
                .font(.text(15, relativeTo: .body))
                .foregroundStyle(Color.muted)
            Button(isRetrying ? "Загружаем…" : "Повторить", action: onRetry)
                .buttonStyle(InkButtonStyle())
                .disabled(isRetrying)
                .padding(.top, 4)
            Text(content.hint)
                .font(.text(12.5, relativeTo: .footnote, weight: .medium))
                .foregroundStyle(Color.muted)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(22)
        .frame(maxWidth: .infinity)
        .glass(cornerRadius: 28)
        .onAppear {
            AccessibilityNotification.Announcement(content.announcement).post()
        }
    }
}

/// Pull-to-refresh failed: the last data stays, with this line and «Повторить» under the header.
struct RefreshFailedBanner: View {
    let isRefreshing: Bool
    let onRetry: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(HomeContent.refreshFailed)
                .font(.text(13, relativeTo: .footnote, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(isRefreshing ? "Обновляем…" : "Повторить", action: onRetry)
                .font(.text(13, relativeTo: .footnote, weight: .semibold))
                .foregroundStyle(Color.violetDeep)
                .disabled(isRefreshing)
                .fixedSize()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glass(cornerRadius: 18, tint: Color.danger.opacity(0.08))
        .onAppear {
            AccessibilityNotification.Announcement(HomeContent.refreshFailed).post()
        }
    }
}
