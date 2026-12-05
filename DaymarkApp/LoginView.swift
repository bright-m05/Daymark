import SwiftUI

/// UI-only account entry. Guest mode never creates an authenticated session.
struct LoginView: View {
    @Bindable var store: DayStore
    let continueAsGuest: () -> Void
    @State private var account = ""
    @State private var password = ""
    @State private var serviceUnavailable = false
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
                }
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(l("如需账号，请联系管理员", "Contact the administrator for an account")).dayText(.caption).foregroundStyle(.secondary)
                        Link(l("联系管理员", "Contact administrator"), destination: URL(string: "mailto:example@example.com")!).dayText(.caption)
                    }
                    Spacer(minLength: 12)
                    Button { focused = false; serviceUnavailable = true } label: {
                        Image(systemName: "arrow.right").font(.system(size: 22)).foregroundStyle(DayDesign.onInk)
                            .frame(width: 56, height: 56).background(DayDesign.ink, in: Circle())
                            .shadow(color: .black.opacity(0.14), radius: 8, y: 4)
                    }.buttonStyle(.plain).accessibilityLabel(l("登录", "Sign in")).accessibilityIdentifier("sign-in")
                }
                Button { focused = false; password = ""; continueAsGuest() } label: {
                    HStack { Text(l("以游客身份继续", "Continue as guest")); Spacer(); RowChevron() }
                        .dayText(.body).frame(minHeight: 56).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityIdentifier("continue-guest")
                Text(l("账号服务尚未开放。游客可在本机记录日子、设置小组件和导出备份。", "Account services aren't available yet. Guests can keep days, configure widgets and export backups on this device."))
                    .dayText(.caption).foregroundStyle(.secondary)
            }.padding(.horizontal, DayDesign.spacing).padding(.bottom, 32)
        }.scrollDismissesKeyboard(.interactively)
            .alert(l("登录服务尚未开放", "Sign-in isn't available yet"), isPresented: $serviceUnavailable) {
                Button(l("知道了", "OK"), role: .cancel) { password = "" }
            } message: { Text(l("请先以游客身份使用。账号和密码不会发送或保存。", "Continue as a guest. Your account and password aren't sent or saved.")) }
    }
}
