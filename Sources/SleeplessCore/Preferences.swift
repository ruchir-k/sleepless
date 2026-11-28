import Foundation

public final class Preferences {
    public enum Key {
        public static let preventIdleSleep = "preventIdleSleep"
        public static let preventSystemSleep = "preventSystemSleep"
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.preventIdleSleep: true,
            Key.preventSystemSleep: true
        ])
    }

    public var options: CaffeinateOptions {
        get {
            CaffeinateOptions(
                preventIdleSleep: defaults.bool(forKey: Key.preventIdleSleep),
                preventSystemSleep: defaults.bool(forKey: Key.preventSystemSleep)
            )
        }
        set {
            defaults.set(newValue.preventIdleSleep, forKey: Key.preventIdleSleep)
            defaults.set(newValue.preventSystemSleep, forKey: Key.preventSystemSleep)
        }
    }
}
