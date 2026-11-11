import AppKit
import Darwin

final class App: NSObject, NSApplicationDelegate, NSWindowDelegate {
    var window: NSWindow!
    let mode = NSPopUpButton()
    let concurrency = NSPopUpButton()
    let minutes = NSTextField(string: "5")
    let startButton = NSButton(title: "开始测试", target: nil, action: nil)
    let stopButton = NSButton(title: "停止测试", target: nil, action: nil)
    let markButton = NSButton(title: "听到哒哒声，记录此刻", target: nil, action: nil)
    let status = NSTextField(labelWithString: "待机 · 尚未开始测试")
    let details = NSTextField(wrappingLabelWithString: "")
    let info = NSTextField(wrappingLabelWithString: "")
    var process: Process?
    var timer: Timer?
    var began: Date?
    var logged = 0
    var runDirectory: URL?
    var logHandle: FileHandle?
    var stopping = false
    var pressureSource: DispatchSourceMemoryPressure?
    var testSeconds: Double = 300

    func label(_ text: String, size: CGFloat = 14, bold: Bool = false) -> NSTextField {
        let v = NSTextField(wrappingLabelWithString: text)
        v.font = bold ? .boldSystemFont(ofSize: size) : .systemFont(ofSize: size)
        return v
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        let appMenu = NSMenuItem(); menu.addItem(appMenu)
        appMenu.submenu = NSMenu()
        appMenu.submenu?.addItem(withTitle: "退出编译异响测试", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        NSApp.mainMenu = menu
        window = NSWindow(contentRect: NSRect(x: 0,y: 0,width: 600,height: 480), styleMask: [.titled,.closable,.miniaturizable], backing: .buffered, defer: false)
        window.title = "编译异响测试"
        window.delegate = self
        window.center()
        let stack = NSStackView()
        stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 18
        stack.translatesAutoresizingMaskIntoConstraints = false
        window.contentView!.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: window.contentView!.leadingAnchor,constant: 28),
            stack.trailingAnchor.constraint(equalTo: window.contentView!.trailingAnchor,constant: -28),
            stack.topAnchor.constraint(equalTo: window.contentView!.topAnchor,constant: 28)
        ])
        stack.addArrangedSubview(label("复现编译时的哒哒声",size: 26,bold: true))
        stack.addArrangedSubview(label("先将左右风扇切回 Auto，接好电源，放在硬桌面上。\n测试开启后，请留意响声与卡顿是否重现。"))
        mode.addItems(withTitles: ["持续编译 · 模拟构建发热", "间歇编译 · 10 秒运行 / 6 秒休息", "纯计算 · 对照是否与编译有关"])
        let maxWorkers = min(12,max(1,ProcessInfo.processInfo.activeProcessorCount-3))
        for n in Array(Set([1,4,8,maxWorkers].filter { $0 <= maxWorkers })).sorted() {
            concurrency.addItem(withTitle: "\(n) 路并行")
            concurrency.lastItem!.tag = n
        }
        concurrency.selectItem(withTag: min(8,maxWorkers))
        let settings = NSStackView(views: [mode,concurrency]); settings.spacing = 12
        stack.addArrangedSubview(settings)
        let numberFormat = NumberFormatter()
        numberFormat.numberStyle = .none
        numberFormat.allowsFloats = false
        numberFormat.minimum = 1
        numberFormat.maximum = NSNumber(value: Int32.max / 60)
        minutes.formatter = numberFormat
        minutes.stringValue = String(max(1, UserDefaults.standard.integer(forKey: "testMinutes")))
        if UserDefaults.standard.object(forKey: "testMinutes") == nil { minutes.stringValue = "5" }
        minutes.widthAnchor.constraint(equalToConstant: 85).isActive = true
        minutes.setAccessibilityLabel("测试时长（分钟）")
        let durationRow = NSStackView(views: [label("测试时长"), minutes, label("分钟")])
        durationRow.spacing = 10
        stack.addArrangedSubview(durationRow)
        startButton.target = self; startButton.action = #selector(start)
        startButton.bezelStyle = .rounded; startButton.keyEquivalent = "\r"
        stopButton.target = self; stopButton.action = #selector(stopClicked)
        stopButton.bezelStyle = .rounded; stopButton.keyEquivalent = "\u{1b}"; stopButton.isEnabled = false
        let buttons = NSStackView(views: [startButton,stopButton]); buttons.spacing = 12
        stack.addArrangedSubview(buttons)
        status.font = .monospacedDigitSystemFont(ofSize: 18,weight: .medium)
        stack.addArrangedSubview(status)
        details.font = .systemFont(ofSize: 13); stack.addArrangedSubview(details)
        markButton.target = self; markButton.action = #selector(mark)
        markButton.bezelStyle = .rounded; markButton.isEnabled = false
        let logs = NSButton(title: "查看测试记录", target: self, action: #selector(showLogs)); logs.bezelStyle = .rounded
        let records = NSStackView(views: [markButton,logs]); records.spacing = 12
        stack.addArrangedSubview(records)
        info.stringValue = "到设定时间自动停止，随时按 Esc 停止，关窗也会停止。\n这会增加计算负载；风扇仍由系统控制，不保证一定复现异响。"
        info.font = .systemFont(ofSize: 12); info.textColor = .secondaryLabelColor
        stack.addArrangedSubview(info)
        window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
        if CommandLine.arguments.contains("--smoke-test") { start() }
    }
    var logsRoot: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/BuildNoiseTest")
    }
    func log(_ text: String) {
        let line = "\(ISO8601DateFormatter().string(from: Date())) \(text)\n"
        if let data = line.data(using: .utf8) { try? logHandle?.write(contentsOf: data) }
    }
    func readCommand(_ path: String,_ args: [String]) -> String {
        let p = Process(); p.executableURL = URL(fileURLWithPath:path); p.arguments = args
        let pipe = Pipe(); p.standardOutput = pipe; p.standardError = FileHandle.nullDevice
        do { try p.run(); let data = pipe.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit(); return String(data:data,encoding:.utf8)?.trimmingCharacters(in:.whitespacesAndNewlines) ?? "" } catch { return "读取失败" }
    }
    @objc func start() {
        guard process == nil else { return }
        window.makeFirstResponder(nil)
        guard let requestedMinutes = Int(minutes.stringValue), requestedMinutes >= 1,
              requestedMinutes <= Int(Int32.max / 60) else {
            status.stringValue = "请输入有效的正整数分钟数"
            return
        }
        UserDefaults.standard.set(requestedMinutes, forKey: "testMinutes")
        testSeconds = CommandLine.arguments.contains("--smoke-test") ? 5 : Double(requestedMinutes * 60)
        do {
            let compiler = readCommand("/usr/bin/xcrun",["--find","clang++"])
            guard FileManager.default.isExecutableFile(atPath: compiler) else { throw NSError(domain:"需要 Xcode 或命令行工具才能编译",code:1) }
            let run = logsRoot.appendingPathComponent(UUID().uuidString)
            try FileManager.default.createDirectory(at:run,withIntermediateDirectories:true)
            runDirectory = run
            let logURL = run.appendingPathComponent("测试记录.txt")
            FileManager.default.createFile(atPath:logURL.path,contents:nil)
            logHandle = try FileHandle(forWritingTo:logURL)
            let workers = concurrency.selectedItem!.tag
            log("开始；模式=\(mode.titleOfSelectedItem ?? "")；并行=\(workers)；最长=\(Int(testSeconds))秒；macOS=\(ProcessInfo.processInfo.operatingSystemVersionString)")
            log(readCommand("/usr/sbin/sysctl",["vm.swapusage","hw.model","hw.memsize"]))
            let p = Process(); p.executableURL = Bundle.main.resourceURL!.appendingPathComponent("noise-runner")
            let kind = ["compile","pulse","cpu"][mode.indexOfSelectedItem]
            p.arguments = [kind,String(workers),String(Int(testSeconds)),Bundle.main.resourceURL!.appendingPathComponent("workload.cpp").path,String(getpid()),compiler]
            p.standardOutput = logHandle
            p.standardError = logHandle
            p.terminationHandler = { [weak self] child in
                DispatchQueue.main.async { self?.finished(child.terminationStatus == 0 ? "本轮结束，负载已停止" : "测试异常结束，请查看记录") }
            }
            try p.run(); process = p; began = Date(); stopping = false; logged = 0
            startButton.isEnabled = false; stopButton.isEnabled = true; markButton.isEnabled = true
            mode.isEnabled = false; concurrency.isEnabled = false; minutes.isEnabled = false
            pressureSource = DispatchSource.makeMemoryPressureSource(eventMask:[.critical],queue:.main)
            pressureSource?.setEventHandler { [weak self] in self?.stop("内存压力过高，自动停止") }
            pressureSource?.resume()
            timer = Timer.scheduledTimer(withTimeInterval:1,repeats:true) { [weak self] _ in self?.tick() }
            tick()
        } catch { finished("无法启动：\(error.localizedDescription)") }
    }
    func tick() {
        guard let began, !stopping else { return }
        let elapsed = Int(Date().timeIntervalSince(began))
        status.stringValue = "测试中 · \(elapsed / 60):\(String(format:"%02d",elapsed % 60)) / \(Int(testSeconds)/60):\(String(format:"%02d",Int(testSeconds)%60))"
        let thermal = ["正常","轻度升温","较热","过热"]
        let index = min(3,ProcessInfo.processInfo.thermalState.rawValue)
        details.stringValue = "系统热状态：\(thermal[index])\n\(readCommand("/usr/sbin/sysctl",["-n","vm.swapusage"]))"
        if elapsed >= logged { log(details.stringValue); logged = elapsed+5 }
        if index == 3 { stop("系统报告过热，自动停止") }
        else if Double(elapsed) >= testSeconds { stop("已达时限，负载已停止") }
    }
    @objc func stopClicked() { stop("手动停止") }
    func stop(_ reason: String) {
        guard let p = process, !stopping else { return }
        stopping = true; log(reason); stopButton.isEnabled = false
        // Signal the supervisor; it owns and reaps every compiler child.
        if p.isRunning { p.terminate() }
        status.stringValue = "正在停止负载…"
    }
    func finished(_ message: String) {
        timer?.invalidate(); timer = nil; pressureSource?.cancel(); pressureSource = nil
        log(message); try? logHandle?.close(); logHandle = nil
        process = nil; began = nil; stopping = false
        startButton.isEnabled = true; stopButton.isEnabled = false; markButton.isEnabled = false
        mode.isEnabled = true; concurrency.isEnabled = true; minutes.isEnabled = true
        status.stringValue = message
        if CommandLine.arguments.contains("--smoke-test") { NSApp.terminate(nil) }
    }
    @objc func mark() {
        let elapsed = Int(Date().timeIntervalSince(began ?? Date()))
        log("【听到哒哒声】开始后 \(elapsed) 秒\n\(details.stringValue)")
        info.stringValue = "已记录响声时间：第 \(elapsed) 秒。可用手机录下声音，一起给店员看。"
    }
    @objc func showLogs() {
        try? FileManager.default.createDirectory(at:logsRoot,withIntermediateDirectories:true)
        NSWorkspace.shared.open(runDirectory ?? logsRoot)
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool { NSApp.terminate(nil); return false }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if let p = process, p.isRunning {
            log("退出应用，停止全部负载")
            p.terminate(); p.waitUntilExit()
        }
        return .terminateNow
    }
}
let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
