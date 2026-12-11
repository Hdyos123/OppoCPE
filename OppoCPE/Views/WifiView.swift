import SwiftUI

/// Wi-Fi 页 —— 对应后台 Wi-Fi Settings
struct WifiView: View {
    @EnvironmentObject var store: OppoStore

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                bandCard(suffix: "2.4G", title: "2.4 GHz", icon: "wifi", color: .blue)
                bandCard(suffix: "5G", title: "5 GHz", icon: "wifi", color: .purple)
                guestCard
                infoCard
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
        .background(CpeBackground())
        .refreshable { await store.fetchAll() }
    }

    private func ssid(_ suffix: String) -> String {
        let v = store.status["ssid" + suffix]
        if !v.isEmpty { return v }
        let model = store.status["model"].isEmpty ? "885TA" : store.status["model"]
        return "OPPO-\(model)-\(suffix)"
    }

    private func bandCard(suffix: String, title: String,
                          icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(color.opacity(0.16)).frame(width: 36, height: 36)
                    Image(systemName: icon)
                        .font(.system(size: 15))
                        .foregroundStyle(color)
                }
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                Spacer()
                Text(store.status["wifi" + suffix] == "1" ? "已开启" : "已关闭")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(store.status["wifi" + suffix] == "1" ? Color.green : Color.secondary)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(
                        Capsule().fill(
                            (store.status["wifi" + suffix] == "1" ? Color.green : Color.gray)
                                .opacity(0.14)
                        )
                    )
            }

            kv("网络名称", ssid(suffix))
            kv("信道", channelText(suffix))
            kv("加密方式", "WPA2-PSK")
        }
        .padding(16)
        .liquidGlass(radius: 22)
    }

    private func channelText(_ suffix: String) -> String {
        let v = store.status["channel" + suffix]
        return v.isEmpty ? "自动" : v
    }

    private var guestCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(Color.orange.opacity(0.16)).frame(width: 36, height: 36)
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.orange)
                }
                Text("访客 Wi-Fi")
                    .font(.system(size: 16, weight: .bold))
                Spacer()
                Text("未开启")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Capsule().fill(Color.gray.opacity(0.14)))
            }

            Text("开启后访客可连接独立网络，与主网络隔离，无法访问内网设备。")
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .liquidGlass(radius: 22)
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("网络信息")
                .font(.system(size: 16, weight: .bold))
            kv("设备型号", store.status["model"].isEmpty ? "--" : store.status["model"])
            kv("固件版本", store.status["swver"].isEmpty ? "--" : store.status["swver"])
            kv("运行时长", uptimeText)
            kv("当前连接", "\(store.hosts.count) 台设备")
        }
        .padding(16)
        .liquidGlass(radius: 22)
    }

    private var uptimeText: String {
        let t = store.status.int("uptime")
        guard t > 0 else { return "--" }
        let d = t / 86400, h = (t % 86400) / 3600, m = (t % 3600) / 60
        if d > 0 { return "\(d) 天 \(h) 小时" }
        if h > 0 { return "\(h) 小时 \(m) 分" }
        return "\(m) 分钟"
    }

    private func kv(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k)
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
            Spacer()
            Text(v)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}
