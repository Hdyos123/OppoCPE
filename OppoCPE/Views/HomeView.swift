import SwiftUI

/// 首页 —— 数据来自 OPPO 后台 Dashboard
struct HomeView: View {
    @EnvironmentObject var store: OppoStore
    @State private var showReboot = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                signalCard
                speedCard
                trafficCard
                deviceCard
                actionRow
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
        .background(CpeBackground())
        .refreshable { await store.fetchAll() }
        .alert("重启设备", isPresented: $showReboot) {
            Button("取消", role: .cancel) {}
            Button("重启", role: .destructive) {
                Task {
                    let ok = await store.reboot()
                    store.toast(ok ? "已发送重启指令" : "重启失败",
                                kind: ok ? .success : .error)
                }
            }
        } message: {
            Text("设备将断开约 1 分钟。")
        }
    }

    // MARK: 信号卡

    private var signalCard: some View {
        VStack(spacing: 16) {
            // 顶部：运营商 + 状态
            HStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(store.status.isOnline ? Color.green : Color.red)
                        .frame(width: 9, height: 9)
                        .blur(radius: 3)
                        .opacity(0.6)
                    Circle()
                        .fill(store.status.isOnline ? Color.green : Color.red)
                        .frame(width: 7, height: 7)
                }

                Text(store.status.carrierName)
                    .font(.system(size: 16, weight: .semibold))

                Text(store.status.netModeText)
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(
                        Capsule().fill(
                            LinearGradient(
                                colors: [Color(red: 0.38, green: 0.58, blue: 1.0),
                                         Color(red: 0.24, green: 0.44, blue: 0.98)],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            )
                        )
                    )

                Spacer()

                if store.reconnecting {
                    HStack(spacing: 4) {
                        ProgressView().scaleEffect(0.55)
                        Text("重连中")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.orange)
                    }
                } else if !store.status["uptime"].isEmpty {
                    Text("在线 " + uptimeShort)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }

            // 信号环
            signalRing
                .frame(width: 190, height: 190)

            // 三个指标
            HStack(spacing: 10) {
                miniStat("实时下行", downloadSpeed, "Mbps", .blue)
                miniStat("实时上行", uploadSpeed, "Mbps", .orange)
                miniStat("在线设备", "\(store.hosts.count)", "台", .purple)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .liquidGlass(radius: 24, strong: true)
    }

    private var signalRing: some View {
        let rssi = store.status.double("rsrp")
        let progress = rssi == 0 ? 0 : min(1, max(0, (rssi + 120) / 60))
        let color: Color = rssi == 0 ? .secondary
            : (rssi >= -75 ? .green : (rssi >= -90 ? .yellow : (rssi >= -105 ? .orange : .red)))
        let label: String = rssi == 0 ? "读取中"
            : (rssi >= -75 ? "极佳" : (rssi >= -90 ? "良好" : (rssi >= -105 ? "一般" : "较差")))

        return ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.07), lineWidth: 14)

            Circle()
                .trim(from: 0, to: max(0.001, progress))
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: [
                            Color(red: 0.96, green: 0.36, blue: 0.34),
                            Color(red: 0.98, green: 0.66, blue: 0.28),
                            Color(red: 0.95, green: 0.86, blue: 0.32),
                            Color(red: 0.36, green: 0.88, blue: 0.50)
                        ]),
                        center: .center, angle: .degrees(-90)
                    ),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.7), value: progress)
                .shadow(color: color.opacity(0.4), radius: 8)

            VStack(spacing: 3) {
                Text(rssi == 0 ? "--" : "\(Int(rssi))")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(color)
                Text("dBm · 信号强度")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                Text(label)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(color)
            }
        }
    }

    private func miniStat(_ title: String, _ value: String, _ unit: String, _ color: Color) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
            ValueUnit(value: value, unit: unit, color: color, size: 21)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.8)
                )
        }
    }

    // MARK: 速率卡

    private var speedCard: some View {
        HStack(spacing: 12) {
            speedBlock("下载", downloadSpeed, "Mbps", .blue, "arrow.down")
            Divider().frame(height: 44).opacity(0.3)
            speedBlock("上传", uploadSpeed, "Mbps", .orange, "arrow.up")
        }
        .padding(16)
        .liquidGlass(radius: 20)
    }

    private func speedBlock(_ title: String, _ value: String, _ unit: String,
                            _ color: Color, _ icon: String) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle().fill(color.opacity(0.16)).frame(width: 38, height: 38)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                ValueUnit(value: value, unit: unit, color: color, size: 20)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: 流量卡

    private var trafficCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("流量统计")
                    .font(.system(size: 16, weight: .bold))
                Spacer()
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(.blue)
            }

            HStack(spacing: 0) {
                trafficCol("今日", todayUsed, .blue)
                Divider().frame(height: 34).opacity(0.25)
                trafficCol("本月", monthUsed, .purple)
                Divider().frame(height: 34).opacity(0.25)
                trafficCol("累计", totalUsed, .teal)
            }

            // 进度条
            if let limit = Double(store.status["monthLimit"]), limit > 0 {
                let used = Double(store.status["monthTotal"]) ?? 0
                let p = min(1, used / limit)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("本月套餐").font(.system(size: 10.5)).foregroundStyle(.secondary)
                        Spacer()
                        Text(String(format: "%.0f%%", p * 100))
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(p > 0.9 ? Color.red : Color.blue)
                    }
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.primary.opacity(0.10))
                            Capsule()
                                .fill(p > 0.9 ? Color.red.gradient : Color.blue.gradient)
                                .frame(width: max(4, g.size.width * p))
                        }
                    }
                    .frame(height: 7)
                }
            }
        }
        .padding(16)
        .liquidGlass(radius: 22)
    }

    private func trafficCol(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: 设备卡

    private var deviceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("在线设备")
                    .font(.system(size: 16, weight: .bold))
                Text("\(store.hosts.count)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Capsule().fill(Color.primary.opacity(0.07)))
                Spacer()
            }

            if store.hosts.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "desktopcomputer")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                    Text("暂无设备接入")
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
            } else {
                ForEach(store.hosts.prefix(4)) { h in
                    hostRow(h)
                }
            }
        }
        .padding(16)
        .liquidGlass(radius: 22)
    }

    private func hostRow(_ h: OppoHost) -> some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.blue.opacity(0.14))
                    .frame(width: 36, height: 36)
                Image(systemName: h.isWired ? "cable.connector" : "wifi")
                    .font(.system(size: 14))
                    .foregroundStyle(.blue)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(h.name.isEmpty ? "未知设备" : h.name)
                    .font(.system(size: 13.5, weight: .medium))
                    .lineLimit(1)
                Text(h.ip + (h.mac.isEmpty ? "" : " · " + h.mac))
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Text(h.iface.isEmpty ? "Wi-Fi" : h.iface)
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 7).padding(.vertical, 2)
                .background(Capsule().fill(Color.primary.opacity(0.06)))
        }
        .padding(.vertical, 4)
    }

    // MARK: 操作

    private var actionRow: some View {
        HStack(spacing: 10) {
            GlassButton(title: "刷新", icon: "arrow.clockwise", tint: .blue) {
                Task {
                    await store.fetchAll()
                    store.toast("已刷新", kind: .success)
                }
            }
            GlassButton(title: "重启", icon: "power", tint: .red) {
                showReboot = true
            }
        }
    }

    // MARK: 工具

    /// 下载速率（Mbps，小于 1 时保留 2 位小数）
    private var downloadSpeed: String { fmtSpeed(store.realtimeRx) }
    /// 上传速率
    private var uploadSpeed: String { fmtSpeed(store.realtimeTx) }

    private func fmtSpeed(_ bps: Double) -> String {
        guard bps > 0 else { return "0.00" }
        let m = bps / 1_000_000
        if m >= 100 { return String(format: "%.0f", m) }
        if m >= 10 { return String(format: "%.1f", m) }
        return String(format: "%.2f", m)
    }

    private var uptimeShort: String {
        let t = store.status.int("uptime")
        guard t > 0 else { return "--" }
        let d = t / 86400, h = (t % 86400) / 3600
        return d > 0 ? "\(d)天\(h)时" : "\(h)小时"
    }

    private var todayUsed: String {
        let v = store.status.double("todayTotal")
        return v > 0 ? fmt(v) : "--"
    }

    private var monthUsed: String {
        let v = store.status.double("monthTotal")
        return v > 0 ? fmt(v) : "--"
    }

    private var totalUsed: String {
        let rx = store.status.double("totalRx")
        let tx = store.status.double("totalTx")
        return (rx + tx) > 0 ? fmt(rx + tx) : "--"
    }

    private func fmt(_ b: Double) -> String {
        if b >= 1024 * 1024 * 1024 { return String(format: "%.1f GB", b / 1024 / 1024 / 1024) }
        if b >= 1024 * 1024 { return String(format: "%.0f MB", b / 1024 / 1024) }
        return String(format: "%.0f KB", b / 1024)
    }
}
