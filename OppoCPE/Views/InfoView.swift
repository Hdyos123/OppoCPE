import SwiftUI

/// 参数页 —— 设备信息
struct InfoView: View {
    @EnvironmentObject var store: OppoStore
    @State private var revealed: Set<String> = []

    private var s: OppoStatus { store.status }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                headerCard
                cellCard
                deviceCard
                wanCard
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
        .background(CpeBackground())
        .refreshable { await store.fetchStatus() }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "cpu")
                    .font(.system(size: 11))
                    .foregroundStyle(.blue)
                Text("设备信息")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.blue)
                Spacer()
            }
            Text(s["model"].isEmpty ? "OPPO CPE" : s["model"])
                .font(.system(size: 30, weight: .bold))
            Text("已连接 · \(uptimeText)")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlass(radius: 24, strong: true)
    }

    private var cellCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            cardTitle("蜂窝网络")
            kv("运营商", s.carrierName)
            line
            kv("网络制式", s.netModeText)
            line
            kv("PLMN", s["plmn"].isEmpty ? "--" : s["plmn"])
            line
            kv("信号（RSRP）", s["rsrp"].isEmpty ? "--" : s["rsrp"] + " dBm")
            line
            kv("信号（RSRQ）", s["rsrq"].isEmpty ? "--" : s["rsrq"] + " dB")
            line
            kv("SINR", s["sinr"].isEmpty ? "--" : s["sinr"] + " dB")
            if !s["band"].isEmpty {
                line
                kv("频段", s["band"])
            }
        }
        .padding(16)
        .liquidGlass(radius: 22)
    }

    private var deviceCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            cardTitle("设备")
            secretRow("IMEI", key: "imei", value: s["imei"])
            line
            secretRow("IMSI", key: "imsi", value: s["imsi"])
            line
            secretRow("ICCID", key: "iccid", value: s["iccid"])
            line
            secretRow("本机号码", key: "phone", value: s["phone"])
            line
            kv("固件版本", s["swver"].isEmpty ? "--" : s["swver"])
        }
        .padding(16)
        .liquidGlass(radius: 22)
    }

    private var wanCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            cardTitle("网络地址")
            kv("WAN IP", s["wanIP"].isEmpty ? "--" : s["wanIP"])
            line
            kv("网关", store.activeProfile?.host ?? "--")
            line
            kv("在线设备", "\(store.hosts.count)")
        }
        .padding(16)
        .liquidGlass(radius: 22)
    }

    private var uptimeText: String {
        let t = s.int("uptime")
        guard t > 0 else { return "--" }
        let d = t / 86400, h = (t % 86400) / 3600
        return d > 0 ? "\(d) 天 \(h) 时" : "\(h) 小时"
    }

    private var line: some View {
        Divider().opacity(0.18).padding(.leading, 2)
    }

    private func cardTitle(_ t: String) -> some View {
        Text(t)
            .font(.system(size: 16, weight: .bold))
            .padding(.bottom, 10)
    }

    private func kv(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k)
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
            Spacer()
            Text(v)
                .font(.system(size: 12.5, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.vertical, 9)
    }

    private func secretRow(_ label: String, key: String, value: String) -> some View {
        let on = revealed.contains(key)
        return HStack {
            Text(label)
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value.isEmpty ? "--" : (on ? value : mask(value)))
                .font(.system(size: 12.5, design: .monospaced))
                .lineLimit(1)
            Button {
                Haptic.light()
                if on { revealed.remove(key) } else { revealed.insert(key) }
            } label: {
                Image(systemName: on ? "eye.slash" : "eye")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 9)
    }

    private func mask(_ v: String) -> String {
        guard v.count > 6 else { return v }
        return String(v.prefix(3))
            + String(repeating: "·", count: min(8, max(3, v.count - 6)))
            + String(v.suffix(3))
    }
}
