import Foundation

private var detectors = [Detector(), Detector()]
private var peaks = [0, 0]
private var totals = [0, 0]
private let lock = NSLock()
@main enum Probe {
  static func main() {
    let mask = touchStart { k, p, n, t in
      lock.lock()
      defer { lock.unlock() }
      let i = Int(k)
      if n > peaks[i] {
        peaks[i] = Int(n)
        print("device", i, "peak", n)
      }
      if detectors[i].feed(convert(p, n), mouse: i == 1, time: ProcessInfo.processInfo.systemUptime)
      {
        totals[i] += 1
        print("recognized", i, totals[i])
      }
    }
    print("mask", mask)
    RunLoop.main.run(
      until: Date().addingTimeInterval(Double(CommandLine.arguments.last ?? "") ?? 60))
    touchStop()
    print("peak", peaks, "gestures", totals)
  }
}
