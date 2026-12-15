import ServiceManagement

/// Launch at login via SMAppService (only works from a bundled .app).
enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func setEnabled(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("SpaceOverlay: login item change failed: \(error)")
        }
    }
}
