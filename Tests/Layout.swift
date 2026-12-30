import SwiftUI

@main enum LayoutTest {
  @MainActor static func main() throws {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    app.applicationIconImage = NSImage(contentsOfFile: "Icon.icns")
    let w = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 918, height: 642), styleMask: [.borderless],
      backing: .buffered, defer: false)
    let m = model
    m.ready = false
    m.connect()
    print("Device mask", m.mask)
    defer { touchStop() }
    app.activate(ignoringOtherApps: true)
    for page in 0...4 {
      m.page = page
      let v = NSHostingView(rootView: Settings(m: m))
      w.contentView = v
      w.makeKeyAndOrderFront(nil)
      RunLoop.main.run(until: Date().addingTimeInterval(1.7))
      v.layoutSubtreeIfNeeded()
      print(page, v.fittingSize)
      guard let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) else { fatalError() }
      v.cacheDisplay(in: v.bounds, to: rep)
      try rep.representation(using: .png, properties: [:])!.write(
        to: URL(fileURLWithPath: "build/page\(page).png"))
    }
  }
}
