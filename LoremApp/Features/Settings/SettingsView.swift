import SwiftUI

/// Settings, kept to the four the specification names.
struct SettingsView: View {
    @Environment(AppModel.self) private var model

    @State private var launchAtLogin = false
    @State private var needsLoginApproval = false
    @State private var launchAtLoginError: String?

    private let launchService = LaunchAtLoginService()

    var body: some View {
        @Bindable var model = model

        Form {
            Section {
                Toggle("Open Lorem at login", isOn: launchAtLoginBinding)

                if needsLoginApproval {
                    HStack {
                        Text("Lorem needs approval in System Settings before it can open at login.")
                            .font(.callout)
                            .foregroundStyle(.secondary)

                        Button("Open Login Items") {
                            launchService.openSystemSettings()
                        }
                    }
                }

                if let launchAtLoginError {
                    Text(launchAtLoginError)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                Toggle("Show confirmation after copying", isOn: $model.showsCopyConfirmation)
            } footer: {
                Text("The menu bar icon briefly shows a checkmark. VoiceOver announces copies either way.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section {
                Toggle("Hide Settings and Quit unless Option is held", isOn: $model.hidesSettingsAndQuit)
            } footer: {
                Text("Their keyboard shortcuts keep working while the menu is open, hidden or not.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section {
                Picker("Default style", selection: $model.defaultStyleID) {
                    Text("First available").tag(UUID?.none)
                    ForEach(model.enabledStyles) { style in
                        Text(style.name).tag(UUID?.some(style.id))
                    }
                }

                Picker("Default amount", selection: $model.defaultAmount) {
                    Text("Last used").tag(GenerationAmount?.none)
                    ForEach(GenerationAmount.allOptions, id: \.rawValue) { amount in
                        Text(amount.displayName).tag(GenerationAmount?.some(amount))
                    }
                }
            } footer: {
                Text("Used the first time Lorem runs. After that it remembers what you chose last.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear(perform: refreshLaunchState)
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { launchAtLogin },
            set: { newValue in
                do {
                    try launchService.setEnabled(newValue)
                    launchAtLoginError = nil
                } catch {
                    launchAtLoginError = error.localizedDescription
                }
                refreshLaunchState()
            }
        )
    }

    private func refreshLaunchState() {
        launchAtLogin = launchService.isEnabled
        needsLoginApproval = launchService.needsApproval
    }
}
