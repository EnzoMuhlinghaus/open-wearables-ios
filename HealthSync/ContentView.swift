import SwiftUI
import OpenWearablesHealthSDK

final class SyncModel: ObservableObject {
    @Published var log: [String] = []
    @Published var isSignedIn = false
    @Published var authGranted = false
    @Published var isSyncing = false

    private let sdk = OpenWearablesHealthSDK.shared

    /// The HealthKit types we actually consume. Keeping this list small (instead
    /// of all 84 SDK types) speeds sync enormously: the SDK's round-robin engine
    /// divides each upload chunk across every tracked type, so fewer types = far
    /// larger chunks per type and far fewer per-round HealthKit queries.
    private let healthTypes: [HealthDataType] = [
        .steps,
        .distanceWalkingRunning,
        .activeEnergy,
        .heartRate,
        .restingHeartRate,
        .heartRateVariabilitySDNN,
        .vo2Max,
        .bodyMass,
        .sleep,
        .workout,
    ]

    init() {
        sdk.onLog = { [weak self] message in
            DispatchQueue.main.async { self?.appendLog(message) }
        }
        sdk.onAuthError = { [weak self] statusCode, message in
            DispatchQueue.main.async { self?.appendLog("Auth error \(statusCode): \(message)") }
        }
    }

    func configureAndSignIn() {
        sdk.configure(host: Config.apiHost)
        sdk.signIn(userId: Secrets.userId, accessToken: nil, refreshToken: nil, apiKey: Secrets.apiKey)
        isSignedIn = true
        appendLog("Signed in (API key) — host \(Config.apiHost)")
    }

    func requestAuthorization() {
        sdk.requestAuthorization(types: healthTypes) { [weak self] granted in
            DispatchQueue.main.async {
                self?.authGranted = granted
                self?.appendLog(granted ? "HealthKit access granted" : "HealthKit access denied")
            }
        }
    }

    func startSync() {
        // Bound the export window to 90 days. Without this the SDK does a FULL
        // export of all Apple Health history, and it re-triggers that full export
        // on every reinstall (free signing wipes its anchors). 90 days covers the
        // digests and keeps reinstall re-exports fast. mellotron stays analysis-only;
        // the iPhone remains the full archive.
        sdk.startBackgroundSync(syncDaysBack: 90) { [weak self] started in
            DispatchQueue.main.async {
                self?.isSyncing = started
                self?.appendLog(started ? "Background sync started" : "Background sync failed to start")
            }
        }
    }

    func syncNow() {
        sdk.syncNow { [weak self] in
            DispatchQueue.main.async { self?.appendLog("Manual sync finished") }
        }
    }

    func stopSync() {
        sdk.stopBackgroundSync()
        isSyncing = false
        appendLog("Background sync stopped")
    }

    func signOut() {
        sdk.signOut()
        isSignedIn = false
        authGranted = false
        appendLog("Signed out")
    }

    private func appendLog(_ message: String) {
        log.append("[\(Self.timestamp())] \(message)")
        if log.count > 200 { log.removeFirst(log.count - 200) }
    }

    private static func timestamp() -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f.string(from: Date())
    }
}

struct ContentView: View {
    @StateObject private var model = SyncModel()

    var body: some View {
        NavigationStack {
            List {
                Section("Status") {
                    LabeledContent("Signed in", value: model.isSignedIn ? "yes" : "no")
                    LabeledContent("HealthKit access", value: model.authGranted ? "granted" : "no")
                    LabeledContent("Background sync", value: model.isSyncing ? "running" : "stopped")
                }
                Section("Setup (in order)") {
                    Button("1. Configure & sign in") { model.configureAndSignIn() }
                    Button("2. Request HealthKit access") { model.requestAuthorization() }
                        .disabled(!model.isSignedIn)
                    Button("3. Start background sync") { model.startSync() }
                        .disabled(!model.authGranted)
                }
                Section("Manual") {
                    Button("Sync now") { model.syncNow() }
                        .disabled(!model.isSignedIn)
                    Button("Stop background sync", role: .destructive) { model.stopSync() }
                        .disabled(!model.isSyncing)
                    Button("Sign out", role: .destructive) { model.signOut() }
                        .disabled(!model.isSignedIn)
                }
                Section("Log") {
                    ForEach(model.log.reversed(), id: \.self) { line in
                        Text(line).font(.caption.monospaced())
                    }
                }
            }
            .navigationTitle("HealthSync")
        }
    }
}
