import SwiftUI

/// 登录页
struct LoginView: View {
    @EnvironmentObject var store: OppoStore

    @State private var host = "192.168.0.1"
    @State private var user = "admin"
    @State private var password = ""
    @State private var showPwd = false
    @State private var busy = false
    @State private var logs: [String] = []
    @State private var showLogs = false
    @FocusState private var focus: Field?

    private enum Field { case host, user, pass }

    var body: some View {
        ZStack {
            CpeBackground()

            ScrollView {
                VStack(spacing: 0) {
                    header
                        .padding(.top, 60)
                        .padding(.bottom, 32)

                    formCard

                    logPanel
                        .padding(.top, 16)

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 22)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    // MARK: 标题

    private var header: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 78, height: 78)
                    .overlay(
                        Circle().fill(Color.blue.opacity(0.10))
                    )
                    .overlay(
                        Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: 1)
                    )
                    .shadow(color: .blue.opacity(0.25), radius: 18)

                Image(systemName: "wifi.router.fill")
                    .font(.system(size: 32, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(colors: [.blue, .cyan],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            }

            Text("OPPO CPE")
                .font(.system(size: 29, weight: .bold, design: .rounded))

            Text("连接无线数据终端")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
        }
    }

    // MARK: 表单

    private var formCard: some View {
        VStack(spacing: 14) {
            hintBar

            fieldBlock("设备地址", text: $host, field: .host, icon: "network")

            fieldBlock("用户名", text: $user, field: .user, icon: "person")

            // 密码
            VStack(alignment: .leading, spacing: 7) {
                Text("密码")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.secondary)

                HStack(spacing: 8) {
                    Image(systemName: "lock")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .frame(width: 18)

                    Group {
                        if showPwd {
                            TextField("请输入密码", text: $password)
                        } else {
                            SecureField("请输入密码", text: $password)
                        }
                    }
                    .font(.system(size: 15))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focus, equals: .pass)
                    .submitLabel(.go)
                    .onSubmit {
                        if canLogin && !busy { Task { await doLogin() } }
                    }

                    Button {
                        Haptic.selection()
                        showPwd.toggle()
                    } label: {
                        Image(systemName: showPwd ? "eye.slash" : "eye")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 14)
                .frame(height: 50)
                .background(inputBg)
            }

            GlassButton(
                title: busy ? "正在连接…" : "连接并登录",
                icon: busy ? nil : "arrow.right.circle.fill",
                tint: .blue, filled: true, height: 52
            ) {
                Task { await doLogin() }
            }
            .disabled(!canLogin || busy)
            .opacity(canLogin ? 1 : 0.5)
            .padding(.top, 4)
        }
        .padding(18)
        .liquidGlass(radius: 26, strong: true)
    }

    private var hintBar: some View {
        HStack(spacing: 6) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 11))
                .foregroundStyle(.orange)
            Text("请先连接 OPPO CPE 的 Wi-Fi")
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 2)
    }

    private var inputBg: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(.ultraThinMaterial)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.8)
            )
    }

    private func fieldBlock(_ label: String, text: Binding<String>,
                            field: Field, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(label)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .frame(width: 18)

                TextField("", text: text)
                    .font(.system(size: 15))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .focused($focus, equals: field)
                    .submitLabel(.next)
                    .onSubmit {
                        switch field {
                        case .host: focus = .user
                        case .user: focus = .pass
                        default: focus = nil
                        }
                    }
            }
            .padding(.horizontal, 14)
            .frame(height: 50)
            .background(inputBg)
        }
    }

    // MARK: 日志

    private var logPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                Haptic.light()
                withAnimation(.easeOut(duration: 0.2)) { showLogs.toggle() }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "stethoscope").font(.system(size: 10))
                    Text("诊断日志").font(.system(size: 12))
                    Spacer()
                    Image(systemName: showLogs ? "chevron.up" : "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                }
                .foregroundStyle(.secondary)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showLogs {
                VStack(alignment: .leading, spacing: 3) {
                    if logs.isEmpty {
                        Text("暂无日志")
                            .foregroundStyle(.secondary.opacity(0.6))
                    } else {
                        ForEach(Array(logs.enumerated()), id: \.offset) { _, l in
                            Text(l)
                                .foregroundStyle(l.contains("✗") ? Color.red : Color.secondary)
                        }
                    }
                }
                .font(.system(size: 10, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.white.opacity(0.03))
                        )
                }
            }
        }
    }

    // MARK: 逻辑

    private var canLogin: Bool {
        !host.isEmpty && !user.isEmpty && !password.isEmpty
    }

    private func addLog(_ s: String) {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        logs.append("[\(f.string(from: Date()))] \(s)")
        if logs.count > 60 { logs.removeFirst() }
    }

    private func doLogin() async {
        busy = true
        logs.removeAll()
        addLog("开始连接 \(host)")

        var p = OppoProfile.make(host: host.trimmingCharacters(in: .whitespaces))
        p.user = user.trimmingCharacters(in: .whitespaces)
        p.password = password

        let ok = await store.login(profile: p)
        busy = false

        if ok {
            addLog("✓ 登录成功")
            let auto = UserDefaults.standard.object(forKey: "oppo.autoLogin") as? Bool ?? true
            UserDefaults.standard.set(auto, forKey: "oppo.autoLogin")
        } else {
            addLog("✗ " + (store.errorText ?? "连接失败"))
        }
    }
}
