import AppKit
import PomodoroCore

/// Plays the selected completion chime using the built-in macOS system sounds.
enum SoundPlayer {
    private static var activeSound: NSSound?

    static func play(_ sound: PomodoroSound) {
        activeSound?.stop()
        guard let name = sound.systemSoundName else {
            activeSound = nil
            return
        }

        let loaded = NSSound(named: NSSound.Name(name))
            ?? NSSound(contentsOf: URL(fileURLWithPath: "/System/Library/Sounds/\(name).aiff"), byReference: true)
        activeSound = loaded
        loaded?.play()
    }
}
