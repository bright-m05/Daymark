import SwiftUI

struct LoginView: View {
    @Bindable var store: DayStore
    let continueAsGuest: () -> Void
    @State private var account = ""
    @State private var password = ""
    @State private var setupCode = ""
    @State private var settingUp = false
    @State private var confirmingSync = false
    @State private var error: String?
    @FocusState private var focused: Bool
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                VStack(alignment: .leading, spacing: 10) {
                    BrandLockup(fontSize: 44)
                    Text("Days since. Days until.").dayText(.secondary).foregroundStyle(.secondary)
                }.padding(.top, 44).padding(.bottom, 24)
                PaperGroup {
                    TextField(l("账号", "Account"), text: $account).textContentType(.username)
                        .textInputAutocapitalization(.never).autocorrectionDisabled().focused($focused)
                        .dayText(.body).frame(minHeight: DayDesign.rowHeight).accessibilityIdentifier("login-account")
                    Hairline()
                    SecureField(l("密码", "Password"), text: $password).textContentType(.password).focused($focused)
                        .dayText(.body).frame(minHeight: DayDesign.rowHeight).accessibilityIdentifier("login-password")
                    if settingUp {
                        Hairline()
                        SecureField(l("一次性设置码", "One-time setup code"), text: $setupCode)
                            .textInputAutocapitalization(.never).autocorrectionDisabled().focused($focused)
                            .dayText(.body).frame(minHeight: DayDesign.rowHeight).accessibilityIdentifier("login-setup-code")
                    }
                }
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        if store.cloud.needsFirstSyncConfirmation {
                            Button {
                                settingUp.toggle()
                                setupCode = ""
                                error = nil
                            } label: {
                                Text(settingUp ? l("已有账号，返回登录", "Sign in to an existing account") : l("使用设置码创建首个账号", "Set up the first account"))
                                    .dayText(.caption).foregroundStyle(DayDesign.accent)
                            }.buttonStyle(.plain).disabled(store.cloud.busy)
                        }
                    }
                    Spacer(minLength: 12)
                    Button {
                        focused = false
                        if store.cloud.needsFirstSyncConfirmation { confirmingSync = true }
                        else { signIn() }
                    } label: {
                        Image(systemName: "arrow.right").font(.system(size: 22)).foregroundStyle(DayDesign.onInk)
                            .frame(width: 56, height: 56).background(DayDesign.ink, in: Circle())
                            .shadow(color: .black.opacity(0.14), radius: 8, y: 4)
                    }.buttonStyle(.plain).disabled(store.cloud.busy || account.isEmpty || password.isEmpty || (settingUp && setupCode.isEmpty)).accessibilityLabel(settingUp ? l("创建账号", "Create account") : l("登录", "Sign in")).accessibilityIdentifier("sign-in")
                }
                Button { focused = false; password = ""; continueAsGuest() } label: {
                    HStack { Text(l("以游客身份继续", "Continue as guest")); Spacer(); RowChevron() }
                        .dayText(.body).frame(minHeight: 56).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityIdentifier("continue-guest")
                Text(l("登录后可在多台设备同步。以游客身份继续时，数据保存在本机。", "Sign in to sync across devices. Guest data stays on this device."))
                    .dayText(.caption).foregroundStyle(.secondary)
                if let error { Text(error).dayText(.caption).foregroundStyle(.red) }
                if store.cloud.busy { ProgressView() }
            }.padding(.horizontal, DayDesign.spacing).padding(.bottom, 32)
        }.scrollDismissesKeyboard(.interactively)
            .alert(l("启用云同步？", "Enable cloud sync?"), isPresented: $confirmingSync) {
                Button(l("取消", "Cancel"), role: .cancel) {}
                Button(l("备份并同步", "Back up and sync")) { signIn() }
            } message: {
                Text(l("会先保存在本机的备份，再将日子、资料和图片与此账号合并。", "A local backup will be saved before merging days, profile and photos with this account."))
            }
    }

    private func signIn() {
        let entered = password
        let code = settingUp ? setupCode : nil
        password = ""
        setupCode = ""
        error = nil
        Task {
            do {
                try await store.cloud.signIn(username: account, password: entered, setupCode: code, store: store)
                continueAsGuest()
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}
