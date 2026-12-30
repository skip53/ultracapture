import Foundation

@main enum Replay {
  static func main() {
    for mouse in [false, true] {
      let points = (0..<(mouse ? 3 : 5)).map { i in
        Finger(i, 0.5 + cos(Double(i) * 1.25) * 0.28, 0.6 + sin(Double(i) * 1.25) * 0.29)
      }
      let end = points.map {
        Finger(
          $0.id, mouse ? $0.x : 0.5 + ($0.x - 0.5) * 0.5,
          mouse ? $0.y - 0.32 : 0.6 + ($0.y - 0.6) * 0.5)
      }
      var d = Detector()
      func frame(_ p: [Finger], _ t: Double) -> Bool { d.feed(p, mouse: mouse, time: t) }
      precondition(!frame(points, 0))
      precondition(!frame(points.map { Finger($0.id, $0.x + 0.1, $0.y + 0.1) }, 0.1))
      precondition(frame(end.reversed(), 0.25))
      precondition(!frame(points, 1.3) && !frame(end, 1.6))
      precondition(!frame([], 1.7) && !frame(points, 1.8))
      precondition(!frame(Array(end.dropLast()), 2))
      precondition(!frame(points, 2.1) && frame(end, 2.4))
      precondition(!frame([], 2.5) && !frame(points, 2.6) && !frame(end, 2.8))
      precondition(!frame(points, 4))
      var changed = end
      changed[0] = Finger(9, 0.5, 0.5)
      precondition(!frame(changed, 4.2))
      if mouse {
        precondition(!frame(points, 5))
        changed = end
        changed[0] = points[0]
        precondition(!frame(changed, 5.2))
      }
      print(mouse ? "Mouse" : "Trackpad", "replay passed")
    }
  }
}
