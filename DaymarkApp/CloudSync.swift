import Foundation
import CommonCrypto
import ImageIO
import Observation
import Network
import Security
import UIKit
import DaymarkCore

struct CloudSession: Codable, Equatable {
    let username: String
    let deviceID: String
    let token: String
}

struct SyncDevice: Codable, Identifiable {
    let id: String
    let name: String
}

private struct SyncPage: Decodable {
    let changes: [CloudChange]
    let more: Bool
}

private struct SyncWrite: Codable {
    let key: String
    let base: Int
    let op: UUID
    let value: CloudValue
}

private struct SyncLedger: Codable {
    let owner: String
    var merge = CloudMergeState()
    var inFlight: SyncWrite?
    var lastSuccess: Date?
}

private enum SyncError: LocalizedError {
    case status(Int), storage, unavailableImage, accountMismatch, invalidUsername, weakPassword, invalidSetupCode, setupClosed
    var errorDescription: String? {
        switch self {
        case .invalidUsername: l("账号需为 3–40 个字母、数字、下划线或短横线。", "Use 3–40 letters, numbers, underscores or hyphens.")
        case .weakPassword: l("新密码至少需要 12 个字符。", "Use at least 12 characters for the new password.")
        case .invalidSetupCode: l("设置码不正确或已过期。", "The setup code is incorrect or expired.")
        case .setupClosed: l("首个账号已经创建，请用账号和密码登录。", "The first account already exists. Sign in with its username and password.")
        case .status(401): l("账号或密码有误，或登录已失效。", "Incorrect credentials or expired session.")
        case .status(413): l("云端同步空间或单次上传大小已达上限。", "Cloud storage or the upload size limit was reached.")
        case .status(429): l("尝试次数过多，请稍后再试。", "Too many attempts. Try again later.")
        case .status: l("同步服务暂时无法完成请求。", "The sync service couldn't complete the request.")
        case .unavailableImage: l("找不到可同步的图片。", "The image to sync is unavailable.")
        case .storage: l("无法读取或保存同步资料。", "Couldn't read or save sync data.")
        case .accountMismatch: l("此资料库已绑定另一账号，请使用原账号登录。", "This library is linked to another account. Sign in with the original account.")
        }
    }
}

@MainActor @Observable
final class CloudSync {
    private(set) var account: CloudSession?
    private(set) var busy = false
    private(set) var error: String?
    private(set) var devices: [SyncDevice] = []
    private var ledger: SyncLedger?
    private var libraryGeneration = UUID()
    private let folder: URL
    private let endpoint = URL(string: "https://daymark-sync.white-bright.workers.dev/v1/")!
    private let network = NWPathMonitor()
    private nonisolated static let imageLimit = 512 * 1024
    private var active = false
    private var scheduled: Task<Void, Never>?
    private var retryDelay = 5
    @ObservationIgnored private lazy var http: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 30
        config.urlCache = nil
        return URLSession(configuration: config)
    }()

    var lastSuccess: Date? { ledger?.lastSuccess }
    var conflicts: [CloudChange] { ledger?.merge.conflicts.values.sorted { $0.key < $1.key } ?? [] }
    var needsFirstSyncConfirmation: Bool { ledger == nil }
    private var ledgerURL: URL { folder.appendingPathComponent("cloud-sync.json") }

    init(folder: URL) {
        self.folder = folder
        if FileManager.default.fileExists(atPath: ledgerURL.path) {
            do { ledger = try JSONDecoder().decode(SyncLedger.self, from: Data(contentsOf: ledgerURL)) }
            catch { self.error = SyncError.storage.localizedDescription; return }
        }
        if let session = try? loadSession(), session.username == ledger?.owner { account = session }
    }

    /// A missing file or recovered library is never evidence of explicit deletions.
    func resetBaselineForRecovery() throws {
        guard let ledger, ledger.merge.hasCloudHistory || ledger.inFlight != nil else { return }
        let retained = folder.appendingPathComponent("before-cloud-recovery-\(UUID().uuidString).json")
        try JSONEncoder().encode(ledger).write(to: retained, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        try persist(SyncLedger(owner: ledger.owner))
        libraryGeneration = UUID()
    }

    func start(store: DayStore) {
        network.pathUpdateHandler = { [weak self, weak store] path in
            guard path.status == .satisfied else { return }
            Task { @MainActor in
                if let self, let store { self.schedule(store, seconds: 0) }
            }
        }
        network.start(queue: DispatchQueue(label: "app.daymark.sync.network"))
    }

    func setActive(_ active: Bool, store: DayStore) {
        self.active = active
        if active { schedule(store, seconds: 0) }
        else { scheduled?.cancel(); scheduled = nil }
    }

    func localEdit(_ store: DayStore) { schedule(store, seconds: 2) }

    func pendingCount(_ store: DayStore) -> Int {
        guard let merge = ledger?.merge else { return 0 }
        return merge.pending(local: store.snapshot.cloudValues(known: merge.known)).count + merge.rejectedCount
    }

    func signIn(username: String, password: String, setupCode: String? = nil, store: DayStore) async throws {
        guard !busy, account == nil else { return }
        let name = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard name.range(of: #"^[a-z0-9_-]{3,40}$"#, options: .regularExpression) != nil else { throw SyncError.invalidUsername }
        if setupCode != nil, password.count < 12 { throw SyncError.weakPassword }
        if let ledger, ledger.owner != name { throw SyncError.accountMismatch }
        guard ledger != nil || !FileManager.default.fileExists(atPath: ledgerURL.path) else { throw SyncError.storage }
        busy = true
        defer { busy = false }
        struct Credentials: Encodable { let username: String; let proof: String; let device: String; var invite: String? }
        let proof = try await Task.detached(priority: .utility) {
            try Self.passwordProof(password: password, username: name)
        }.value
        var credentials = Credentials(username: name, proof: proof, device: String(UIDevice.current.name.prefix(64)), invite: nil)
        if let setupCode {
            credentials.invite = setupCode.trimmingCharacters(in: .whitespacesAndNewlines)
            guard credentials.invite?.range(of: #"^[A-Za-z0-9_-]{32}$"#, options: .regularExpression) != nil else {
                throw SyncError.invalidSetupCode
            }
            do {
                _ = try await request("setup", method: "POST", body: JSONEncoder().encode(credentials))
            } catch SyncError.status(401) {
                throw SyncError.invalidSetupCode
            } catch SyncError.status(409) {
                throw SyncError.setupClosed
            }
            credentials.invite = nil
        }
        let data = try JSONEncoder().encode(credentials)
        let (response, _) = try await request("login", method: "POST", body: data)
        let session = try JSONDecoder().decode(CloudSession.self, from: response)
        guard name == session.username else { throw SyncError.storage }
        if ledger == nil {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let backup = folder.appendingPathComponent("before-cloud-\(UUID().uuidString).json")
            try store.backup().write(to: backup, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            try persist(SyncLedger(owner: name))
        }
        try saveSession(session)
        account = session
        error = nil
        schedule(store, seconds: 0)
    }

    private nonisolated static func passwordProof(password: String, username: String) throws -> String {
        let salt = Array("daymark-login-v1:\(username)".utf8)
        let passwordLength = password.utf8.count
        guard (1...1024).contains(passwordLength) else { throw SyncError.status(401) }
        var key = [UInt8](repeating: 0, count: 32)
        let keyLength = key.count
        let status = password.withCString { pointer in
            CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), pointer, passwordLength,
                                  salt, salt.count, CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                                  600_000, &key, keyLength)
        }
        guard status == kCCSuccess else { throw SyncError.storage }
        return key.map { String(format: "%02x", $0) }.joined()
    }

    func sync(_ store: DayStore) async {
        guard let account, var state = ledger, !busy, store.canSync, store.openEditors.isEmpty else { return }
        busy = true
        error = nil
        let generation = libraryGeneration
        defer { busy = false }
        do {
            if let write = state.inFlight { try await send(write, state: &state, account: account, generation: generation) }
            try await pull(store, state: &state, account: account, generation: generation)
            let local = store.snapshot.cloudValues(known: state.merge.known)
            state.merge.discardObsoleteRejections(local: local)
            let keys = state.merge.pending(local: local)
            var oversizedImage = false
            for key in keys {
                guard store.canSync, store.openEditors.isEmpty else { break }
                let value = store.snapshot.cloudValue(for: key, known: state.merge.known[key]) ?? .deleted
                if value == (state.merge.known[key]?.value ?? .deleted) { continue }
                if let name = value.image {
                    do { try await upload(name, store: store, account: account) }
                    catch SyncError.status(413) { oversizedImage = true; continue }
                    catch SyncError.unavailableImage {
                        guard generation == libraryGeneration else { throw CancellationError() }
                        state.merge.reject(key: key, value: value)
                        try persist(state)
                        continue
                    }
                }
                guard generation == libraryGeneration else { throw CancellationError() }
                let write = SyncWrite(key: key, base: state.merge.known[key]?.version ?? 0, op: UUID(), value: value)
                state.inFlight = write
                try persist(state)
                try await send(write, state: &state, account: account, generation: generation)
            }
            guard generation == libraryGeneration else { throw CancellationError() }
            let current = store.snapshot.cloudValues(known: state.merge.known)
            state.merge.discardObsoleteRejections(local: current)
            if oversizedImage {
                error = SyncError.status(413).localizedDescription
                schedule(store, seconds: 120)
            } else if state.merge.rejectedCount > 0 {
                error = l("部分记录留在本机。请检查内容或缩短过长的记录，再重新同步。", "Some records remain on this device. Review or shorten them, then sync again.")
                schedule(store, seconds: 30)
            } else {
                state.lastSuccess = Date()
                schedule(store, seconds: state.merge.pending(local: current).isEmpty ? 30 : 2)
            }
            try persist(state)
            retryDelay = 5
        } catch is CancellationError {
            schedule(store, seconds: 0)
        } catch {
            record(error)
            let delay = retryDelay
            retryDelay = min(120, delay * 2)
            schedule(store, seconds: delay)
        }
    }

    private func pull(_ store: DayStore, state: inout SyncLedger, account: CloudSession, generation: UUID) async throws {
        var more = true
        while more {
            let (data, _) = try await request("changes?after=\(state.merge.cursor)", account: account)
            let page = try JSONDecoder().decode(SyncPage.self, from: data)
            guard !page.more || !page.changes.isEmpty else { throw SyncError.storage }
            for change in page.changes where change.version > (state.merge.known[change.key]?.version ?? 0) {
                if let name = change.value.image { try await download(name, store: store, account: account) }
            }
            // Re-read the local snapshot after network awaits so edits made during a download survive.
            guard generation == libraryGeneration else { throw CancellationError() }
            if !store.canSync || !store.openEditors.isEmpty { throw CancellationError() }
            var incoming: [CloudChange] = []
            let local = store.snapshot.cloudValues(known: state.merge.known)
            for change in page.changes {
                let value = change.key == "order"
                    ? store.snapshot.orderForCloudMerge(known: state.merge.known)
                    : local[change.key]
                if state.merge.observe(change, local: value) { incoming.append(change) }
            }
            if !incoming.isEmpty, !incoming.contains(where: { $0.key == "order" }),
               state.merge.conflicts["order"] == nil,
               store.snapshot.orderForCloudMerge(known: state.merge.known) == state.merge.known["order"]?.value,
               let order = state.merge.known["order"] {
                incoming.append(order)
            }
            if !incoming.isEmpty { try store.applyCloudChanges(incoming) }
            state.merge.cursor = page.changes.last?.version ?? state.merge.cursor
            try persist(state)
            more = page.more
        }
    }

    private func send(_ write: SyncWrite, state: inout SyncLedger, account: CloudSession, generation: UUID) async throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let payload = try encoder.encode(write)
        let data: Data
        let status: Int
        do {
            (data, status) = try await request("changes", method: "POST", body: payload, account: account, allowConflict: true)
        } catch SyncError.status(let code) where [400, 413, 422].contains(code) {
            guard generation == libraryGeneration else { throw CancellationError() }
            state.merge.reject(key: write.key, value: write.value)
            state.inFlight = nil
            try persist(state)
            return
        }
        guard generation == libraryGeneration else { throw CancellationError() }
        let change = try JSONDecoder().decode(CloudChange.self, from: data)
        guard change.key == write.key else { throw SyncError.storage }
        state.merge.known[change.key] = change
        if status == 409 && change.value != write.value { state.merge.conflicts[change.key] = change }
        state.inFlight = nil
        try persist(state)
    }

    func resolve(_ change: CloudChange, keepLocal: Bool, store: DayStore) async {
        guard let account, var state = ledger, state.merge.conflicts[change.key] == change,
              !busy, store.canSync, store.openEditors.isEmpty else { return }
        busy = true
        let generation = libraryGeneration
        defer { busy = false }
        do {
            if !keepLocal {
                if let name = change.value.image { try await download(name, store: store, account: account) }
                guard generation == libraryGeneration, store.canSync, store.openEditors.isEmpty else { return }
                try store.applyCloudChanges([change])
            }
            state.merge.conflicts.removeValue(forKey: change.key)
            try persist(state)
            schedule(store, seconds: 0)
        } catch { record(error) }
    }

    func loadDevices() async {
        guard let account else { return }
        do {
            let (data, _) = try await request("devices", account: account)
            guard self.account == account else { return }
            devices = try JSONDecoder().decode([SyncDevice].self, from: data)
        } catch { if self.account == account { record(error) } }
    }

    func revokeDevice(_ id: String) async {
        guard let account, UUID(uuidString: id) != nil, !busy else { return }
        busy = true
        do {
            _ = try await request("devices/\(id)", method: "DELETE", account: account)
            if id == account.deviceID { clearSession() }
        } catch { record(error) }
        busy = false
        await loadDevices()
    }

    private func schedule(_ store: DayStore, seconds: Int) {
        guard account != nil, active else { return }
        scheduled?.cancel()
        scheduled = Task { [weak self, weak store] in
            do { try await Task.sleep(for: .seconds(seconds)) } catch { return }
            guard let self, let store, !Task.isCancelled else { return }
            self.scheduled = nil
            guard store.canSync else { return }
            if self.busy || !store.openEditors.isEmpty { self.schedule(store, seconds: 5); return }
            await self.sync(store)
        }
    }

    private func upload(_ name: String, store: DayStore, account: CloudSession) async throws {
        guard let url = store.imageURL(name) else { throw SyncError.unavailableImage }
        let bytes = try await Task.detached(priority: .utility) { try Self.compressedImage(url) }.value
        do { _ = try await request("images/\(name)", method: "PUT", body: bytes, account: account, mime: "image/jpeg") }
        catch SyncError.status(let code) where [400, 409, 422].contains(code) { throw SyncError.unavailableImage }
    }

    private nonisolated static func compressedImage(_ url: URL) throws -> Data {
        guard let original = try? Data(contentsOf: url) else { throw SyncError.unavailableImage }
        if original.count <= imageLimit, original.starts(with: [255, 216, 255]) { return original }
        guard let source = CGImageSourceCreateWithData(original as CFData, [kCGImageSourceShouldCache: false] as CFDictionary)
        else { throw SyncError.unavailableImage }
        for size in [1280, 960, 640] {
            let options = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: size
            ] as CFDictionary
            guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options) else { continue }
            for quality in [0.82, 0.65, 0.48] {
                if let bytes = UIImage(cgImage: image).jpegData(compressionQuality: quality), bytes.count <= imageLimit {
                    return bytes
                }
            }
        }
        throw SyncError.status(413)
    }

    private func download(_ name: String, store: DayStore, account: CloudSession) async throws {
        guard let url = store.imageURL(name) else { throw SyncError.storage }
        if FileManager.default.fileExists(atPath: url.path) { return }
        let (bytes, _) = try await request("images/\(name)", account: account)
        guard bytes.count <= Self.imageLimit, UIImage(data: bytes) != nil else { throw SyncError.storage }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try bytes.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    private func request(_ path: String, method: String = "GET", body: Data? = nil,
                         account: CloudSession? = nil, mime: String = "application/json",
                         allowConflict: Bool = false) async throws -> (Data, Int) {
        guard let url = URL(string: path, relativeTo: endpoint) else { throw SyncError.storage }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Daymark-iOS", forHTTPHeaderField: "User-Agent")
        if let account { request.setValue("Bearer \(account.token)", forHTTPHeaderField: "Authorization") }
        if let body { request.httpBody = body; request.setValue(mime, forHTTPHeaderField: "Content-Type") }
        let (data, response) = try await http.data(for: request)
        guard let response = response as? HTTPURLResponse else { throw SyncError.storage }
        guard (200..<300).contains(response.statusCode) || (allowConflict && response.statusCode == 409) else {
            throw SyncError.status(response.statusCode)
        }
        return (data, response.statusCode)
    }

    private func persist(_ value: SyncLedger) throws {
        try JSONEncoder().encode(value).write(to: ledgerURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        ledger = value
    }

    private func record(_ failure: any Error) {
        if case SyncError.status(401) = failure { clearSession() }
        error = failure.localizedDescription
    }

    private var keychainQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "Daymark cloud session",
         kSecAttrAccount as String: "active"]
    }

    private func loadSession() throws -> CloudSession? {
        var query = keychainQuery
        query[kSecReturnData as String] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else { throw SyncError.storage }
        return try JSONDecoder().decode(CloudSession.self, from: data)
    }

    private func saveSession(_ session: CloudSession) throws {
        let data = try JSONEncoder().encode(session)
        let query = keychainQuery
        let attributes = [kSecValueData as String: data]
        let updated = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updated == errSecSuccess { return }
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        guard updated == errSecItemNotFound, SecItemAdd(add as CFDictionary, nil) == errSecSuccess else { throw SyncError.storage }
    }

    private func clearSession() {
        scheduled?.cancel()
        scheduled = nil
        account = nil
        devices = []
        SecItemDelete(keychainQuery as CFDictionary)
    }
}
