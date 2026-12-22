import AppKit
import ApplicationServices
import CutFlowCore

struct AccessibilityCheck {
    let reportedTrust: Bool
    let probe: AccessEvidence.Probe
    let detail: String

    /// Whether macOS lets CutFlow control every app. Nil before macOS 27.3, where the question doesn't exist:
    /// older systems ignore the option and answer yes, so the constants are looked up instead of written out.
    static func trustedForAllApps() -> Bool? {
        guard let key = constant("kAXTrustedCheckOptionTargetBundleIdentifier"),
              let everyApp = constant("kAXTrustedCheckTargetAllApplications") else { return nil }
        return AXIsProcessTrustedWithOptions([key: everyApp] as CFDictionary)
    }

    private static func constant(_ name: String) -> String? {
        let everyLoadedLibrary = UnsafeMutableRawPointer(bitPattern: -2) // RTLD_DEFAULT
        guard let address = dlsym(everyLoadedLibrary, name) else { return nil }
        return address.assumingMemoryBound(to: CFString.self).pointee as String
    }

    static func read() -> AccessibilityCheck {
        let reported = AXIsProcessTrustedWithOptions(nil)
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            return .init(reportedTrust: reported, probe: .unavailable, detail: "Finder 未运行")
        }
        let element = AXUIElementCreateApplication(finder.processIdentifier)
        AXUIElementSetMessagingTimeout(element, 0.15)
        var role: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        if result == .success, role as? String == kAXApplicationRole {
            return .init(reportedTrust: reported, probe: .allowed, detail: "实际调用成功")
        }
        if result == .apiDisabled {
            return .init(reportedTrust: reported, probe: .denied, detail: "系统拒绝当前进程（\(result.rawValue)）")
        }
        return .init(reportedTrust: reported, probe: .unavailable, detail: "暂时无法验证（\(result.rawValue)）")
    }
}
