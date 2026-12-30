import SwiftUI

if CommandLine.arguments.dropFirst().first == PermissionRefresh.probeArgument {
  exit(CGPreflightPostEventAccess() ? 0 : 1)
}

final class Delegate: NSObject, NSApplicationDelegate {
  private let resumed = CommandLine.arguments.dropFirst().first == "--resume-permission"
  private lazy var permission = PermissionRefresh(
    resumed: resumed,
    check: { model.checkAccess(); return model.trusted },
    canRecover: { model.sheet != .record && model.sheet != .test },
    recover: { [weak self] in self?.restorePermission() ?? false }
  )

  private func restorePermission() -> Bool {
    let config = NSWorkspace.OpenConfiguration()
    config.createsNewApplicationInstance = true
    config.allowsRunningApplicationSubstitution = false
    config.activates = NSApp.isActive
    config.addsToRecentItems = false
    config.arguments = ["--resume-permission", String(model.page),
                        window.isVisible ? "visible" : "hidden",
                        model.sheet == .welcome ? "welcome" : "settings",
                        String(Int(window.frame.origin.x)), String(Int(window.frame.origin.y))]
    NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: config) {
      [weak self] launched, error in
      DispatchQueue.main.async {
        guard let self else { return }
        if let launched, launched.processIdentifier != getpid(), !launched.isTerminated {
          self.finishHandoff()
        } else {
          self.permission.recoveryFailed()
          model.message = error?.localizedDescription ?? "自动刷新失败，请再次检查权限。"
        }
      }
    }
    return true
  }

  // An attached SwiftUI sheet can defer NSApplication.terminate indefinitely.
  // This agent has no documents. Stop listening before leaving the old process.
  private func finishHandoff() {
    permission.stop()
    touchStop()
    NSStatusBar.system.removeStatusItem(item)
    window.orderOut(nil)
    exit(EXIT_SUCCESS)
  }

  var item: NSStatusItem!
  var window: NSWindow!
  func applicationDidFinishLaunching(_ note: Notification) {
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let image = NSImage(size: NSSize(width: 20, height: 20), flipped: false) { _ in
      // Scale only the glyph to 16 pt, keeping the original status item hit area.
      NSGraphicsContext.saveGraphicsState()
      defer { NSGraphicsContext.restoreGraphicsState() }
      let glyph = NSAffineTransform()
      glyph.translateX(by: 2, yBy: 2)
      glyph.scale(by: 0.8)
      glyph.concat()
      NSColor.black.setStroke()
      for r in [8.0, 4.0] {
        let p = NSBezierPath()
        p.lineWidth = 1.9
        p.lineCapStyle = .round
        p.move(to: NSPoint(x: 10 - r, y: 17))
        p.line(to: NSPoint(x: 10 - r, y: 10))
        p.appendArc(withCenter: NSPoint(x: 10, y: 10), radius: r, startAngle: 180, endAngle: 360)
        p.line(to: NSPoint(x: 10 + r, y: 17))
        p.stroke()
      }
      return true
    }
    image.isTemplate = true
    item.button?.image = image
    item.button?.toolTip = "ultracapture"
    window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 918, height: 642),
      styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView], backing: .buffered,
      defer: false)
    window.title = "ultracapture"
    window.titleVisibility = .hidden
    window.titlebarAppearsTransparent = true
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: Settings(m: model))
    window.center()
    model.refreshMenu = { self.menu() }
    model.refreshPermission = { [weak self] in self?.permission.refresh() }
    permission.refresh()
    watchDevices { model.schedule() }
    model.connect()
    NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
    ) { _ in model.schedule(); model.check() }
    NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
    ) { [weak self] note in
      let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
      if app?.bundleIdentifier == "com.apple.systempreferences" { self?.permission.refresh() }
    }
    if resumed {
      let args = CommandLine.arguments
      if args.count == 7, let page = Int(args[2]), titles.indices.contains(page) {
        model.page = page
        if let x = Double(args[5]), let y = Double(args[6]) {
          window.setFrameOrigin(NSPoint(x: x, y: y))
        }
        if args[3] == "visible" {
          if NSApp.isActive { window.makeKeyAndOrderFront(nil) } else { window.orderFront(nil) }
        }
        if args[4] == "welcome" && !model.ready {
          DispatchQueue.main.async { model.sheet = .welcome }
        }
        return
      }
    }
    if NSAppleEventManager.shared().currentAppleEvent?.paramDescriptor(forKeyword: keyAEPropData)?
      .enumCodeValue != keyAELaunchedAsLogInItem || !model.ready
    {
      openSettings()
    }
    if !model.ready { DispatchQueue.main.async { model.sheet = .welcome } }
  }
  func applicationDidBecomeActive(_ notification: Notification) { model.check() }
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    openSettings()
    return true
  }
  func applicationWillTerminate(_ notification: Notification) { permission.stop(); touchStop() }
  @objc func openSettings() {
    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps: true)
    model.check()
  }
  @objc func device(_ sender: NSMenuItem) {
    if model.sheet == nil { model.page = sender.tag }
    openSettings()
  }
  @objc func pause() {
    if !model.trusted || !model.ready {
      openSettings()
      model.sheet = .welcome
    } else {
      model.prefs.paused.toggle()
    }
  }
  @objc func quit() { NSApp.terminate(nil) }
  func menu() {
    let menu = NSMenu()
    func add(_ title: String, _ sel: Selector?, _ key: String = "") -> NSMenuItem {
      let entry = NSMenuItem(title: title, action: sel, keyEquivalent: key)
      entry.target = self
      menu.addItem(entry)
      return entry
    }
    _ = add("ultracapture · " + model.status, nil)
    menu.addItem(.separator())
    for i in 0...1 {
      let d = model.prefs.devices[i]
      let label =
        model.mask <= 0 || model.mask & (1 << i) == 0
        ? "未连接" : d.on ? d.shortcut.labels.joined() : "已关闭"
      add(titles[i] + "     " + label, #selector(device(_:))).tag = i
    }
    menu.addItem(.separator())
    _ = add(
      !model.ready || !model.trusted ? "完成授权设置…" : model.prefs.paused ? "恢复手势" : "暂停手势",
      #selector(pause))
    _ = add("设置…", #selector(openSettings), ",")
    _ = add("退出 ultracapture", #selector(quit), "q")
    item.menu = menu
  }
}
let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
