import SwiftUI
import Combine

/// OPPO CPE 状态管理
@MainActor
final class OppoStore: ObservableObject {
    @Published var status = OppoStatus()
    @Published var hosts: [OppoHost] = []
    @Published var isLoggedIn = false
    @Published var isLoading = false
    @Published var errorText: String?
    @Published var toastText: String?
    @Published var toastKind: ToastKind = .info

    @Published var realtimeRx: Double = 0      // bps
    @Published var realtimeTx: Double = 0
    @Published var activeProfile: OppoProfile?

    @Published var refreshInterval: Double {
        didSet { UserDefaults.standard.set(refreshInterval, forKey: "oppo.rate") }
    }

    /// 速率专用轮询（高频，300ms）
    private var speedTask: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?
    private var lastTick = Date()
    private var hostsAt: Date = .distantPast
    /// 是否正在自动重连
    @Published var reconnecting = false
    /// 连续失败次数
    private var emptyStreak = 0
    private var toastTask: Task<Void, Never>?

    init() {
        let saved = UserDefaults.standard.double(forKey: "oppo.rate")
        refreshInterval = saved > 0 ? saved : 1.0
    }

    // MARK: 登录

    func login(profile p: OppoProfile) async -> Bool {
        activeProfile = p
        isLoading = true
        errorText = nil
        defer { isLoading = false }

        // 记住凭据，供会话断开后自动重连
        await OppoBridge.shared.rememberCredentials(host: p.host, user: p.user, pass: p.password)

        let ok = await OppoBridge.shared.login(host: p.host, user: p.user, password: p.password)
        guard ok else {
            errorText = await OppoBridge.shared.lastError ?? "登录失败"
            return false
        }

        // 取一次数据确认
        for i in 1...3 {
            await fetchStatus()
            if !status.raw.isEmpty { break }
            if i < 3 { try? await Task.sleep(nanoseconds: 800_000_000) }
        }
        guard !status.raw.isEmpty else {
            errorText = "登录成功但读不到数据"
            return false
        }

        OppoProfileStore.upsert(p)
        OppoProfileStore.activeID = p.id
        isLoggedIn = true
        startPolling()
        return true
    }

    func tryAutoLogin() async {
        let auto = UserDefaults.standard.object(forKey: "oppo.autoLogin") as? Bool ?? true
        guard auto else { return }
        guard let p = OppoProfileStore.active, !p.password.isEmpty else { return }
        _ = await login(profile: p)
    }

    func logout() {
        stopPolling()
        realtimeRx = 0
        realtimeTx = 0
        isLoggedIn = false
        status = OppoStatus()
        hosts = []
        activeProfile = nil
    }

    // MARK: 轮询

    func startPolling() {
        stopPolling()
        lastTick = Date()

        // 速率任务：1 秒读一次（页面约 5 秒才变，读太快没意义）
        speedTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                await self.pollSpeed()
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }

        // ② 慢数据任务：信号/设备/流量/终端
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                await self.fetchStatus()
                self.lastTick = Date()
                let ns = UInt64(max(0.8, self.refreshInterval) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: ns)
            }
        }
    }

    /// 只取速率（高频）
    private func pollSpeed() async {
        guard isLoggedIn, !reconnecting else { return }
        let raw = await OppoBridge.shared.fetchSpeeds()
        if raw.0 == 0 && raw.1 == 0 {
            // 可能页面还没渲染好，跳过这次
            return
        }
        realtimeRx = raw.0
        realtimeTx = raw.1
    }

    func stopPolling() {
        pollTask?.cancel()
        pollTask = nil
        speedTask?.cancel()
        speedTask = nil
    }

    func ensureAlive() {
        guard isLoggedIn else { return }

        // 正在重连时不打断
        if reconnecting { return }

        if pollTask == nil || (pollTask?.isCancelled ?? true) {
            startPolling()
            return
        }
        // 30 秒没心跳 → 重启轮询
        if Date().timeIntervalSince(lastTick) > 30 {
            startPolling()
        }
    }

    // MARK: 取数

    func fetchStatus() async {
        // 首页文本解析（信号/设备/流量）
        let d = await OppoBridge.shared.fetchDashboard()

        if d.isEmpty {
            // 取不到数据：先看是不是会话断了
            await handleEmptyData()
            return
        }

        let n = OppoNormalizer.normalize(d)
        var v = status.raw
        for (k, val) in n { v[k] = val }
        status.raw = v
        OppoBridge.shared.recordSuccess()
        if reconnecting { reconnecting = false }

        // 在线终端（低频，10 秒一次）
        if Date().timeIntervalSince(hostsAt) > 10 {
            hostsAt = Date()
            hosts = await loadHosts()
        }
    }

    func fetchAll() async {
        await fetchStatus()
        hostsAt = Date()
        hosts = await loadHosts()
    }

    private func loadHosts() async -> [OppoHost] {
        let raw = await OppoBridge.shared.fetchHosts()
        return raw.map { h in
            OppoHost(name: h["name"] ?? "",
                     ip: h["ip"] ?? "",
                     mac: h["mac"] ?? "",
                     iface: friendlyIface(h["iface"] ?? ""),
                     upRate: h["up"] ?? "0",
                     downRate: h["down"] ?? "0")
        }.sorted { $0.ip < $1.ip }
    }

    /// 接口名美化
    private func friendlyIface(_ s: String) -> String {
        let u = s.uppercased()
        if u.contains("ETH") || u.contains("LAN") || u.contains("WIRED") { return "有线" }
        if u.contains("5G") || u.contains("5GHZ") { return "5G Wi-Fi" }
        if u.contains("2.4") || u.contains("24G") { return "2.4G Wi-Fi" }
        if u.isEmpty { return "Wi-Fi" }
        return s
    }

    /// 数据为空时的处理：判断会话是否失效，必要时自动重连
    private func handleEmptyData() async {
        emptyStreak += 1

        // 前 2 次可能只是网络抖动，不急着判定
        if emptyStreak < 2 { return }

        // 检查会话
        let alive = await OppoBridge.shared.isSessionAlive()
        if alive {
            emptyStreak = 0
            return
        }

        // 会话已失效 → 自动重连
        guard activeProfile != nil else { return }
        guard !reconnecting else { return }

        reconnecting = true
        toast("会话已断开，正在重连…", kind: .info)

        let ok = await OppoBridge.shared.reloginIfNeeded()
        if ok {
            emptyStreak = 0
            reconnecting = false
            toast("已自动重新连接", kind: .success)
            // 立刻刷新一次
            await fetchStatus()
        } else {
            reconnecting = false
            // 连续 3 次重连失败 → 退出登录，让用户手动处理
            if OppoBridge.shared.failStreak >= 3 {
                toast("重连失败，请重新登录", kind: .error)
                isLoggedIn = false
                errorText = "会话已失效，请重新登录"
                stopPolling()
            }
        }
    }

    /// 回到前台时的体检
    /// 后台待久了会话会被服务端踢掉，这里主动检查一次
    func checkOnForeground() async {
        guard isLoggedIn, !reconnecting else { return }

        let alive = await OppoBridge.shared.isSessionAlive()
        if alive {
            await fetchStatus()
            return
        }

        // 失效 → 自动重连
        reconnecting = true
        toast("会话已断开，正在重连…", kind: .info)
        let ok = await OppoBridge.shared.reloginIfNeeded()
        reconnecting = false

        if ok {
            toast("已自动重新连接", kind: .success)
            await fetchAll()
        } else {
            toast("重连失败，请重新登录", kind: .error)
            isLoggedIn = false
            errorText = "会话已失效，请重新登录"
            stopPolling()
        }
    }

    // MARK: 操作

    func reboot() async -> Bool {
        let r = await OppoBridge.shared.post("reboot", [:])
        return r["__err"] == nil
    }

    // MARK: Toast

    func toast(_ msg: String, kind: ToastKind = .info) {
        toastText = msg
        toastKind = kind
        toastTask?.cancel()
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if !Task.isCancelled { toastText = nil }
        }
    }
}

enum ToastKind {
    case info, success, error
}
