import SwiftUI

/// Shell for Settings. Phase 7 adds launch at login, the copy confirmation
/// preference and the default style and amount.
struct SettingsView: View {
    var body: some View {
        Form {
            Section {
                LabeledContent("Settings") {
                    Text("Preferences arrive in a later phase.")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
    }
}
