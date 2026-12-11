import SwiftUI

/// 设置页
struct SettingsView: View {
    @EnvironmentObject var store: OppoStore

    @AppStorage("oppo.autoLogin") private var autoLogin = true
    @AppStorage("oppo.appearance") private var appearance = "system"
    @State private var showLogout = false
    @State private var showReboot = false
    @State private var showRestore = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                deviceHeader
                accountCard
                appearanceCard
                refreshCard
                maintenanceCard
                aboutCard
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
        .background(CpeBackground())
        .alert("退出登录？", isPresented: $showLogout) {
            Button("退出", role: .destructive) { store.logout() }
            Button("取消", role: .cancel) {}
        }
        .alert("重启设备？", isPresented: $showReboot) {
            Button("重启", role: .destructive) {
                Task {
                    let ok = await store.reboot()
                    store.toast(ok ? "已发送重启指令" : "重启失败",
                                kind: ok ? .success : .error)
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("设备会断开约 1 分钟。")
        }
    }

    // MARK: 设备头卡

    private var deviceHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "wifi.router")
                    .font(.system(size: 11))
                    .foregroundStyle(.green)
                Text("设备 · " + (store.status.isOnline ? "在线" : "离线"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(store.status.isOnline ? Color.green : Color.secondary)
                Spacer()
            }

            Text(store.status["model"].isEmpty
                 ? (store.activeProfile?.displayTitle ?? "OPPO CPE")
                 : store.status["model"])
                .font(.system(size: 28, weight: .bold))

            Text("固件 " + (store.status["swver"].isEmpty ? "--" : store.status["swver"]))
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(radius: 22, strong: true)
    }

    // MARK: 账号

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionTitle("账号")

            row(icon: "network", color: .blue, title: "设备地址",
                sub: store.activeProfile?.host ?? "--") { EmptyView() }

            Divider().opacity(0.18).padding(.leading, 54)

            row(icon: "person", color: .teal, title: "用户名",
                sub: store.activeProfile?.user ?? "--") { EmptyView() }

            Divider().opacity(0.18).padding(.leading, 54)

            HStack(spacing: 12) {
                iconCircle("bolt.fill", .green)
                VStack(alignment: .leading, spacing: 2) {
                    Text("自动登录")
                        .font(.system(size: 13.5))
                    Text("打开 App 时自动连接")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("", isOn: $autoLogin)
                    .labelsHidden()
                    .tint(.green)
            }
            .padding(.vertical, 10)
        }
        .padding(16)
        .liquidGlass(radius: 22)
    }

    // MARK: 外观

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("外观")
                .font(.system(size: 16, weight: .bold))

            HStack(spacing: 0) {
                ForEach([("浅色", "light"), ("深色", "dark"), ("跟随系统", "system")], id: \.1) { t, v in
                    Button {
                        Haptic.selection()
                        appearance = v
                    } label: {
                        Text(t)
                            .font(.system(size: 13, weight: appearance == v ? .semibold : .regular))
                            .foregroundStyle(appearance == v ? .white : Color.primary.opacity(0.7))
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(appearance == v
                                          ? AnyShapeStyle(Color.blue.gradient)
                                          : AnyShapeStyle(Color.clear))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(Color.white.opacity(0.04))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.8)
                    )
            }
        }
        .padding(16)
        .liquidGlass(radius: 22)
    }

    // MARK: 刷新频率

    private var refreshCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("刷新频率")
                    .font(.system(size: 16, weight: .bold))
                Spacer()
                Text(String(format: "%.1f 秒", store.refreshInterval))
                    .font(.system(size: 12))
                    .foregroundStyle(.blue)
            }

            HStack(spacing: 8) {
                ForEach([0.5, 1.0, 2.0, 3.0, 5.0], id: \.self) { v in
                    Button {
                        Haptic.selection()
                        store.refreshInterval = v
                        store.startPolling()
                    } label: {
                        Text(v == 0.5 ? "0.5s" : "\(Int(v))s")
                            .font(.system(size: 12.5,
                                          weight: store.refreshInterval == v ? .semibold : .regular))
                            .foregroundStyle(store.refreshInterval == v ? .white : Color.primary.opacity(0.7))
                            .frame(maxWidth: .infinity)
                            .frame(height: 34)
                            .background(
                                Capsule().fill(store.refreshInterval == v
                                               ? AnyShapeStyle(Color.blue.gradient)
                                               : AnyShapeStyle(Color.primary.opacity(0.06)))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .liquidGlass(radius: 22)
    }

    // MARK: 维护

    private var maintenanceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("设备维护")
                .font(.system(size: 16, weight: .bold))

            GlassButton(title: "重启设备", icon: "power", tint: .orange, height: 46) {
                showReboot = true
            }

            GlassButton(title: "退出登录", icon: "rectangle.portrait.and.arrow.right",
                        tint: .red, filled: true, height: 46) {
                showLogout = true
            }
        }
        .padding(16)
        .liquidGlass(radius: 22)
    }

    // MARK: 关于

    private var aboutCard: some View {
        VStack(spacing: 6) {
            Text("OPPO CPE 管理")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Text("v1.0.0")
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
    }

    // MARK: 组件

    private func sectionTitle(_ t: String) -> some View {
        Text(t)
            .font(.system(size: 16, weight: .bold))
            .padding(.bottom, 8)
    }

    private func iconCircle(_ name: String, _ c: Color) -> some View {
        ZStack {
            Circle().fill(c.opacity(0.16)).frame(width: 30, height: 30)
            Image(systemName: name)
                .font(.system(size: 13))
                .foregroundStyle(c)
        }
    }

    private func row<T: View>(icon: String, color: Color, title: String,
                              sub: String, @ViewBuilder trailing: () -> T) -> some View {
        HStack(spacing: 12) {
            iconCircle(icon, color)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13.5))
                Text(sub).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Spacer()
            trailing()
        }
        .padding(.vertical, 10)
    }
}
