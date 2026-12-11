import Foundation

/// OPPO CPE 数据模型
struct OppoStatus {
    var raw: [String: String] = [:]

    subscript(k: String) -> String { raw[k] ?? "" }

    func int(_ k: String) -> Int { Int(raw[k] ?? "") ?? 0 }
    func double(_ k: String) -> Double { Double(raw[k] ?? "") ?? 0 }

    var isOnline: Bool {
        let s = self["wanStatus"].lowercased()
        return s.contains("connect") || s == "1" || self["netStatus"] == "1"
    }

    var carrierName: String {
        let c = self["carrier"]
        if !c.isEmpty { return c }
        switch self["plmn"] {
        case "46000": return "中国移动"
        case "46001": return "中国联通"
        case "46011": return "中国电信"
        default: return c.isEmpty ? "未知运营商" : c
        }
    }

    var netModeText: String {
        switch self["netmode"] {
        case "5": return "5G"
        case "4": return "4G"
        default: return self["netmode"].isEmpty ? "--" : self["netmode"]
        }
    }
}

/// 在线终端
struct OppoHost: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var ip: String
    var mac: String
    var iface: String        // 2.4G / 5G / 有线
    var upRate: String
    var downRate: String

    var isWired: Bool {
        iface.uppercased().contains("ETH") { return true }
        return false
    }
}

/// 设备档案
struct OppoProfile: Codable, Identifiable, Equatable {
    var id: String = UUID().uuidString
    var name: String
    var host: String
    var user: String
    var password: String

    var displayTitle: String { name.isEmpty ? host : name }

    static func make(host: String = "192.168.0.1") -> OppoProfile {
        OppoProfile(name: "OPPO CPE", host: host, user: "admin", password: "")
    }
}

/// 档案存储
enum OppoProfileStore {
    private static let key = "oppo.profiles"
    private static let activeKey = "oppo.activeID"

    static func loadAll() -> [OppoProfile] {
        guard let d = UserDefaults.standard.data(forKey: key),
              let arr = try? JSONDecoder().decode([OppoProfile].self, from: d) else { return [] }
        return arr
    }

    static func saveAll(_ arr: [OppoProfile]) {
        if let d = try? JSONEncoder().encode(arr) {
            UserDefaults.standard.set(d, forKey: key)
        }
    }

    static func upsert(_ p: OppoProfile) {
        var arr = loadAll()
        if let i = arr.firstIndex(where: { $0.host == p.host }) {
            arr[i] = p
        } else {
            arr.append(p)
        }
        saveAll(arr)
    }

    static var activeID: String? {
        get { UserDefaults.standard.string(forKey: activeKey) }
        set { UserDefaults.standard.set(newValue, forKey: activeKey) }
    }

    static var active: OppoProfile? {
        guard let id = activeID else { return loadAll().first }
        return loadAll().first { $0.id == id } ?? loadAll().first
    }
}
