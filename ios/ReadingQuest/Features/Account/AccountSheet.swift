import SwiftUI

/// «Аккаунт»: sign in or create an account to keep the shelf on a server; or, signed in, who and where, and sign out.
@MainActor
struct AccountSheet: View {
    @Environment(Account.self) private var account
    @Environment(\.dismiss) private var dismiss
    @State private var form: AccountForm?
    @State private var askingToSignOut = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                if let session = account.session {
                    SignedIn(session: session) { askingToSignOut = true }
                } else if let form {
                    SignInForm(form: form, notice: account.notice)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.immediately)
        .scrollBounceBehavior(.basedOnSize)
        .interactiveDismissDisabled(form?.isWorking ?? false)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground {
            LinearGradient(colors: [.white, Color(hex: 0xF6F3FF)], startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        .presentationCornerRadius(36)
        .confirmationDialog("Выйти из аккаунта?", isPresented: $askingToSignOut, titleVisibility: .visible) {
            Button("Выйти", role: .destructive) { Task { await account.signOut() } }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Книги останутся на сервере. На телефоне снова будут книги без аккаунта.")
        }
        .onAppear {
            if form == nil { form = AccountForm(account: account) }
        }
    }

    private var header: some View {
        HStack {
            Text("Аккаунт")
                .font(.display(20, relativeTo: .title2))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.ink)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Color.ink.opacity(0.05)))
                    .overlay(Circle().strokeBorder(Color.ink.opacity(0.08)))
            }
            .accessibilityLabel("Закрыть")
            .disabled(form?.isWorking ?? false)
        }
    }
}

private enum Field: Hashable {
    case server, name, password
}

/// Server, name, password, «Войти» and «Создать аккаунт».
@MainActor
private struct SignInForm: View {
    @Bindable var form: AccountForm
    let notice: String?
    @FocusState private var focus: Field?
    @State private var creating = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let notice {
                ErrorNote(title: notice, message: "Сессия на сервере закончилась. Книги на сервере целы.")
            }
            Text(AccountContent.offlineLine)
                .font(.text(14, relativeTo: .subheadline))
                .foregroundStyle(Color.muted)
            LabeledField("Сервер") {
                QuestTextField("Сервер", text: $form.server, focused: focus == .server)
                    .focused($focus, equals: .server)
                    .keyboardType(.URL)
                    .textContentType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.next)
                    .onSubmit { focus = .name }
            }
            LabeledField("Имя") {
                QuestTextField("Имя", text: $form.name, focused: focus == .name)
                    .focused($focus, equals: .name)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.next)
                    .onSubmit { focus = .password }
            }
            LabeledField("Пароль") {
                QuestTextField("Пароль", text: $form.password, focused: focus == .password, secure: true)
                    .focused($focus, equals: .password)
                    .textContentType(.password)
                    .submitLabel(.go)
                    .onSubmit { submit(creating: false) }
            }
            if let error = form.error {
                ErrorNote(title: creating ? "Аккаунт не создан" : "Не удалось войти", message: error)
                    .transition(.opacity)
            }
            Button { submit(creating: false) } label: {
                label("Войти", working: form.isWorking && !creating)
            }
            .buttonStyle(InkButtonStyle())
            .frame(maxWidth: .infinity)
            .disabled(!form.canSubmit)
            .opacity(form.canSubmit || form.isWorking ? 1 : 0.45)
            Button { submit(creating: true) } label: {
                label("Создать аккаунт", working: form.isWorking && creating)
            }
            .buttonStyle(GhostButtonStyle(fullWidth: true))
            .frame(maxWidth: .infinity)
            .disabled(!form.canSubmit)
            .opacity(form.canSubmit || form.isWorking ? 1 : 0.45)
            Text(AccountContent.hint)
                .font(.text(12, relativeTo: .caption))
                .foregroundStyle(Color.muted)
        }
        .disabled(form.isWorking)
        .animation(.snappy, value: form.error)
        .onChange(of: form.error) {
            if let error = form.error { AccessibilityNotification.Announcement(error).post() }
        }
    }

    private func label(_ title: String, working: Bool) -> some View {
        HStack(spacing: 8) {
            if working { ProgressView().tint(.white) }
            Text(title)
        }
        .frame(maxWidth: .infinity)
    }

    private func submit(creating: Bool) {
        self.creating = creating
        focus = nil
        Task { await form.submit(creating: creating) }
    }
}

/// «Аккаунт: lena», the server, «Выйти».
private struct SignedIn: View {
    let session: AccountSession
    let onSignOut: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Аккаунт: \(session.name)")
                    .font(.text(16, relativeTo: .body, weight: .bold))
                Text("Сервер: \(session.server.absoluteString)")
                    .font(.text(14, relativeTo: .subheadline))
                    .foregroundStyle(Color.muted)
                    .textSelection(.enabled)
                Text(AccountContent.signedInLine)
                    .font(.text(13, relativeTo: .footnote))
                    .foregroundStyle(Color.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .glass(cornerRadius: 20)
            Button("Выйти", action: onSignOut)
                .buttonStyle(GhostButtonStyle(fullWidth: true))
                .frame(maxWidth: .infinity)
        }
    }
}

enum AccountContent {
    static let offlineLine = "Книги хранятся только на этом телефоне. Войди, чтобы полка жила на сервере."
    static let signedInLine = "Полка хранится на сервере: книги не пропадут при переустановке."
    static let hint = "Адрес сервера — тот, где запущен «Книжный квест». Без него книги останутся на телефоне."
}
