import AppKit

/// Information about a running application.
public struct AppInfo: Sendable {
    public let name: String
    public let pid: pid_t
    public let bundleIdentifier: String?
    public let isActive: Bool
    public let isHidden: Bool
    public let activationPolicy: String
}

/// Enumerate running applications.
@MainActor
public enum AXApplication {

    /// List running applications.
    /// - Parameter includeBackground: If true, include background-only apps (those without UI).
    public static func listApplications(includeBackground: Bool = false) -> [AppInfo] {
        let workspace = NSWorkspace.shared
        let apps = workspace.runningApplications

        var result: [AppInfo] = []
        for app in apps {
            let policy: NSApplication.ActivationPolicy
            switch app.activationPolicy {
            case .regular:
                policy = .regular
            case .accessory:
                policy = .accessory
            case .prohibited:
                policy = .prohibited
            @unknown default:
                policy = .prohibited
            }

            // Skip background-only apps unless requested
            if !includeBackground && policy == .prohibited {
                continue
            }

            let policyStr: String
            switch policy {
            case .regular: policyStr = "regular"
            case .accessory: policyStr = "accessory"
            case .prohibited: policyStr = "background"
            @unknown default: policyStr = "unknown"
            }

            result.append(AppInfo(
                name: app.localizedName ?? "unknown",
                pid: app.processIdentifier,
                bundleIdentifier: app.bundleIdentifier,
                isActive: app.isActive,
                isHidden: app.isHidden,
                activationPolicy: policyStr
            ))
        }

        return result.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
