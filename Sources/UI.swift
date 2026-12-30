import SwiftUI

let titles = ["触控板", "Magic Mouse", "通用", "高级", "关于"]
let symbols = [
  "rectangle.bottomthird.inset.filled", "computermouse", "gearshape", "slider.horizontal.3",
  "info.circle",
]
struct Panel<Content: View>: View {
  @ViewBuilder var content: () -> Content
  var body: some View {
    VStack(spacing: 0, content: content).padding(.horizontal, 17).background(
      Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12)
    ).overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.19)))
  }
}
struct Settings: View {
  @ObservedObject var m: Model
  @State private var reset = false
  var i: Int { m.page }
  var connected: Bool { m.mask > 0 && (m.mask & (1 << i)) != 0 }
  func nav(_ k: Int) -> some View {
    Button {
      m.page = k
    } label: {
      HStack(spacing: 11) {
        Image(systemName: symbols[k]).frame(width: 21).foregroundStyle(i == k ? Color.white : .blue)
        Text(titles[k])
        Spacer()
      }.padding(.horizontal, 12).frame(height: 39).foregroundStyle(i == k ? Color.white : .primary)
        .background(i == k ? Color.blue : .clear, in: RoundedRectangle(cornerRadius: 9))
    }.buttonStyle(.plain)
  }
  func sub(_ text: String) -> some View {
    Text(text).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary).padding(
      .leading, 12
    ).padding(.top, 16)
  }
  var side: some View {
    VStack(alignment: .leading, spacing: 5) {
      HStack(spacing: 8) {
        Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 45, height: 45)
        Text("ultracapture").font(.system(size: 20, weight: .bold)).tracking(-0.7)
      }.padding(.top, 48).padding(.bottom, 18)
      nav(2)
      sub("设备")
      nav(0)
      nav(1)
      sub("其他")
      nav(3)
      nav(4)
      Spacer()
      Divider()
      HStack {
        Circle().fill(m.running ? Color.green : .orange).frame(width: 8, height: 8)
        Text(m.status)
        Spacer()
        Button {
          if !m.ready || !m.trusted { m.sheet = .welcome } else { m.prefs.paused.toggle() }
        } label: {
          Image(
            systemName: !m.trusted || !m.ready
              ? "lock.open" : m.prefs.paused ? "play.fill" : "pause.fill"
          ).padding(6)
        }
        .buttonStyle(.plain).foregroundStyle(.secondary).help("暂停、恢复或授权")
      }.padding(8)
    }.padding(14).frame(width: 222).background(.thinMaterial)
  }
  func row<V: View>(_ title: String, _ symbol: String = "", @ViewBuilder value: () -> V)
    -> some View
  {
    HStack(spacing: 10) {
      if !symbol.isEmpty { Image(systemName: symbol).frame(width: 18).foregroundStyle(.secondary) }
      Text(title)
      Spacer()
      value()
    }.frame(minHeight: 52)
  }
  func toggle(_ b: Binding<Bool>, _ name: String) -> some View {
    Toggle(name, isOn: b).labelsHidden().toggleStyle(.switch).controlSize(.small)
  }
  var gesture: some View {
    let k = i
    let d = m.prefs.devices[k]
    let device = $m.prefs.devices[k]
    return VStack(alignment: .leading, spacing: 0) {
      DeviceArt(mouse: k == 1, auto: m.prefs.motion).id(k)
      HStack {
        VStack(alignment: .leading, spacing: 5) {
          Text(k == 0 ? "五指捏合" : "三指下滑").font(.system(size: 17, weight: .semibold))
          Text(k == 0 ? "在触控板上用五根手指向中心捏合" : "在 Magic Mouse 表面用三根手指同时向下滑动").font(.system(size: 13))
            .foregroundStyle(.secondary)
        }
        Spacer()
        toggle(device.on, "启用手势")
      }.padding(.vertical, 20)
      Panel {
        row("执行动作", "bolt") {
          Menu {
            ForEach(actions.indices, id: \.self) { n in
              Button(actions[n]) {
                if n == 3 { m.sheet = .record } else { m.prefs.devices[k].action = n }
              }
            }
          } label: {
            HStack {
              if d.action == 0,
                let url = NSWorkspace.shared.urlForApplication(
                  withBundleIdentifier: "com.depthpicture.PixPin")
              {
                Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().frame(
                  width: 21, height: 21)
              }
              Text(actions[d.action])
              Image(systemName: "chevron.up.chevron.down").font(.caption)
            }
          }.menuStyle(.borderlessButton).fixedSize().menuIndicator(.hidden)
        }
        Divider()
        row("快捷键", "keyboard") {
          ForEach(d.shortcut.labels, id: \.self) { label in
            Text(label).frame(minWidth: 18).padding(5).background(
              .quaternary, in: RoundedRectangle(cornerRadius: 5))
          }
          Button {
            m.sheet = .record
          } label: {
            Image(systemName: "pencil").padding(5)
          }.buttonStyle(.plain).help("录制快捷键")
        }
        Divider()
        row("灵敏度", "gauge.with.dots.needle.50percent") {
          Text("低").foregroundStyle(.secondary)
          // Keep whole-number sensitivity without drawing 101 macOS tick marks.
          Slider(value: Binding(
            get: { device.sensitivity.wrappedValue },
            set: { value in
              let level = value.rounded()
              if level != device.sensitivity.wrappedValue { device.sensitivity.wrappedValue = level }
            }
          ), in: 0...100).frame(width: 165)
            .accessibilityLabel("灵敏度")
          Text("高").foregroundStyle(.secondary)
        }
      }
      Spacer(minLength: 8)
      if m.ready && !m.trusted {
        HStack {
          Text("仅可测试手势，尚不能发送快捷键").foregroundStyle(.secondary)
          Spacer()
          Button("检查权限") { m.verifyPermission(); if !m.trusted { m.sheet = .welcome } }
        }.padding(.bottom, 6)
      }
      HStack {
        Button("恢复默认设置") { reset = true }
        Spacer()
        Button {
          m.sheet = .test
        } label: {
          Label("测试手势", systemImage: "play")
        }.buttonStyle(.borderedProminent)
      }.controlSize(.large)
    }
  }
  @ViewBuilder var other: some View {
    if i == 2 {
      Panel {
        row("登录时自动启动") { toggle(Binding(get: { m.login }, set: m.setLogin), "登录时自动启动") }
        Divider()
        row("外观") {
          Picker("", selection: $m.prefs.theme) {
            Text("跟随系统").tag(0)
            Text("浅色").tag(1)
            Text("深色").tag(2)
          }.frame(width: 145)
        }
        Divider()
        row("自动演示手势") { toggle($m.prefs.motion, "自动演示手势") }
      }
      Panel {
        row("发送快捷键") {
          Text(m.trusted ? "已授权" : "未授权").foregroundStyle(.secondary)
          Button("管理权限") { m.sheet = .welcome }
        }
        Divider()
        row("首次使用") { Button("查看引导") { m.sheet = .welcome } }
      }
    } else if i == 3 {
      Panel {
        row("防止重复触发") { toggle($m.prefs.guardLift, "松手后才能再次触发") }
        Divider()
        row("冷却时间") {
          Picker("", selection: $m.prefs.delay) {
            ForEach([0.4, 0.8, 1, 2], id: \.self) { v in Text("\(Int(v*1000)) 毫秒").tag(v) }
          }.frame(width: 145)
        }
        Divider()
        row("设备监听") { Button("重新连接") { m.connect() } }
      }
      Text("开启防重复后，每次手势都需要完全松手。冷却时间按设备分别计算。").foregroundStyle(.secondary)
      Button("重置所有手势和外观设置…") { reset = true }
    } else {
      VStack(spacing: 12) {
        Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 104, height: 104)
        Text("ultracapture").font(.largeTitle.bold())
        Text((Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "开发版") + " · 本地版").foregroundStyle(.secondary)
        Text("触控板五指捏合 · Magic Mouse 三指下滑").padding()
        Text("触点仅在本机内存中处理。使用非公开系统接口，系统更新可能影响兼容性。").foregroundStyle(.secondary)
        Button("首次使用引导") { m.sheet = .welcome }
      }.frame(maxWidth: .infinity).padding(.top, 65)
    }
    Spacer()
  }
  var body: some View {
    HStack(spacing: 0) {
      side
      Divider()
      VStack(alignment: .leading, spacing: 18) {
        HStack {
          Text(titles[i]).font(.system(size: 22, weight: .bold))
          Spacer()
          if i < 2 {
            Circle().fill(connected ? Color.green : .orange).frame(width: 8, height: 8)
            Text(connected ? "已连接" : m.mask < 0 ? "接口不可用" : "未连接").foregroundStyle(.secondary)
            if !connected { Button("重试") { m.connect() } }
          }
        }
        if i < 2 { gesture } else { other }
      }.padding(.horizontal, 32).padding(.vertical, 26).frame(
        maxWidth: .infinity, maxHeight: .infinity
      ).background(Color(nsColor: .windowBackgroundColor))
    }.font(.system(size: 14)).frame(width: 918, height: 642).ignoresSafeArea()
      .sheet(item: $m.sheet) { s in Dialog(m: m, kind: s) }
      .alert("恢复默认设置？", isPresented: $reset) {
        Button("取消", role: .cancel) {}
        Button("恢复", role: .destructive) {
          if i < 2 {
            m.prefs.devices[i] = Preferences().devices[i]
          } else {
            m.prefs = Preferences()
          }
        }
      }
      .alert(
        m.message,
        isPresented: Binding(get: { !m.message.isEmpty }, set: { if !$0 { m.message = "" } })
      ) { Button("知道了") { m.message = "" } }
      .preferredColorScheme(m.prefs.theme == 0 ? nil : m.prefs.theme == 1 ? .light : .dark)
  }
}
struct Dialog: View {
  @ObservedObject var m: Model
  let kind: Sheet
  @State private var key: Shortcut?
  @State private var monitor: Any?
  var body: some View {
    VStack(spacing: 18) {
      switch kind {
      case .welcome:
        Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 80, height: 80)
        Text("欢迎使用 ultracapture").font(.title.bold())
        Text("五指捏合调用 PixPin（⌃ 1），鼠标三指下滑发送 ⌘ Q，退出前台应用。请先核对 PixPin 快捷键，并停用其他工具中的相同手势。")
        VStack(alignment: .leading, spacing: 10) {
          HStack {
            Label(m.trusted ? "可发送快捷键" : "尚未获得发送快捷键的权限",
                  systemImage: m.trusted ? "checkmark.circle.fill" : "lock")
            Spacer()
            if !m.trusted { Button("请求权限") { m.authorize() } }
          }
          if !m.trusted {
            Text("先点「请求权限」。若系统没有列出 ultracapture，请点设置页左下角的 ＋，按 ⇧⌘G，粘贴下方路径并确认。")
              .fixedSize(horizontal: false, vertical: true)
            Text(Bundle.main.bundleURL.path).font(.system(size: 12, design: .monospaced))
              .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
            HStack {
              Button("复制路径") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(Bundle.main.bundleURL.path, forType: .string)
              }
              Button("在访达中显示") { m.revealApp() }
              Button("重新检查") { m.verifyPermission() }
            }
            Text(m.checkedPermission
              ? "正在自动检查权限。授权生效后会自动刷新，必要时应用会自动重开一次。"
              : "授权后会自动刷新。可先进入设置和测试手势。")
              .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
          }
          Button("打开系统设置") { m.openPrivacySettings() }
        }.padding(14).background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
        HStack {
          Button("稍后设置") { m.sheet = nil }
          Spacer()
          Button("开始使用") { m.finishWelcome() }.buttonStyle(.borderedProminent)
        }
      case .test:
        Text(m.page == 0 ? "测试五指捏合" : "测试三指下滑").font(.title2.bold())
        DeviceArt(mouse: m.page == 1, live: true, fingers: m.dots)
        ProgressView(value: m.progress)
        HStack {
          Text(
            m.success
              ? "识别成功"
              : m.mask <= 0 || m.mask & (1 << m.page) == 0 ? "未连接，请检查设备" : "检测到 \(m.dots.count) 根手指"
          )
          Spacer()
          Text("\(Int(m.progress*100))%")
        }
        Text("请在真实设备上操作。测试期间不会发送任何快捷键。").foregroundStyle(.secondary)
        HStack {
          Button("重新测试") {
            m.success = false
            m.progress = 0
            m.detectors = [Detector(), Detector()]
          }
          Spacer()
          Button("完成") { m.sheet = nil }.buttonStyle(.borderedProminent)
        }
      case .record:
        Text("录制快捷键").font(.title2.bold())
        Text("按住 ⌘、⌥、⌃ 或 ⇧ 并按下字母、数字或方向键。")
        Text(key?.labels.joined(separator: "  ") ?? "等待按键…").font(.title).frame(height: 60)
        Text("保存为自定义快捷键后，请确保目标应用的快捷键一致。").foregroundStyle(.secondary)
        HStack {
          Button("取消") { m.sheet = nil }
          Spacer()
          Button("保存") {
            if let key {
              var d = m.prefs.devices[m.page]
              d.custom = key
              d.action = 3
              m.prefs.devices[m.page] = d
              m.sheet = nil
            }
          }.disabled(key == nil).buttonStyle(.borderedProminent)
        }
      }
    }.padding(26).frame(width: 465).onAppear {
      if kind == .record {
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
          if e.keyCode == 53 {
            m.sheet = nil
            return nil
          }
          let mods = e.modifierFlags.intersection([.command, .control, .option, .shift])
          let label =
            [123: "←", 124: "→", 125: "↓", 126: "↑", 49: "空格"][Int(e.keyCode)] ?? e.characters(
              byApplyingModifiers: [])?.uppercased() ?? ""
          if !mods.isEmpty, !label.isEmpty,
            label.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) })
          {
            key = Shortcut(e.keyCode, mods, label)
          }
          return nil
        }
      }
    }.onDisappear { if let monitor { NSEvent.removeMonitor(monitor) } }
  }
}
