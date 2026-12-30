import AppKit

@main enum PermissionRefreshTests {
  static func main() {
    var granted = false, safe = true
    var starts = 0, probes = 0
    var reply: ((Bool) -> Void)?
    func make(_ resumed: Bool = false) -> PermissionRefresh {
      PermissionRefresh(resumed: resumed, check: { granted }, canRecover: { safe },
                        recover: { starts += 1; return true },
                        probe: { probes += 1; reply = $0 })
    }
    let direct = make()
    direct.refresh()
    precondition(direct.pending)
    granted = true
    RunLoop.main.run(until: Date().addingTimeInterval(2.6))
    precondition(!direct.pending && probes == 0 && starts == 0)
    granted = false
    direct.refresh()
    direct.tick()
    direct.tick()
    precondition(probes == 1)
    reply?(false)
    precondition(direct.pending && starts == 0)
    direct.tick()
    granted = true
    reply?(true)
    precondition(!direct.pending && starts == 0)
    granted = false
    let stale = make()
    safe = false
    stale.refresh()
    stale.tick()
    precondition(stale.pending && probes == 2)
    safe = true
    stale.tick()
    reply?(true)
    stale.refresh()
    stale.tick()
    precondition(starts == 1 && !stale.pending)
    stale.recoveryFailed()
    stale.tick()
    precondition(starts == 1 && stale.pending)
    stale.stop()
    let resumed = make(true)
    resumed.refresh()
    resumed.tick()
    precondition(starts == 1 && probes == 3)
    granted = true
    resumed.tick()
    precondition(!resumed.pending)
    granted = false
    resumed.refresh()
    resumed.tick()
    resumed.stop()
    reply?(true)
    precondition(starts == 1 && !resumed.pending)
    print("Permission refresh: timer, denial, race, deferral, recovery, loop guard and shutdown passed")
  }
}
