import ApplicationServices

/// Ported from ~/Developer/ScrollClick — global scroll monitoring requires Accessibility trust.
protocol AccessibilityChecking {
    func isTrusted() -> Bool
}

struct AccessibilityChecker: AccessibilityChecking {
    func isTrusted() -> Bool {
        AXIsProcessTrusted()
    }
}

enum PermissionState: Equatable {
    case granted
    case needsPermission
}

enum PermissionEvaluator {
    static func evaluate(using checker: AccessibilityChecking) -> PermissionState {
        checker.isTrusted() ? .granted : .needsPermission
    }
}
