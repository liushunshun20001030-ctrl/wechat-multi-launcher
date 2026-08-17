import Cocoa
import UniformTypeIdentifiers

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var weChatURL: URL?
    private let cloneRoot = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/微信多开启动器", isDirectory: true)
    private var window: NSWindow!
    private var statusLabel: NSTextField!
    private var buttons: [NSButton] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        weChatURL = discoverWeChat()
        buildWindow()
    }

    private func buildWindow() {
        let contentRect = NSRect(x: 0, y: 0, width: 430, height: 255)
        window = NSWindow(
            contentRect: contentRect,
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "微信多开启动器"
        window.center()
        window.isReleasedWhenClosed = false

        let root = NSView(frame: contentRect)
        window.contentView = root

        let title = NSTextField(labelWithString: "微信多开启动器")
        title.font = .boldSystemFont(ofSize: 22)
        title.alignment = .center
        title.translatesAutoresizingMaskIntoConstraints = false

        let description = NSTextField(labelWithString: "启动官方微信的独立进程。请分别扫码登录账号。")
        description.textColor = .secondaryLabelColor
        description.alignment = .center
        description.translatesAutoresizingMaskIntoConstraints = false

        let firstButton = makeButton(title: "启动微信 1", action: #selector(launchFirst))
        let secondButton = makeButton(title: "启动微信 2", action: #selector(launchSecond))
        let chooseButton = makeButton(title: "选择微信路径", action: #selector(chooseWeChat))
        buttons = [firstButton, secondButton]

        statusLabel = NSTextField(labelWithString: "准备就绪")
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.alignment = .center
        statusLabel.lineBreakMode = .byTruncatingMiddle
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        let note = NSTextField(labelWithString: "提示：微信版本可能限制多开；本工具不修改微信协议或登录状态。")
        note.font = .systemFont(ofSize: 11)
        note.textColor = .tertiaryLabelColor
        note.alignment = .center
        note.translatesAutoresizingMaskIntoConstraints = false

        root.addSubview(title)
        root.addSubview(description)
        root.addSubview(firstButton)
        root.addSubview(secondButton)
        root.addSubview(chooseButton)
        root.addSubview(statusLabel)
        root.addSubview(note)

        NSLayoutConstraint.activate([
            title.topAnchor.constraint(equalTo: root.topAnchor, constant: 28),
            title.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 20),
            title.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -20),

            description.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 8),
            description.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 20),
            description.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -20),

            firstButton.topAnchor.constraint(equalTo: description.bottomAnchor, constant: 28),
            firstButton.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 42),
            firstButton.widthAnchor.constraint(equalToConstant: 150),
            firstButton.heightAnchor.constraint(equalToConstant: 38),

            secondButton.topAnchor.constraint(equalTo: firstButton.topAnchor),
            secondButton.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -42),
            secondButton.widthAnchor.constraint(equalTo: firstButton.widthAnchor),
            secondButton.heightAnchor.constraint(equalTo: firstButton.heightAnchor),

            chooseButton.topAnchor.constraint(equalTo: firstButton.bottomAnchor, constant: 10),
            chooseButton.centerXAnchor.constraint(equalTo: root.centerXAnchor),
            chooseButton.widthAnchor.constraint(equalToConstant: 150),
            chooseButton.heightAnchor.constraint(equalToConstant: 32),

            statusLabel.topAnchor.constraint(equalTo: chooseButton.bottomAnchor, constant: 12),
            statusLabel.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 20),
            statusLabel.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -20),

            note.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -18),
            note.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 18),
            note.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -18)
        ])

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        updateStatus()
    }

    private func makeButton(title: String, action: Selector) -> NSButton {
        let button = NSButton(title: title, target: self, action: action)
        button.bezelStyle = .rounded
        button.font = .systemFont(ofSize: 15, weight: .medium)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }

    @objc private func launchFirst() {
        launch(instance: 1)
    }

    @objc private func launchSecond() {
        launch(instance: 2)
    }

    @objc private func chooseWeChat() {
        let panel = NSOpenPanel()
        panel.title = "选择微信应用"
        panel.message = "请选择微信.app"
        panel.prompt = "选择"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.applicationBundle]

        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        guard isWeChatApp(url) else {
            statusLabel.stringValue = "所选应用不是微信"
            return
        }

        weChatURL = url
        updateStatus()
    }

    private func discoverWeChat() -> URL? {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.tencent.xinWeChat"),
           isWeChatApp(url) {
            return url
        }

        let candidates = [
            FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Applications/微信.app"),
            URL(fileURLWithPath: "/Applications/微信.app"),
            URL(fileURLWithPath: "/Applications/WeChat.app")
        ]

        return candidates.first(where: { isWeChatApp($0) })
    }

    private func isWeChatApp(_ url: URL) -> Bool {
        guard FileManager.default.fileExists(atPath: url.path),
              let bundle = Bundle(url: url) else {
            return false
        }

        let identifier = bundle.bundleIdentifier ?? ""
        let name = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
            ?? bundle.object(forInfoDictionaryKey: "CFBundleName") as? String
            ?? ""

        return identifier == "com.tencent.xinWeChat"
            || name.localizedCaseInsensitiveContains("微信")
            || name.localizedCaseInsensitiveContains("WeChat")
    }

    private func updateStatus() {
        if let weChatURL {
            statusLabel.stringValue = "已找到微信：\(weChatURL.path)"
        } else {
            statusLabel.stringValue = "未找到微信，请选择微信路径"
        }
    }

    private func launch(instance: Int) {
        guard weChatURL != nil else {
            statusLabel.stringValue = "未找到微信，请先选择微信路径"
            return
        }

        buttons.forEach { $0.isEnabled = false }
        statusLabel.stringValue = "正在准备微信 \(instance) 独立副本…首次需要复制约 658MB"

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            do {
                let clone = try self?.prepareClone(instance: instance)
                guard let clone else { throw LauncherError.cloneFailed }
                try self?.launchClone(clone, instance: instance)
                DispatchQueue.main.async {
                    self?.buttons.forEach { $0.isEnabled = true }
                    self?.statusLabel.stringValue = "已启动微信 \(instance) 独立副本"
                }
            } catch {
                DispatchQueue.main.async {
                    self?.buttons.forEach { $0.isEnabled = true }
                    self?.statusLabel.stringValue = "启动失败：\(error.localizedDescription)"
                }
            }
        }
    }

    private func prepareClone(instance: Int) throws -> URL {
        guard let sourceWeChatURL = weChatURL else {
            throw LauncherError.cloneFailed
        }

        let fileManager = FileManager.default
        try fileManager.createDirectory(at: cloneRoot, withIntermediateDirectories: true)
        let clone = cloneRoot.appendingPathComponent("微信 \(instance).app")
        let marker = clone.appendingPathComponent("Contents/.codex-wechat-clone-v2-\(instance)")

        if !fileManager.fileExists(atPath: marker.path) {
            if fileManager.fileExists(atPath: clone.path) {
                try fileManager.removeItem(at: clone)
            }
            try runCommand("/usr/bin/ditto", arguments: [sourceWeChatURL.path, clone.path])
            try runCommand("/usr/bin/plutil", arguments: [
                "-replace", "CFBundleIdentifier",
                "-string", "local.codex.wechat.clone.\(instance)",
                clone.appendingPathComponent("Contents/Info.plist").path
            ])
            try "微信多开启动器副本 \(instance)".write(to: marker, atomically: true, encoding: .utf8)
            _ = try? runCommand("/usr/bin/codesign", arguments: ["--force", "--deep", "--sign", "-", clone.path])
        }
        return clone
    }

    private func launchClone(_ clone: URL, instance: Int) throws {
        let instanceHome = cloneRoot.appendingPathComponent("账号\(instance)", isDirectory: true)
        try FileManager.default.createDirectory(at: instanceHome, withIntermediateDirectories: true)

        let executable = clone.appendingPathComponent("Contents/MacOS/WeChat")
        let process = Process()
        process.executableURL = executable
        process.currentDirectoryURL = instanceHome
        process.environment = [
            "HOME": instanceHome.path,
            "TMPDIR": instanceHome.appendingPathComponent("tmp", isDirectory: true).path
        ]
        try FileManager.default.createDirectory(atPath: instanceHome.appendingPathComponent("tmp").path,
                                                withIntermediateDirectories: true)
        try process.run()
    }

    @discardableResult
    private func runCommand(_ executable: String, arguments: [String]) throws -> String {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.standardOutput = output
        process.standardError = output
        try process.run()
        process.waitUntilExit()
        let text = String(data: output.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        guard process.terminationStatus == 0 else {
            throw LauncherError.commandFailed(executable, text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return text
    }
}

private enum LauncherError: LocalizedError {
    case cloneFailed
    case commandFailed(String, String)

    var errorDescription: String? {
        switch self {
        case .cloneFailed:
            return "无法创建微信独立副本"
        case let .commandFailed(command, output):
            return output.isEmpty ? "命令执行失败：\(command)" : output
        }
    }
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.setActivationPolicy(.regular)
application.run()
