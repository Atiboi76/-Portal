import Foundation
import Combine

@MainActor
final class DeepLinkManager: ObservableObject {
    static let shared = DeepLinkManager()

    enum Destination: Equatable {
        case cafeteria
        case schedule
    }

    @Published var pendingDestination: Destination?
    @Published var shouldAutoLoginForDeepLink = false

    private init() {}

    func handle(_ url: URL) {
        guard url.scheme == "cubis" else { return }

        switch url.host?.lowercased() {
        case "cafeteria":
            pendingDestination = .cafeteria
        case "schedule":
            pendingDestination = .schedule
            shouldAutoLoginForDeepLink = true
        default:
            break
        }
    }

    func consumeAutoLoginRequest() {
        shouldAutoLoginForDeepLink = false
    }

    func clearDestination() {
        pendingDestination = nil
    }
}
