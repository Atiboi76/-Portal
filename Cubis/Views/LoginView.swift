import SwiftUI

struct LoginView: View {
    @StateObject private var vm = LoginViewModel()
    @EnvironmentObject private var lang: LanguageManager
    @EnvironmentObject private var session: SessionStore
    @EnvironmentObject private var deepLinks: DeepLinkManager
    @State private var showCafeteria = false
    
    var body: some View {
        ZStack {
            GlassBackground()

            VStack(spacing: Theme.Spacing.l) {
                HStack {
                    Spacer()
                    Button(action: { lang.toggleLanguage() }) {
                        GlassPill(
                            text: lang.isEnglish ? "TR" : "EN",
                            tint: .white,
                            iconSystemName: "globe"
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.top, 6)

                VStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .overlay {
                                Circle().strokeBorder(.white.opacity(0.18), lineWidth: 1)
                            }
                            .frame(width: 112, height: 112)

                        Image("cu_logo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 78, height: 78)
                            .clipShape(Circle())
                    }
                    .shadow(color: Theme.cuGreen.opacity(0.25), radius: 22, x: 0, y: 14)

                    Text(lang.s("login_university_name"))
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .foregroundStyle(.primary)

                    Text(lang.s("login_system_name"))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, Theme.Spacing.s)

                GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.l) {
                    VStack(spacing: Theme.Spacing.m) {
                        TextField(lang.s("login_student_id_placeholder"), text: $vm.studentId)
                            .keyboardType(.numbersAndPunctuation) // ASCII Capable numbers allow AutoFill bar
                            .textContentType(.username)
                            .submitLabel(.next)
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                            .glassField()

                        SecureField(lang.s("login_password_placeholder"), text: $vm.password)
                            .textContentType(.password)
                            .submitLabel(.go)
                            .onSubmit {
                                handleLogin()
                            }
                            .autocapitalization(.none)
                            .disableAutocorrection(true)
                            .glassField()

                        Toggle(isOn: $vm.isRememberMeEnabled) {
                            Text(lang.s("login_remember_me"))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                        .toggleStyle(SwitchToggleStyle(tint: Theme.cuGreen))

                        if vm.showError {
                            Text(vm.errorMessage)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(.red)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .transition(.opacity)
                        }

                        GlassPrimaryButton(
                            title: lang.s("login_button"),
                            systemImage: "arrow.right.circle.fill",
                            isLoading: vm.isLoading,
                            isEnabled: !(vm.studentId.isEmpty || vm.password.isEmpty),
                            action: handleLogin
                        )

                        Button {
                            vm.showForgotPassword = true
                        } label: {
                            Text(lang.s("login_forgot_password"))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Theme.cuGreen)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                        .sheet(isPresented: $vm.showForgotPassword) {
                            SurveySheetView(
                                url: URL(string: "https://login.cu.edu.tr/Login.aspx?islem=sifre-unuttum")!,
                                title: lang.s("login_forgot_password"),
                                onDismiss: nil
                            )
                        }
                    }
                }
                .padding(.horizontal, Theme.Spacing.l)

                // Yemekhane Hızlı Erişim
                Button(action: { showCafeteria = true }) {
                    GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.m) {
                        HStack(spacing: Theme.Spacing.m) {
                            ZStack {
                                Circle()
                                    .fill(Theme.cuGreen.opacity(0.15))
                                    .frame(width: 44, height: 44)
                                Image(systemName: "fork.knife")
                                    .font(.headline.weight(.semibold))
                                    .foregroundStyle(Theme.cuGreen)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(lang.s("tab_food"))
                                    .font(.system(.headline, design: .rounded).weight(.semibold))
                                    .foregroundColor(.primary)
                            }
                            Spacer()
                            Image(systemName: "chevron.up")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, Theme.Spacing.l)
                .sheet(isPresented: $showCafeteria) {
                    CafeteriaView()
                }

                Spacer()
            }
            .onAppear {
                vm.onAppear()
                handlePendingDeepLink()
            }
            .onChange(of: deepLinks.pendingDestination) { _, _ in
                handlePendingDeepLink()
            }
        }
    }
    
    private func handleLogin() {
        withAnimation {
            vm.login(lang: lang) {
                withAnimation {
                    session.logIn()
                }
            }
        }
    }

    private func handlePendingDeepLink() {
        switch deepLinks.pendingDestination {
        case .cafeteria:
            showCafeteria = true
            deepLinks.clearDestination()
        case .schedule:
            attemptRememberedLoginForDeepLink()
        case nil:
            break
        }
    }

    private func attemptRememberedLoginForDeepLink() {
        guard deepLinks.shouldAutoLoginForDeepLink, vm.canAutoLogin else { return }
        deepLinks.consumeAutoLoginRequest()
        handleLogin()
    }
}

#Preview {
    LoginView()
        .environmentObject(LanguageManager.shared)
        .environmentObject(SessionStore.shared)
}
