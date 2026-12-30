import AppKit

// A running process can retain a negative PostEvent result after a grant.
// A fresh process checks the same executable without prompting or posting events.
final class PermissionRefresh {
  static let probeArgument = "--check-post-event-access"
  private var timer: Timer?
  private var attempts = 0
  private var probing = false
  private var recovering = false
  private var blocked: Bool
  private var stopped = false
  var check: () -> Bool
  var probe: (@escaping (Bool) -> Void) -> Void
  var recover: () -> Bool
  var canRecover: () -> Bool
  var pending: Bool { timer != nil }

  init(resumed: Bool, check: @escaping () -> Bool, canRecover: @escaping () -> Bool,
       recover: @escaping () -> Bool, probe: @escaping (@escaping (Bool) -> Void) -> Void = freshCheck) {
    self.blocked = resumed
    self.check = check
    self.canRecover = canRecover
    self.recover = recover
    self.probe = probe
  }

  func refresh() {
    guard !stopped, !recovering else { return }
    attempts = 0
    timer?.invalidate()
    timer = nil
    if check() { blocked = false; return }
    if !probing { schedule() }
  }

  private func schedule() {
    guard !stopped, !recovering, timer == nil else { return }
    let delay: TimeInterval = attempts < 5 ? 2 : attempts < 20 ? 5 : 30
    let next = Timer(timeInterval: delay, repeats: false) { [weak self] _ in self?.tick() }
    next.tolerance = delay / 10
    timer = next
    RunLoop.main.add(next, forMode: .common)
  }

  func tick() {
    timer?.invalidate()
    timer = nil
    guard !stopped, !probing, !recovering else { return }
    if check() { blocked = false; return }
    attempts += 1
    guard !blocked, canRecover() else { schedule(); return }
    probing = true
    probe { [weak self] granted in
      guard let self, !self.stopped else { return }
      self.probing = false
      if self.check() { self.blocked = false; return }
      if granted && self.canRecover() {
        self.recovering = true
        if self.recover() { return }
        self.recovering = false
      }
      self.schedule()
    }
  }

  func recoveryFailed() {
    recovering = false
    blocked = true
    schedule()
  }

  func stop() {
    stopped = true
    timer?.invalidate()
    timer = nil
  }

  private static func freshCheck(_ done: @escaping (Bool) -> Void) {
    guard let url = Bundle.main.executableURL else { done(false); return }
    let child = Process()
    child.executableURL = url
    child.arguments = [probeArgument]
    child.terminationHandler = { process in
      let ok = process.terminationReason == .exit && process.terminationStatus == 0
      DispatchQueue.main.async { done(ok) }
    }
    do {
      try child.run()
      DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
        if child.isRunning { child.terminate() }
      }
    } catch { done(false) }
  }
}
