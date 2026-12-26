import Foundation
import AudioToolbox
#if canImport(UIKit)
import UIKit
#endif

/// Central haptic and subtle sound manager respecting user preferences.
enum HapticsManager {
    static func tap(enabled: Bool, soundEnabled: Bool = false) {
        if enabled {
            #if canImport(UIKit)
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.prepare()
            generator.impactOccurred()
            #endif
        }
        if soundEnabled {
            AudioServicesPlaySystemSound(1104)
        }
    }

    static func milestone(enabled: Bool) {
        guard enabled else { return }
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
        #endif
    }

    static func success(enabled: Bool) {
        guard enabled else { return }
        #if canImport(UIKit)
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
        #endif
    }
}
