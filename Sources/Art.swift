import SwiftUI

struct DeviceArt: View {
  let mouse: Bool
  var live = false
  var fingers = [Finger]()
  var auto = true
  @State private var phase = 0.0
  @State private var playing = false
  @Environment(\.accessibilityReduceMotion) var reduce
  var w: CGFloat { mouse ? 109 : 302 }
  var h: CGFloat { mouse ? 188 : 182 }
  var demo: [CGPoint] {
    mouse
      ? [CGPoint(x: 26, y: 66), CGPoint(x: 54, y: 54), CGPoint(x: 83, y: 66)]
      : [
        CGPoint(x: 40, y: 61), CGPoint(x: 105, y: 31), CGPoint(x: 179, y: 23),
        CGPoint(x: 247, y: 55), CGPoint(x: 219, y: 145),
      ]
  }
  func play() {
    guard !playing else { return }
    playing = true
    withAnimation(.easeInOut(duration: 0.75).repeatCount(2, autoreverses: true)) { phase = 1 }
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.51) {
      phase = 0
      playing = false
    }
  }
  var body: some View {
    ZStack {
      RoundedRectangle(cornerRadius: 15).fill(Color.blue.opacity(0.065))
      ZStack {
        RoundedRectangle(cornerRadius: mouse ? 54 : 16)
          .fill(
            LinearGradient(
              colors: [.white, Color(white: 0.88)], startPoint: .top, endPoint: .bottom)
          )
          .overlay(RoundedRectangle(cornerRadius: mouse ? 54 : 16).stroke(.gray.opacity(0.55)))
          .shadow(color: .black.opacity(0.18), radius: 5, y: 5)
        if live {
          ForEach(fingers, id: \.id) { p in dot.position(x: p.x * w, y: (1 - p.y) * h) }
        } else {
          if !mouse {
            Circle().stroke(.blue.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
              .frame(width: 35, height: 35)
            Circle().fill(.blue).frame(width: 6, height: 6)
          }
          ForEach(demo.indices, id: \.self) { i in
            let p = demo[i]
            let a = mouse ? Double.pi / 2 : atan2(h / 2 - p.y, w / 2 - p.x)
            let len = mouse ? 62.0 : hypot(h / 2 - p.y, w / 2 - p.x) - 29
            Path { path in
              path.move(to: CGPoint(x: 18, y: 7))
              path.addLine(to: CGPoint(x: len, y: 7))
              path.addLine(to: CGPoint(x: len - 6, y: 2))
              path.move(to: CGPoint(x: len, y: 7))
              path.addLine(to: CGPoint(x: len - 6, y: 12))
            }.stroke(.blue, style: StrokeStyle(lineWidth: 2, lineCap: .round))
              .frame(width: len, height: 14).rotationEffect(.radians(a), anchor: .leading).position(
                x: p.x + len / 2, y: p.y
              ).opacity(1 - phase)
            dot.position(x: p.x + cos(a) * len * phase, y: p.y + sin(a) * len * phase)
          }
        }
      }.frame(width: w, height: h)
    }.frame(height: 223).overlay(alignment: .bottomTrailing) {
      if !live {
        Button(action: play) {
          Image(systemName: "arrow.counterclockwise").padding(8).background(
            .regularMaterial, in: Circle())
        }.buttonStyle(.plain).padding(12).help("重播手势")
      }
    }.onAppear { if auto && !live && !reduce { play() } }
  }
  var dot: some View {
    Circle().fill(.blue).frame(width: 23, height: 23).overlay(Circle().stroke(.white, lineWidth: 2))
      .padding(5).background(.blue.opacity(0.15), in: Circle())
  }
}
