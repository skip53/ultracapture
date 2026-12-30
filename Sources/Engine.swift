import Foundation

struct Finger {
  let id: Int
  let x, y: Double
  init(_ id: Int, _ x: Double, _ y: Double) {
    self.id = id
    self.x = x
    self.y = y
  }
}
struct Detector {
  var origin = [Finger]()
  var began = 0.0, last = -Double.infinity
  var locked = false
  var progress = 0.0
  mutating func feed(
    _ points: [Finger], mouse: Bool, time: Double, sensitivity: Double = 50, cooldown: Double = 0.8,
    guardLift: Bool = true
  ) -> Bool {
    progress = 0
    if points.isEmpty {
      locked = false
      origin = []
      return false
    }
    guard !locked, time - last >= cooldown else { return false }
    let n = mouse ? 3 : 5
    if points.count > n { locked = true }
    guard points.count == n else {
      origin = []
      return false
    }
    let p = points.sorted { $0.id < $1.id }
    guard Set(p.map(\.id)).count == n else { return false }
    if origin.map(\.id) != p.map(\.id) {
      origin = p
      began = time
      return false
    }
    if time - began > 0.85 {
      origin = p
      began = time
      return false
    }
    if mouse {
      let dy = zip(origin, p).map { $0.y - $1.y }
      let threshold = 0.29 - sensitivity * 0.0018
      guard zip(origin, p).allSatisfy({ abs($0.x - $1.x) < 0.135 }) else { return false }
      progress = min(1, max(0, (dy.min() ?? 0) / threshold))
    } else {
      func radii(_ a: [Finger]) -> [Double] {
        let x = a.map(\.x).reduce(0, +) / 5
        let y = a.map(\.y).reduce(0, +) / 5
        return a.map { hypot(($0.x - x) * 1.6, $0.y - y) }
      }
      let before = radii(origin)
      let after = radii(p)
      let span = before.reduce(0, +)
      guard span > 0.62, zip(before, after).filter({ $0 > $1 }).count >= 4 else { return false }
      progress = min(1, max(0, (1 - after.reduce(0, +) / span) / (0.49 - sensitivity * 0.0028)))
    }
    guard progress >= 1, time - began >= 0.075 else { return false }
    last = time
    locked = guardLift
    origin = []
    return true
  }
}
func convert(_ ptr: UnsafePointer<PointSample>?, _ count: Int32) -> [Finger] {
  UnsafeBufferPointer(start: ptr, count: Int(count)).map {
    Finger(Int($0.id), Double($0.x), Double($0.y))
  }
}
