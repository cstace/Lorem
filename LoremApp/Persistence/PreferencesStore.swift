import Foundation

/// Small typed wrapper over `UserDefaults` for the handful of values Lorem
/// remembers between launches.
/// Not `Sendable`: `UserDefaults` is not, and the store is only ever used from
/// the main actor.
struct PreferencesStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// The style chosen last. `nil` before first use, or when the stored style
    /// no longer exists.
    var selectedStyleID: UUID? {
        get {
            guard let raw = defaults.string(forKey: Constants.PreferenceKey.selectedStyleID) else {
                return nil
            }
            return UUID(uuidString: raw)
        }
        nonmutating set {
            defaults.set(newValue?.uuidString, forKey: Constants.PreferenceKey.selectedStyleID)
        }
    }

    /// Whether copying shows its brief menu bar confirmation. On by default.
    var showsCopyConfirmation: Bool {
        get {
            guard defaults.object(forKey: Constants.PreferenceKey.showsCopyConfirmation) != nil else {
                return true
            }
            return defaults.bool(forKey: Constants.PreferenceKey.showsCopyConfirmation)
        }
        nonmutating set {
            defaults.set(newValue, forKey: Constants.PreferenceKey.showsCopyConfirmation)
        }
    }

    /// The style to start from before anything has been chosen.
    ///
    /// The specification is explicit that the previous selection takes
    /// precedence after first use, so this only applies when nothing is stored.
    var defaultStyleID: UUID? {
        get {
            guard let raw = defaults.string(forKey: Constants.PreferenceKey.defaultStyleID) else {
                return nil
            }
            return UUID(uuidString: raw)
        }
        nonmutating set {
            defaults.set(newValue?.uuidString, forKey: Constants.PreferenceKey.defaultStyleID)
        }
    }

    /// The amount to start from before anything has been chosen.
    var defaultAmount: GenerationAmount? {
        get {
            guard
                let raw = defaults.string(forKey: Constants.PreferenceKey.defaultAmount),
                let amount = GenerationAmount(rawValue: raw)
            else {
                return nil
            }
            return amount
        }
        nonmutating set {
            defaults.set(newValue?.rawValue, forKey: Constants.PreferenceKey.defaultAmount)
        }
    }

    /// Whether the user has ever chosen an amount. Distinguishes "never touched"
    /// from "deliberately chose the value that happens to be the fallback".
    var hasChosenAmount: Bool {
        defaults.string(forKey: Constants.PreferenceKey.selectedAmount) != nil
    }

    /// Whether Settings and Quit are kept out of the menu until Option is held.
    ///
    /// Off by default. Lorem has no Dock icon, so a hidden Quit would leave
    /// someone who does not know the gesture no way to quit the app.
    var hidesSettingsAndQuit: Bool {
        get { defaults.bool(forKey: Constants.PreferenceKey.hidesSettingsAndQuit) }
        nonmutating set {
            defaults.set(newValue, forKey: Constants.PreferenceKey.hidesSettingsAndQuit)
        }
    }

    /// How sentences are displayed in the library manager. Display only.
    var previewTypeface: PreviewTypeface {
        get {
            guard
                let raw = defaults.string(forKey: Constants.PreferenceKey.previewTypeface),
                let typeface = PreviewTypeface(rawValue: raw),
                typeface.isAvailable
            else {
                return .system
            }
            return typeface
        }
        nonmutating set {
            defaults.set(newValue.rawValue, forKey: Constants.PreferenceKey.previewTypeface)
        }
    }

    var previewTextSize: PreviewTextSize {
        get {
            guard
                let raw = defaults.string(forKey: Constants.PreferenceKey.previewTextSize),
                let size = PreviewTextSize(rawValue: raw)
            else {
                return .medium
            }
            return size
        }
        nonmutating set {
            defaults.set(newValue.rawValue, forKey: Constants.PreferenceKey.previewTextSize)
        }
    }

    /// The colourway sentences are read against.
    var previewTheme: PreviewTheme {
        get {
            guard
                let raw = defaults.string(forKey: Constants.PreferenceKey.previewTheme),
                let theme = PreviewTheme(rawValue: raw)
            else {
                return .automatic
            }
            return theme
        }
        nonmutating set {
            defaults.set(newValue.rawValue, forKey: Constants.PreferenceKey.previewTheme)
        }
    }

    /// Optional styles the user has chosen to install.
    var installedExtraStyleIDs: Set<UUID> {
        get {
            let raw = defaults.stringArray(forKey: Constants.PreferenceKey.installedExtraStyleIDs) ?? []
            return Set(raw.compactMap(UUID.init(uuidString:)))
        }
        nonmutating set {
            defaults.set(
                newValue.map(\.uuidString),
                forKey: Constants.PreferenceKey.installedExtraStyleIDs
            )
        }
    }

    /// Styles the user has switched off.
    ///
    /// Stored as the disabled set rather than the enabled one so that styles
    /// added later — including bundled styles shipped by an update — are on by
    /// default.
    var disabledStyleIDs: Set<UUID> {
        get {
            let raw = defaults.stringArray(forKey: Constants.PreferenceKey.disabledStyleIDs) ?? []
            return Set(raw.compactMap(UUID.init(uuidString:)))
        }
        nonmutating set {
            defaults.set(newValue.map(\.uuidString), forKey: Constants.PreferenceKey.disabledStyleIDs)
        }
    }

    /// The most recently copied result, so Copy Again survives a relaunch.
    ///
    /// A value that fails to decode is treated as absent rather than throwing:
    /// the worst case is that Copy Again starts out disabled.
    var lastCopied: GeneratedText? {
        get {
            guard let data = defaults.data(forKey: Constants.PreferenceKey.lastCopied) else {
                return nil
            }
            return try? JSONDecoder().decode(GeneratedText.self, from: data)
        }
        nonmutating set {
            guard let newValue, let data = try? JSONEncoder().encode(newValue) else {
                defaults.removeObject(forKey: Constants.PreferenceKey.lastCopied)
                return
            }
            defaults.set(data, forKey: Constants.PreferenceKey.lastCopied)
        }
    }

    /// The amount chosen last. Falls back to a sensible default when nothing is
    /// stored or the stored value is no longer supported.
    var selectedAmount: GenerationAmount {
        get {
            guard
                let raw = defaults.string(forKey: Constants.PreferenceKey.selectedAmount),
                let amount = GenerationAmount(rawValue: raw)
            else {
                return .paragraphs(1)
            }
            return amount
        }
        nonmutating set {
            defaults.set(newValue.rawValue, forKey: Constants.PreferenceKey.selectedAmount)
        }
    }
}
