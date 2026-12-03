import SwiftUI

/// 로그인 (와이어프레임 첫 화면): 로고 · 집 일러스트 · "공간의 구조부터 분위기까지" · 카카오 / Google / 이메일로 시작하기
/// 카카오 · 구글은 SDK 토큰을 서버가 검증한다(POST /auth/oauth/{provider}). SDK 는 앱 키가 필요해서,
/// 이메일 가입과 로그인을 지원한다.
struct LoginView: View {
    @EnvironmentObject private var session: Session
    @State private var showEmail = false
    @State private var socialBusy: LoginProvider?
    @State private var error: String?
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                LogoView(size: 16)
                Spacer()
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape").font(.body).foregroundStyle(DB.faint).padding(DB.Space.s)
                }
                .accessibilityLabel("설정")
            }
            .padding(.horizontal, DB.Space.xl)
            .padding(.top, DB.Space.s)

            Spacer()
            HouseIllustration().frame(width: 164, height: 164)
            Text("공간의 구조부터 분위기까지,\n한눈에 확인하세요")
                .font(.title3.weight(.bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(DB.ink)
                .padding(.top, DB.Space.xxxl)
            Text("3D 로 둘러보고, 내 가구를 실제 크기로 놓아 보세요")
                .font(.subheadline)
                .foregroundStyle(DB.sub)
                .padding(.top, DB.Space.s)
            Spacer()

            VStack(spacing: DB.Space.m) {
                Button { startSocial(.kakao) } label: {
                    HStack(spacing: DB.Space.s) {
                        if socialBusy == .kakao { ProgressView() } else { Image(systemName: "message.fill") }
                        Text("카카오로 시작하기")
                    }
                    .font(.body.weight(.bold))
                    .foregroundStyle(DB.kakaoInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(DB.kakao, in: RoundedRectangle(cornerRadius: DB.Radius.m))
                }
                .buttonStyle(.plain)

                Button { startSocial(.google) } label: {
                    HStack(spacing: DB.Space.s) {
                        if socialBusy == .google {
                            ProgressView()
                        } else {
                            Text("G").font(.headline.weight(.heavy)).foregroundStyle(Color(rgb: 66, 133, 244))
                        }
                        Text("Google로 시작하기").font(.body.weight(.semibold)).foregroundStyle(DB.ink)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: DB.Radius.m))
                    .overlay(RoundedRectangle(cornerRadius: DB.Radius.m).stroke(DB.line))
                }
                .buttonStyle(.plain)

                Button { showEmail = true } label: {
                    HStack(spacing: DB.Space.s) {
                        Image(systemName: "envelope.fill")
                        Text("이메일로 시작하기")
                    }
                    .font(.body.weight(.semibold))
                    .foregroundStyle(DB.ink)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(DB.field, in: RoundedRectangle(cornerRadius: DB.Radius.m))
                }
                .buttonStyle(.plain)

            }
            .padding(.horizontal, DB.Space.xxl)
            .padding(.bottom, DB.Space.xxxl)
        }
        .background(Color.white.ignoresSafeArea())
        .onAppear { LaunchGate.shared.markReady() }          // 앱을 켰을 때: 로그인 화면이 뜨면 시작 화면을 걷는다
        .sheet(isPresented: $showEmail) {
            EmailAuthSheet().presentationDetents([.large])
        }
        .errorAlert($error)
        .overlay(alignment: .top) {                          // "로그인이 만료되었습니다" 같은 안내
            if let t = session.toast {
                ToastView(text: t)
                    .padding(.top, DB.minTap + DB.Space.m)
                    .task(id: t) {
                        try? await Task.sleep(for: .seconds(3))
                        if session.toast == t { session.toast = nil }
                    }
            }
        }
        .sheet(isPresented: $showSettings) {
            NavigationStack { SettingsView() }
        }
    }
}

extension LoginView {
    private func startSocial(_ provider: LoginProvider) {
        guard socialBusy == nil else { return }
        socialBusy = provider
        Task {
            defer { socialBusy = nil }
            do {
                let token = try await SocialLogin.token(for: provider)
                try await session.loginSocial(provider, token: token)
            } catch {
                if !error.isCancellation { self.error = error.userMessage }
            }
        }
    }
}

/// 이메일 가입 · 로그인. 가입 시 비밀번호는 8~128자다 (앞뒤 공백도 비밀번호의 일부).
struct EmailAuthSheet: View {
    enum Mode: String, CaseIterable { case login = "로그인", signup = "회원가입" }

    @EnvironmentObject private var session: Session
    @Environment(\.dismiss) private var dismiss
    @State private var mode: Mode = .login
    @AppStorage("lastLoginEmail") private var email = ""
    @AppStorage("lastLoginName") private var name = ""
    @State private var password = ""
    @State private var passwordAgain = ""
    @State private var terms = false
    @State private var privacy = false
    @State private var busy = false
    @State private var error: String?

    static let nameRange = 1...40           // 서버 SignupRequest.displayName

    private var emailOK: Bool { let e = email.trimmed; return e.contains("@") && e.contains(".") }
    private var passwordOK: Bool { SignupRequest.passwordLength.contains(password.count) }
    private var canSubmit: Bool {
        guard emailOK, !busy else { return false }
        switch mode {
        case .login: return !password.isEmpty
        case .signup: return passwordOK && password == passwordAgain && Self.nameRange.contains(name.trimmed.count) && terms && privacy
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DB.Space.xl) {
                    Picker("방식", selection: $mode) {
                        ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    FieldBlock(title: "이메일") {
                        DBTextField(placeholder: "example@cau.ac.kr", text: $email, keyboard: .emailAddress)
                    }
                    FieldBlock(title: "비밀번호", subtitle: mode == .signup ? "\(SignupRequest.passwordLength.lowerBound)자 이상" : nil) {
                        DBSecureField(placeholder: "비밀번호", text: $password, isNew: mode == .signup)
                    }
                    if mode == .signup {
                        if !password.isEmpty && !passwordOK {
                            Text(SignupRequest.passwordLengthMessage).font(.caption).foregroundStyle(DB.danger)
                        }
                        FieldBlock(title: "비밀번호 확인") {
                            DBSecureField(placeholder: "한 번 더 입력", text: $passwordAgain, isNew: true)
                        }
                        if !passwordAgain.isEmpty && password != passwordAgain {
                            Text("비밀번호가 서로 다릅니다").font(.caption).foregroundStyle(DB.danger)
                        }
                        FieldBlock(title: "이름") { DBTextField(placeholder: "화면에 보일 이름", text: $name) }
                        VStack(alignment: .leading, spacing: DB.Space.m) {
                            CheckRow(label: "서비스 이용약관 (필수)", checked: terms) { terms.toggle() }
                            CheckRow(label: "개인정보 수집 및 이용 동의 (필수)", checked: privacy) { privacy.toggle() }
                        }
                    }
                }
                .padding(DB.Space.xxl)
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                Button {
                    Task { await submit() }
                } label: {
                    if busy { ProgressView().tint(Color.white) } else { Text(mode == .login ? "로그인" : "가입하고 시작하기") }
                }
                .buttonStyle(.dbPrimary)
                .disabled(!canSubmit)
                .padding(.horizontal, DB.Space.xxl)
                .padding(.vertical, DB.Space.s)
                .background(Color.white)
            }
            .navigationTitle("이메일로 시작하기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("닫기") { dismiss() } }
            }
            .errorAlert($error)
        }
    }

    private func submit() async {
        busy = true
        defer { busy = false }
        do {
            switch mode {
            case .login: try await session.loginEmail(email: email.trimmed, password: password)
            case .signup: try await session.signupEmail(email: email.trimmed, password: password, name: name.trimmed)
            }
            dismiss()
        } catch let e as APIError where e.status == 401 {
            self.error = "이메일 또는 비밀번호가 맞지 않습니다."
        } catch let e as APIError where e.status == 409 {
            self.error = "이미 가입된 이메일입니다. 로그인해 주세요."
            mode = .login
        } catch {
            self.error = error.validationAwareMessage(hint: mode == .signup
                ? "이메일 형식을 확인해 주세요. \(SignupRequest.passwordLengthMessage). 이름은 40자까지 쓸 수 있습니다."
                : "이메일 형식과 비밀번호를 확인해 주세요.")
        }
    }
}

/// 비밀번호 입력 칸 (DBTextField 와 같은 모양)
struct DBSecureField: View {
    let placeholder: String
    @Binding var text: String
    var isNew = false

    var body: some View {
        SecureField(placeholder, text: $text)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .textContentType(isNew ? .newPassword : .password)
            .font(.body)
            .padding(.horizontal, DB.Space.l)
            .frame(height: 50)
            .background(DB.field, in: RoundedRectangle(cornerRadius: DB.Radius.m))
    }
}

/// 초록 집 + 3D 큐브 배지
struct HouseIllustration: View {
    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                Circle().fill(DB.accentSoft)
                Image(systemName: "house.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: s * 0.5, height: s * 0.5)
                    .foregroundStyle(DB.accent)
                Image(systemName: "cube.transparent")
                    .font(.system(size: s * 0.16, weight: .semibold))
                    .foregroundStyle(DB.accent)
                    .padding(s * 0.06)
                    .background(Color.white, in: Circle())
                    .dbShadow(.pin)
                    .offset(x: s * 0.3, y: s * 0.28)
            }
            .frame(width: s, height: s)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
