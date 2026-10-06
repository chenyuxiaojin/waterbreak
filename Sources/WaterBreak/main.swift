import AppKit
import ServiceManagement

@MainActor
private final class ReminderWindow: NSWindow {
    override var canBecomeKey: Bool { true }
}

@MainActor
private final class ReminderWindowController: NSObject {
    private let window: NSWindow
    private let countdownLabel = NSTextField(labelWithString: "02:00")
    private let skipButton = NSButton(title: "跳过休息", target: nil, action: nil)
    private var onSkip: (() -> Void)?

    init(screen: NSScreen, onSkip: @escaping () -> Void) {
        self.onSkip = onSkip

        let frame = screen.frame
        window = ReminderWindow(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false,
            screen: screen
        )
        super.init()

        window.setFrame(frame, display: false)
        configureWindow()
        configureContent()
    }

    func show(remaining: TimeInterval) {
        update(remaining: remaining)
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }

    func hide() {
        window.orderOut(nil)
    }

    func update(remaining: TimeInterval) {
        let seconds = max(0, Int(remaining.rounded(.up)))
        let minutesPart = seconds / 60
        let secondsPart = seconds % 60
        countdownLabel.stringValue = String(format: "%02d:%02d", minutesPart, secondsPart)
    }

    private func configureWindow() {
        window.isOpaque = true
        window.backgroundColor = NSColor(calibratedRed: 1.0, green: 0.32, blue: 0.26, alpha: 1.0)
        window.level = .screenSaver
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        window.hidesOnDeactivate = false
        window.hasShadow = false
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovable = false
    }

    private func configureContent() {
        let contentView = NSView(frame: NSRect(origin: .zero, size: window.frame.size))
        contentView.autoresizingMask = [.width, .height]

        let eyebrow = NSTextField(labelWithString: "健康提醒")
        eyebrow.font = .systemFont(ofSize: 19, weight: .semibold)
        eyebrow.textColor = NSColor(calibratedWhite: 0.12, alpha: 0.78)

        let title = NSTextField(labelWithString: "喝水，并站起来走动 2 分钟")
        title.font = .systemFont(ofSize: 42, weight: .bold)
        title.textColor = NSColor(calibratedWhite: 0.08, alpha: 1.0)
        title.alignment = .center
        title.maximumNumberOfLines = 2

        let subtitle = NSTextField(labelWithString: "让眼睛离开屏幕，活动一下身体。")
        subtitle.font = .systemFont(ofSize: 22, weight: .regular)
        subtitle.textColor = NSColor(calibratedWhite: 0.14, alpha: 0.86)
        subtitle.alignment = .center

        countdownLabel.font = .monospacedDigitSystemFont(ofSize: 112, weight: .bold)
        countdownLabel.textColor = NSColor(calibratedWhite: 0.07, alpha: 1.0)
        countdownLabel.alignment = .center

        skipButton.target = self
        skipButton.action = #selector(skipPressed)
        skipButton.bezelStyle = .rounded
        skipButton.controlSize = .large
        skipButton.font = .systemFont(ofSize: 18, weight: .medium)
        skipButton.contentTintColor = NSColor(calibratedWhite: 0.08, alpha: 1.0)

        let stack = NSStackView(views: [eyebrow, title, subtitle, countdownLabel, skipButton])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 22
        stack.setCustomSpacing(10, after: eyebrow)
        stack.setCustomSpacing(34, after: subtitle)
        stack.setCustomSpacing(30, after: countdownLabel)
        stack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(stack)
        window.contentView = contentView

        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: contentView.leadingAnchor, constant: 48),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: contentView.trailingAnchor, constant: -48)
        ])
    }

    @objc private func skipPressed() {
        onSkip?()
    }
}

@MainActor
private final class AppDelegate: NSObject, NSApplicationDelegate {
    private var timer: DispatchSourceTimer?
    private var clock = BreakClock()
    private var visibleDisplayIDs: [CGDirectDisplayID] = []
    private var skipMenuItem: NSMenuItem!
    private var testMenuItem: NSMenuItem!
    private var summaryItem: NSMenuItem!
    private var reminderWindows: [ReminderWindowController] = []

    private var statusItem: NSStatusItem!
    private var pauseMenuItem: NSMenuItem!
    private var startupMenuItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        buildStatusItem()
        registerForSystemStateChanges()
        if let session = CGSessionCopyCurrentDictionary() as? [String: Any] {
            clock.unlocked = !(session["CGSSessionScreenIsLocked"] as? Bool ?? false)
            clock.consoleActive = session[kCGSessionOnConsoleKey as String] as? Bool ?? true
        }
        clock.screenAwake = !awakeScreens.isEmpty
        clock.advance(to: ProcessInfo.processInfo.systemUptime)
        registerAsLoginItem()
        startTimer()
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.cancel()
        timer = nil
        closeReminderWindows()
    }

    private func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            if #available(macOS 11.0, *) {
                button.image = NSImage(systemSymbolName: "drop.fill", accessibilityDescription: "喝水提醒")
            } else {
                button.title = "💧"
            }
            button.toolTip = "喝水与站立提醒"
        }

        let menu = NSMenu()
        menu.autoenablesItems = false
        let statusTitle = NSMenuItem(title: "每 20 分钟提醒喝水并站立 2 分钟", action: nil, keyEquivalent: "")
        summaryItem = statusTitle
        statusTitle.isEnabled = false
        menu.addItem(statusTitle)
        menu.addItem(.separator())

        pauseMenuItem = NSMenuItem(title: "暂停计时", action: #selector(toggleManualPause), keyEquivalent: "p")
        pauseMenuItem.target = self
        menu.addItem(pauseMenuItem)

        let skipItem = NSMenuItem(title: "跳过当前休息", action: #selector(skipRest), keyEquivalent: "s")
        skipItem.target = self
        skipMenuItem = skipItem
        menu.addItem(skipItem)
        testMenuItem = NSMenuItem(title: "立即测试提醒（2 分钟）", action: #selector(testReminder), keyEquivalent: "")
        testMenuItem.target = self
        menu.addItem(testMenuItem)

        menu.addItem(.separator())
        startupMenuItem = NSMenuItem(title: "登录后自动启动", action: #selector(toggleLoginItem), keyEquivalent: "")
        startupMenuItem.target = self
        menu.addItem(startupMenuItem)
        updateLoginItemMenuState()

        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: "退出", action: #selector(terminate), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        statusItem.menu = menu
    }

    private func registerForSystemStateChanges() {
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        workspaceCenter.addObserver(self, selector: #selector(screenDidSleep), name: NSWorkspace.screensDidSleepNotification, object: nil)
        workspaceCenter.addObserver(self, selector: #selector(screenDidWake), name: NSWorkspace.screensDidWakeNotification, object: nil)
        workspaceCenter.addObserver(self, selector: #selector(sessionDidResignActive), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        workspaceCenter.addObserver(self, selector: #selector(sessionDidBecomeActive), name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)

        workspaceCenter.addObserver(self, selector: #selector(systemWillSleep), name: NSWorkspace.willSleepNotification, object: nil)
        workspaceCenter.addObserver(self, selector: #selector(systemDidWake), name: NSWorkspace.didWakeNotification, object: nil)
        let distributedCenter = DistributedNotificationCenter.default()
        distributedCenter.addObserver(self, selector: #selector(screenLocked), name: Notification.Name("com.apple.screenIsLocked"), object: nil, suspensionBehavior: .deliverImmediately)
        distributedCenter.addObserver(self, selector: #selector(screenUnlocked), name: Notification.Name("com.apple.screenIsUnlocked"), object: nil, suspensionBehavior: .deliverImmediately)
    }

    private func startTimer() {
        let source = DispatchSource.makeTimerSource(queue: .main)
        source.schedule(deadline: .now(), repeating: .milliseconds(250), leeway: .milliseconds(50))
        source.setEventHandler { [weak self] in
            guard let self else { return }
            Task { @MainActor in self.tick() }
        }
        source.resume()
        timer = source
    }

    private var awakeScreens: [NSScreen] {
        NSScreen.screens.filter {
            guard let id = $0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return false }
            return CGDisplayIsAsleep(id.uint32Value) == 0 && CGDisplayIsActive(id.uint32Value) != 0
        }
    }

    private func tick() {
        let previous = clock.phase
        clock.advance(to: ProcessInfo.processInfo.systemUptime)
        syncPresentation(playSound: previous == .working && clock.phase == .resting)
    }

    private func syncPresentation(playSound: Bool = false) {
        let screens = awakeScreens
        let ids = screens.compactMap { ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value }
        if clock.phase == .resting && clock.running && !screens.isEmpty {
            if ids != visibleDisplayIDs {
                closeReminderWindows()
                visibleDisplayIDs = ids
                reminderWindows = screens.map { screen in
                    ReminderWindowController(screen: screen) { [weak self] in self?.skipRest() }
                }
                reminderWindows.forEach { $0.show(remaining: clock.restRemaining) }
            }
            reminderWindows.forEach { $0.update(remaining: clock.restRemaining) }
            if playSound {
                NSSound.beep()
                NSApp.activate(ignoringOtherApps: true)
            }
        } else {
            closeReminderWindows()
        }
        pauseMenuItem.title = clock.manuallyPaused ? "继续计时" : "暂停计时"
        skipMenuItem.isEnabled = clock.phase == .resting
        testMenuItem.isEnabled = clock.running && clock.phase == .working
        let seconds = Int(ceil(clock.phase == .working ? clock.workDuration - clock.workElapsed : clock.restRemaining))
        let time = String(format: "%02d:%02d", max(0, seconds) / 60, max(0, seconds) % 60)
        summaryItem.title = clock.running ? (clock.phase == .working ? "距离下次休息 " : "休息剩余 ") + time : "已暂停 · 剩余 " + time
        statusItem.button?.toolTip = summaryItem.title
    }

    private func closeReminderWindows() {
        reminderWindows.forEach { $0.hide() }
        reminderWindows.removeAll()
        visibleDisplayIDs.removeAll()
    }

    // Account for time under the old state before applying the new state.
    // Independent gates prevent a display wake from overriding a locked session.
    private func changeState(_ update: (inout BreakClock) -> Void) {
        clock.advance(to: ProcessInfo.processInfo.systemUptime)
        update(&clock)
        syncPresentation()
    }

    @objc private func screenDidSleep() { changeState { $0.screenAwake = false } }
    @objc private func screenDidWake() { changeState { $0.screenAwake = true } }
    @objc private func screenLocked() { changeState { $0.unlocked = false } }
    @objc private func screenUnlocked() { changeState { $0.unlocked = true } }
    @objc private func sessionDidResignActive() { changeState { $0.consoleActive = false } }
    @objc private func sessionDidBecomeActive() { changeState { $0.consoleActive = true } }
    @objc private func systemWillSleep() { changeState { $0.systemAwake = false } }
    @objc private func systemDidWake() { changeState { $0.systemAwake = true } }
    @objc private func toggleManualPause() { changeState { $0.manuallyPaused.toggle() } }

    @objc private func testReminder() {
        guard clock.running, clock.phase == .working else { return }
        clock.startRest(at: ProcessInfo.processInfo.systemUptime)
        syncPresentation(playSound: true)
    }

    @objc private func skipRest() {
        guard clock.phase == .resting else { return }
        clock.finishRest(at: ProcessInfo.processInfo.systemUptime)
        syncPresentation()
    }

    private func registerAsLoginItem() {
        guard !UserDefaults.standard.bool(forKey: "loginItemInitialized") else {
            updateLoginItemMenuState()
            return
        }
        do {
            if SMAppService.mainApp.status == .notRegistered { try SMAppService.mainApp.register() }
            UserDefaults.standard.set(true, forKey: "loginItemInitialized")
        } catch {
            NSLog("[WaterBreak] 登录项注册失败：\(error.localizedDescription)")
        }
        updateLoginItemMenuState()
    }

    @objc private func toggleLoginItem() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else if SMAppService.mainApp.status == .requiresApproval {
                SMAppService.openSystemSettingsLoginItems()
            } else {
                try SMAppService.mainApp.register()
            }
            UserDefaults.standard.set(true, forKey: "loginItemInitialized")
        } catch {
            NSSound.beep()
            NSLog("[WaterBreak] 登录项切换失败：\(error.localizedDescription)")
        }
        updateLoginItemMenuState()
    }

    private func updateLoginItemMenuState() {
        guard startupMenuItem != nil else { return }
        startupMenuItem.title = SMAppService.mainApp.status == .requiresApproval ? "登录后自动启动（需在系统设置允许）" : "登录后自动启动"
        startupMenuItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    @objc private func terminate() {
        NSApp.terminate(nil)
    }
}

@main
@MainActor
private struct WaterBreakApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
