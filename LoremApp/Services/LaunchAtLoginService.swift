import ServiceManagement

/// Registers Lorem to start at login.
///
/// `SMAppService.mainApp` registers the app itself, so there is no helper bundle
/// and no privileged installation — which is what keeps this compatible with
/// the App Store and free of extra privileges.
struct LaunchAtLoginService {

    /// Whether the app is currently set to launch at login.
    ///
    /// `.requiresApproval` means the user disabled it in System Settings, so it
    /// is reported as off: the app is not going to launch.
    var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    /// Whether the user has to approve the login item in System Settings before
    /// it takes effect.
    var needsApproval: Bool {
        SMAppService.mainApp.status == .requiresApproval
    }

    func setEnabled(_ isEnabled: Bool) throws {
        if isEnabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }

    /// Opens the System Settings pane listing login items, for when approval is
    /// needed. There is no way to grant it programmatically, by design.
    func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
