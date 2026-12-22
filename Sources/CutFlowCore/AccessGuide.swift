import Foundation

/// The System Settings list that holds the grant CutFlow needs. It is the same grant and the same
/// `Privacy_Accessibility` link on every macOS; only the name and the way to add an app changed.
public enum AccessPane: Equatable {
    /// macOS 26 and earlier.
    case accessibility
    /// macOS 27.0 to 27.2.
    case deviceControl
    /// macOS 27.3 and later: asking shows no prompt, and access can be limited to chosen apps.
    case protectionOverride

    public init(version: OperatingSystemVersion) {
        switch (version.majorVersion, version.minorVersion) {
        case (28..., _), (27, 3...): self = .protectionOverride
        case (27, _): self = .deviceControl
        default: self = .accessibility
        }
    }

    public static var current: AccessPane { AccessPane(version: ProcessInfo.processInfo.operatingSystemVersion) }

    public var name: String {
        switch self {
        case .accessibility: return "辅助功能"
        case .deviceControl: return "设备控制和数据访问"
        case .protectionOverride: return "系统与 App 保护覆盖"
        }
    }

    /// CutFlow is only in Chinese, but the Mac it runs on may not be.
    public var englishName: String {
        switch self {
        case .accessibility: return "Accessibility"
        case .deviceControl: return "Device Control and Data Access"
        case .protectionOverride: return "System & App Protection Override"
        }
    }
}

/// How far the grant reaches. From macOS 27.3 the ordinary trust flag can be true when the user allowed
/// only some apps, and CutFlow may then receive no keys.
public enum AccessScope: Equatable {
    case none, chosenApps, allApps

    /// - Parameter trustedForAllApps: macOS 27.3's answer for every app; nil where macOS cannot be asked.
    public init(hasAccess: Bool, reportedTrust: Bool, trustedForAllApps: Bool?) {
        if trustedForAllApps == false {
            self = hasAccess || reportedTrust ? .chosenApps : .none
        } else {
            self = hasAccess ? .allApps : .none
        }
    }
}

/// What the settings window tells the user while the grant is missing or limited.
public struct AccessGuide: Equatable {
    public let title: String
    public let steps: [String]
    public let note: String

    public init(pane: AccessPane, scope: AccessScope) {
        let list = "“\(pane.name)”（\(pane.englishName)）"
        switch pane {
        case .accessibility, .deviceControl:
            title = "怎么授权"
            steps = [
                "点击“打开授权设置”，进入\(list)。",
                "打开 CutFlow 的开关。列表里没有时，点击 +，添加“定位当前应用”显示的这份应用。",
                "返回这里，点击“重新检测”。"
            ]
            note = "开关已开启却无效：选中列表里的旧 CutFlow，点击 − 移除，再点击 + 重新添加。更新后的临时签名或另一份同名应用可能与旧授权不匹配。"
        case .protectionOverride:
            title = scope == .chosenApps ? "怎么改成完整授权" : "怎么授权"
            steps = [
                "点击“打开授权设置”，进入\(list)。这一步系统不会弹窗。",
                // Each ad-hoc signed update leaves an entry that no longer matches.
                scope == .chosenApps ? "选中列表里的 CutFlow，点击 − 移除。" : "列表里已有 CutFlow 时，先选中它，点击 − 移除。",
                "点击列表下方的 +，在“最近请求”（Recently Requested）里选择 CutFlow。没有时，选择“定位当前应用”显示的这份应用。",
                "选择“覆盖系统保护”（Override System Protections），不要选择“选取 App”（Choose Apps）。",
                "看完并确认系统列出的每条警告，输入密码，再返回这里点击“重新检测”。"
            ]
            note = "这项权限能控制整台 Mac，系统的警告是真的，请先确认 CutFlow 的来源可信。CutFlow 用它接收 ⌘X 和 ⌘V、操作 Finder 菜单；不联网，也不记录输入内容。"
        }
    }
}
