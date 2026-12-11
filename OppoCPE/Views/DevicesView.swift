import SwiftUI

/// 设备页 —— 终端管理
struct DevicesView: View {
    @EnvironmentObject var store: OppoStore
    @State private var search = ""

    private var filtered: [OppoHost] {
        if search.isEmpty { return store.hosts }
        let q = search.lowercased()
        return store.hosts.filter {
            $0.name.lowercased().contains(q)
            || $0.ip.contains(q)
            || $0.mac.lowercased().contains(q)
        }
    }

    private var wiredCount: Int { store.hosts.filter { $0.isWired }.count }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                statRow
                searchBar
                listCard
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
        .background(CpeBackground())
        .refreshable { await store.fetchAll() }
    }

    // MARK: 统计

    private var statRow: some View {
        HStack(spacing: 10) {
            statBox("在线设备", "\(store.hosts.count)", "desktopcomputer", .blue)
            statBox("有线", "\(wiredCount)", "cable.connector", .green)
            statBox("无线", "\(store.hosts.count - wiredCount)", "wifi", .purple)
        }
        .padding(12)
        .liquidGlass(radius: 22)
    }

    private func statBox(_ title: String, _ value: String,
                         _ icon: String, _ color: Color) -> some View {
        VStack(spacing: 7) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 40, height: 40)
                    .overlay(Circle().fill(color.opacity(0.14)))
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(color)
            }
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
            Text(title)
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.white.opacity(0.04))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.10), lineWidth: 0.8)
                )
        }
    }

    // MARK: 搜索

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            TextField("搜索名称 / IP / MAC", text: $search)
                .font(.system(size: 14))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !search.isEmpty {
                Button {
                    search = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary.opacity(0.6))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .liquidGlass(radius: 22)
    }

    // MARK: 列表

    private var listCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("终端列表")
                    .font(.system(size: 16, weight: .bold))
                Text("\(filtered.count)")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Capsule().fill(Color.primary.opacity(0.07)))
                Spacer()
            }

            if filtered.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "desktopcomputer.trianglebadge.exclamationmark")
                        .font(.system(size: 34))
                        .foregroundStyle(.secondary.opacity(0.35))
                    Text(search.isEmpty ? "暂无设备接入" : "没有匹配的设备")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                ForEach(Array(filtered.enumerated()), id: \.offset) { i, h in
                    deviceRow(h)
                    if i < filtered.count - 1 {
                        Divider().opacity(0.15)
                    }
                }
            }
        }
        .padding(16)
        .liquidGlass(radius: 22)
    }

    private func deviceRow(_ h: OppoHost) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 42, height: 42)
                    .overlay(Circle().fill(Color.blue.opacity(0.12)))
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 0.8))
                Image(systemName: h.isWired ? "cable.connector" : (h.iface.contains("5G") ? "wifi" : "wifi"))
                    .font(.system(size: 16))
                    .foregroundStyle(.blue)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(h.name.isEmpty ? "未知设备" : h.name)
                    .font(.system(size: 14, weight: .medium))
                    .lineLimit(1)
                Text(h.ip)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
                if !h.mac.isEmpty {
                    Text(h.mac)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.secondary.opacity(0.7))
                }
            }

            Spacer(minLength: 6)

            VStack(alignment: .trailing, spacing: 4) {
                Text(h.iface.isEmpty ? "Wi-Fi" : h.iface)
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(.blue)
                    .padding(.horizontal, 7).padding(.vertical, 2)
                    .background(Capsule().fill(Color.blue.opacity(0.12)))

                if !h.downRate.isEmpty && h.downRate != "0" {
                    Text("↓ " + h.downRate)
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 7)
    }
}
