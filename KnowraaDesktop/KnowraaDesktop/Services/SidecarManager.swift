import Foundation
import Observation

@MainActor
@Observable
final class SidecarManager {
    static let shared = SidecarManager()

    enum Status {
        case starting
        case ready
        case error(String)
    }

    private(set) var status: Status = .starting

    @ObservationIgnored private var process: Process?
    @ObservationIgnored private let maxHealthCheckAttempts = 600
    @ObservationIgnored private let healthPollIntervalNanoseconds: UInt64 = 500_000_000

    private init() {}

    func start() async {
        status = .starting

        if await checkHealth() {
            status = .ready
            return
        }

        guard let sidecarURL = Bundle.main.url(forAuxiliaryExecutable: "knowraa-sidecar") else {
            status = .error("Failed to find sidecar executable")
            return
        }

        let process = Process()
        process.executableURL = sidecarURL
        process.arguments = []

        var environment = ProcessInfo.processInfo.environment
        environment["HOME"] = FileManager.default.homeDirectoryForCurrentUser.path
        process.environment = environment

        do {
            try process.run()
            self.process = process
        } catch {
            status = .error("Failed to start sidecar: \(error.localizedDescription)")
            return
        }

        for _ in 0..<maxHealthCheckAttempts {
            try? await Task.sleep(nanoseconds: healthPollIntervalNanoseconds)

            if await checkHealth() {
                status = .ready
                return
            }
        }

        status = .error("Sidecar failed to respond")
    }

    func stop() {
        process?.terminate()
        process = nil
    }

    @discardableResult
    private func checkHealth() async -> Bool {
        guard let health = try? await APIClient.shared.health() else {
            return false
        }

        return health.status == "ok"
    }
}
