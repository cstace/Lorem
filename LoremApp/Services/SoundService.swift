import AppKit

/// Plays the short sound that confirms a copy.
///
/// A protocol so tests can observe the call without making a noise, matching
/// how the clipboard is handled.
@MainActor
protocol SoundPlaying {
    func playCopyConfirmation()
}

/// Plays one of the sounds macOS already ships, looked up by name.
///
/// Nothing is bundled: `NSSound(named:)` finds the system sounds in
/// `/System/Library/Sounds`, so Lorem adds no audio resources of its own and
/// the sound matches the ones the rest of the system uses.
@MainActor
struct SystemSoundService: SoundPlaying {
    /// Short and unobtrusive. Changing this changes the confirmation sound.
    static let soundName = "Tink"

    func playCopyConfirmation() {
        // Not an error condition: a missing system sound means no confirmation,
        // which is the same outcome as the preference being switched off.
        NSSound(named: Self.soundName)?.play()
    }
}
