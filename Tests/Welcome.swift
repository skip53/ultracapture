import SwiftUI

@main enum WelcomeTest {
  @MainActor static func main() {
    _ = NSApplication.shared
    let m = Model()
    let defaults = UserDefaults.standard
    precondition(Bundle.main.bundleIdentifier != "local.ultracapture.mac")
    let saved = defaults.object(forKey: "ready")
    defer { defaults.set(saved, forKey: "ready") }
    m.ready = false
    m.sheet = .welcome
    m.finishWelcome()
    precondition(m.ready && m.sheet == nil && Model().ready)
    m.mask = 1
    m.trusted = false
    m.sheet = .welcome
    m.updateAccess(true)
    precondition(m.sheet == nil && m.running)
    m.updateAccess(false)
    precondition(!m.running && m.status == "等待授权")
    m.ready = false
    m.sheet = .welcome
    m.updateAccess(true)
    precondition(m.sheet == .welcome && !m.running)
    m.ready = true
    m.sheet = nil
    m.checkedPermission = true
    for authorized in [false, true] {
      m.trusted = authorized
      precondition(m.running == authorized)
      precondition(m.status == (authorized ? "运行中" : "等待授权"))
      let view = NSHostingView(rootView: Dialog(m: m, kind: .welcome))
      let size = view.fittingSize
      print("Welcome", authorized, size)
      precondition(size.width <= 465 && size.height < 642)
    }
  }
}
