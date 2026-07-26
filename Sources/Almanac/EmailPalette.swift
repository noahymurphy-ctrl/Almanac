/// Hex constants for the emailed brief only. The app's live UI moved to the
/// Carbide theme (Theme.swift); email stays ink-on-white since it has to
/// render identically and legibly in third-party mail clients (Gmail, Apple
/// Mail) that don't share the app's design system.
enum Mono {
    enum Hex {
        static let paper = "#FFFFFF", ink = "#111111", dim = "#6B6B6B"
        static let faint = "#A6A6A6", rule = "#E5E5E5", wash = "#F6F6F6"
    }
}
