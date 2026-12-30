import ApplicationServices
import ServiceManagement
import SwiftUI

struct Shortcut: Codable, Equatable {
  let code: UInt16, flags: UInt, name: String
  init(_ key: UInt16, _ modifiers: NSEvent.ModifierFlags, _ label: String) {
    code = key
    flags = modifiers.rawValue
    name = label
  }
  static let presets = [
    Shortcut(18, .control, "1"), Shortcut(12, .command, "Q"),
    Shortcut(21, [.command, .shift], "4"),
  ]
  var labels: [String] {
    let m = NSEvent.ModifierFlags(rawValue: flags)
    return [
      m.contains(.control) ? "⌃" : "", m.contains(.option) ? "⌥" : "",
      m.contains(.shift) ? "⇧" : "", m.contains(.command) ? "⌘" : "", name,
    ].filter { !$0.isEmpty }
  }
  func send() {
    guard let src = CGEventSource(stateID: .hidSystemState),
      let down = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: true),
      let up = CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: false)
    else { return }
    down.flags = CGEventFlags(rawValue: UInt64(flags))
    up.flags = down.flags
    down.post(tap: .cghidEventTap)
    up.post(tap: .cghidEventTap)
  }
}
let actions = ["PixPin 截图", "退出当前应用", "系统区域截图", "自定义快捷键"]
struct Config: Codable {
  var on = true
  var action: Int
  var sensitivity: Double
  var custom: Shortcut?
  var shortcut: Shortcut {
    action == 3 ? (custom ?? Shortcut.presets[0]) : Shortcut.presets[action]
  }
}
struct Preferences: Codable {
  var devices = [Config(action: 0, sensitivity: 50), Config(action: 1, sensitivity: 60)]
  var theme = 0, motion = true, guardLift = true, delay = 0.8, paused = false
}
enum Sheet: String, Identifiable {
  case welcome, test, record
  var id: String { rawValue }
}
let model = Model()
class Model: ObservableObject {
  @Published var prefs =
    (UserDefaults.standard.data(forKey: "config").flatMap {
      try? JSONDecoder().decode(Preferences.self, from: $0)
    }) ?? Preferences()
  {
    didSet {
      detectors = [Detector(), Detector()]
      UserDefaults.standard.set(try? JSONEncoder().encode(prefs), forKey: "config")
      refreshMenu?()
    }
  }
  @Published var page = 0
  @Published var mask = 0
  @Published var trusted = CGPreflightPostEventAccess()
  @Published var checkedPermission = false
  @Published var ready = UserDefaults.standard.bool(forKey: "ready")
  @Published var sheet: Sheet? {
    didSet {
      detectors = [Detector(), Detector()]
      dots = []
      progress = 0
      success = false
    }
  }
  @Published var dots = [Finger]()
  @Published var progress = 0.0
  @Published var success = false
  @Published var message = ""
  @Published var login = SMAppService.mainApp.status == .enabled
  var detectors = [Detector(), Detector()]
  var refreshPermission: (() -> Void)?
  var refreshMenu: (() -> Void)?
  var restart: DispatchWorkItem?
  var running: Bool { ready && trusted && !prefs.paused && mask > 0 }
  var status: String {
    !ready ? "待设置" : !trusted ? "等待授权" : prefs.paused ? "已暂停" : mask <= 0 ? "等待设备" : "运行中"
  }
  func checkAccess() {
    updateAccess(CGPreflightPostEventAccess())
  }
  func updateAccess(_ ok: Bool) {
    if ok != trusted {
      trusted = ok
      if ok {
        checkedPermission = false
        if ready && sheet == .welcome { sheet = nil }
      }
      detectors = [Detector(), Detector()]
      refreshMenu?()
    }
  }
  func check() {
    if let refreshPermission { refreshPermission() } else { checkAccess() }
    login = SMAppService.mainApp.status == .enabled
  }
  func verifyPermission() {
    check()
    checkedPermission = true
  }
  func finishWelcome() {
    check()
    ready = true
    UserDefaults.standard.set(true, forKey: "ready")
    sheet = nil
    refreshMenu?()
  }
  func authorize() {
    if !CGPreflightPostEventAccess() {
      _ = CGRequestPostEventAccess()
    }
    verifyPermission()
  }
  func openPrivacySettings() {
    check()
    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
      NSWorkspace.shared.open(url)
    }
  }
  func revealApp() {
    NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
  }
  func setLogin(_ value: Bool) {
    do {
      if value {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
      if SMAppService.mainApp.status == .requiresApproval {
        SMAppService.openSystemSettingsLoginItems()
      }
    } catch { message = "登录项设置失败，请将应用移到「应用程序」后重试。\n" + error.localizedDescription }
    check()
  }
  func schedule() {
    restart?.cancel()
    let task = DispatchWorkItem { model.connect() }
    restart = task
    DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: task)
  }
  func connect() {
    detectors = [Detector(), Detector()]
    mask = Int(
      touchStart { kind, ptr, count, _ in
        let points = convert(ptr, count)
        let now = ProcessInfo.processInfo.systemUptime
        DispatchQueue.main.async {
          if ProcessInfo.processInfo.systemUptime - now < 0.25 {
            model.receive(Int(kind), points, now)
          }
        }
      })
    refreshMenu?()
  }
  func receive(_ i: Int, _ points: [Finger], _ time: Double) {
    let d = prefs.devices[i]
    let testing = sheet == .test && page == i
    guard testing || (sheet == nil && running && d.on) else { return }
    let hit = detectors[i].feed(
      points, mouse: i == 1, time: time, sensitivity: d.sensitivity, cooldown: prefs.delay,
      guardLift: prefs.guardLift)
    if testing {
      dots = points
      if hit { success = true }
      if !success { progress = min(0.99, detectors[i].progress) } else { progress = 1 }
      return
    }
    guard hit, !NSApp.isActive else { return }
    guard CGPreflightPostEventAccess() else {
      check()
      return
    }
    if d.action == 0
      && NSRunningApplication.runningApplications(withBundleIdentifier: "com.depthpicture.PixPin")
        .isEmpty
    {
      message = "请先启动 PixPin，并确认截图快捷键为 ⌃ 1。"
      NSApp.activate(ignoringOtherApps: true)
      NSApp.windows.first(where: { $0.title == "ultracapture" })?.makeKeyAndOrderFront(nil)
      return
    }
    d.shortcut.send()
  }
}
