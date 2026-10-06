import Foundation

@main
struct ClockChecks {
    static func main() {
        var checks = 0
        func expect(_ condition: Bool, _ name: String) {
            guard condition else { fatalError("FAIL: \(name)") }
            checks += 1
            print("PASS: \(name)")
        }
        var c = BreakClock()
        c.advance(to: 100)
        c.advance(to: 1299)
        expect(c.phase == .working && c.workElapsed == 1199, "20 分钟前不触发")
        c.advance(to: 1300)
        expect(c.phase == .resting && c.restRemaining == 120, "累计 20 分钟开始 120 秒休息")
        c.advance(to: 1310)
        c.unlocked = false
        c.advance(to: 2000)
        c.screenAwake = false
        c.advance(to: 2010)
        c.screenAwake = true
        c.advance(to: 2020)
        expect(c.restRemaining == 110 && !c.running, "锁屏期间屏幕唤醒不能恢复计时")
        c.unlocked = true
        c.advance(to: 2030)
        expect(c.restRemaining == 100, "解锁后续计剩余休息")
        c.manuallyPaused = true
        c.unlocked = false
        c.advance(to: 2040)
        c.unlocked = true
        c.advance(to: 2100)
        expect(c.restRemaining == 100 && !c.running, "手动暂停不能被解锁覆盖")
        c.manuallyPaused = false
        c.advance(to: 2200)
        expect(c.phase == .working && c.workElapsed == 0, "休息完成开始全新工作周期")
        c.advance(to: 2500)
        c.systemAwake = false
        c.advance(to: 10000)
        c.systemAwake = true
        c.advance(to: 10010)
        expect(c.workElapsed == 310, "系统睡眠不计入工作时间且不清零")
        c.consoleActive = false
        c.advance(to: 11000)
        c.unlocked = true
        expect(!c.running && c.workElapsed == 310, "切换用户时解锁事件不能越过会话门控")
        c.consoleActive = true
        c.startRest(at: 11000)
        c.advance(to: 11020)
        c.finishRest(at: 11020)
        c.advance(to: 11021)
        expect(c.phase == .working && c.workElapsed == 1, "跳过休息后重新累计工作时间")
        var fast = BreakClock(workDuration: 2, restDuration: 1)
        fast.advance(to: 0)
        fast.advance(to: 2)
        expect(fast.phase == .resting, "加速测试触发提醒")
        fast.advance(to: 3)
        fast.advance(to: 5)
        expect(fast.phase == .resting && fast.restRemaining == 1, "连续多个周期无重复触发")
        fast.screenAwake = false
        fast.advance(to: 100)
        expect(fast.restRemaining == 1, "熄屏保留休息倒计时")
        print("All \(checks) checks passed")
    }
}
