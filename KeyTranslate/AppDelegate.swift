//
//  AppDelegate.swift
//  KeyTranslate
//
//  Created by Matanel Ohayon on 16/02/2026.
//

import Foundation
import Cocoa
import ApplicationServices
import UserNotifications
import ServiceManagement

// MARK: - Log Window (opens on demand)

class LogWindowController: NSWindowController {

    private var textView: NSTextView!
    private var scrollView: NSScrollView!

    convenience init() {
        let window = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 400),
            styleMask: [.titled, .closable, .resizable, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        window.title = "KeyTranslate — Activity Log"
        window.level = .floating
        window.isFloatingPanel = true
        window.becomesKeyOnlyIfNeeded = true
        window.center()
        window.setFrameAutosaveName("LogWindow")

        self.init(window: window)
        setupUI()
    }

    private func setupUI() {
        guard let contentView = window?.contentView else { return }
        
        contentView.wantsLayer = true
        contentView.layer?.backgroundColor = NSColor(white: 0.12, alpha: 1.0).cgColor

        // Scroll view for logs
        let scrollFrame = NSRect(x: 0, y: 0, width: 520, height: 400)
        scrollView = NSScrollView(frame: scrollFrame)
        scrollView.autoresizingMask = [.width, .height]
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.borderType = .noBorder

        // Text view
        textView = NSTextView(frame: scrollView.bounds)
        textView.isEditable = false
        textView.isSelectable = true
        textView.backgroundColor = NSColor(white: 0.08, alpha: 1.0)
        textView.textContainerInset = NSSize(width: 12, height: 12)
        textView.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        textView.textColor = .white
        textView.autoresizingMask = [.width]
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.textContainer?.widthTracksTextView = true

        scrollView.documentView = textView
        contentView.addSubview(scrollView)

        log("KeyTranslate started ✦")
    }

    func log(_ message: String) {
        DispatchQueue.main.async {
            guard let textView = self.textView else { return }

            let timestamp = DateFormatter.localizedString(
                from: Date(),
                dateStyle: .none,
                timeStyle: .medium
            )

            // Color-code by message type
            let color: NSColor
            if message.contains("ERROR") {
                color = NSColor(red: 1, green: 0.4, blue: 0.4, alpha: 1)
            } else if message.contains("→") {
                color = NSColor(red: 0.4, green: 1, blue: 0.6, alpha: 1)
            } else if message.contains("HOTKEY") {
                color = NSColor(red: 1, green: 0.85, blue: 0.4, alpha: 1)
            } else if message.contains("⚙️") {
                color = NSColor(red: 0.6, green: 0.8, blue: 1, alpha: 1)
            } else {
                color = NSColor(white: 0.75, alpha: 1)
            }

            let line = "[\(timestamp)] \(message)\n"
            let attrs: [NSAttributedString.Key: Any] = [
                .foregroundColor: color,
                .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
            ]
            let attributed = NSAttributedString(string: line, attributes: attrs)

            textView.textStorage?.append(attributed)
            textView.scrollToEndOfDocument(nil)
        }
    }
    
    func clearLog() {
        DispatchQueue.main.async {
            self.textView.string = ""
            self.log("Log cleared")
        }
    }
}

// MARK: - Hotkey Settings Window

class HotkeySettingsController: NSWindowController {

    private var instructionLabel: NSTextField!
    private var currentHotkeyLabel: NSTextField!
    private var recordingView: NSView!
    private var saveButton: NSButton!
    private var cancelButton: NSButton!
    
    private var isRecording = false
    private var capturedModifiers: NSEvent.ModifierFlags = []
    private var capturedKey: String?
    private var eventMonitor: Any?
    
    weak var delegate: HotkeySettingsDelegate?

    convenience init() {
        let window = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 220),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Hotkey Settings"
        window.level = .floating
        window.center()

        self.init(window: window)
        setupUI()
    }

    private func setupUI() {
        guard let contentView = window?.contentView else { return }

        // Instruction
        instructionLabel = NSTextField(labelWithString: "Click the box below and press your desired hotkey combination:")
        instructionLabel.frame = NSRect(x: 20, y: 160, width: 360, height: 40)
        instructionLabel.font = .systemFont(ofSize: 13)
        contentView.addSubview(instructionLabel)

        // Current hotkey display
        currentHotkeyLabel = NSTextField(labelWithString: "Current: ⌃⇧T")
        currentHotkeyLabel.frame = NSRect(x: 20, y: 130, width: 360, height: 20)
        currentHotkeyLabel.font = .systemFont(ofSize: 11)
        currentHotkeyLabel.textColor = .secondaryLabelColor
        contentView.addSubview(currentHotkeyLabel)

        // Recording view (clickable)
        recordingView = NSView(frame: NSRect(x: 80, y: 60, width: 240, height: 50))
        recordingView.wantsLayer = true
        recordingView.layer?.backgroundColor = NSColor(white: 0.2, alpha: 1).cgColor
        recordingView.layer?.cornerRadius = 8
        recordingView.layer?.borderColor = NSColor.controlAccentColor.cgColor
        recordingView.layer?.borderWidth = 0
        
        let clickRecognizer = NSClickGestureRecognizer(target: self, action: #selector(startRecording))
        recordingView.addGestureRecognizer(clickRecognizer)
        
        let recordLabel = NSTextField(labelWithString: "Click to record")
        recordLabel.frame = recordingView.bounds
        recordLabel.alignment = .center
        recordLabel.isEditable = false
        recordLabel.isBordered = false
        recordLabel.backgroundColor = .clear
        recordLabel.textColor = .secondaryLabelColor
        recordLabel.font = .systemFont(ofSize: 14)
        recordingView.addSubview(recordLabel)
        
        contentView.addSubview(recordingView)

        // Buttons
        saveButton = NSButton(frame: NSRect(x: 220, y: 15, width: 80, height: 32))
        saveButton.title = "Save"
        saveButton.bezelStyle = .rounded
        saveButton.target = self
        saveButton.action = #selector(savePressed)
        saveButton.isEnabled = false
        contentView.addSubview(saveButton)

        cancelButton = NSButton(frame: NSRect(x: 310, y: 15, width: 80, height: 32))
        cancelButton.title = "Cancel"
        cancelButton.bezelStyle = .rounded
        cancelButton.target = self
        cancelButton.action = #selector(cancelPressed)
        contentView.addSubview(cancelButton)
    }

    func updateCurrentHotkey(_ display: String) {
        currentHotkeyLabel.stringValue = "Current: \(display)"
    }

    @objc private func startRecording() {
        guard !isRecording else { return }
        
        isRecording = true
        capturedModifiers = []
        capturedKey = nil
        
        recordingView.layer?.borderWidth = 2
        if let label = recordingView.subviews.first as? NSTextField {
            label.stringValue = "Press keys..."
            label.textColor = .controlAccentColor
        }
        
        // Local event monitor to capture key presses
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.captureKeyEvent(event)
            return nil // Consume the event
        }
    }

    private func captureKeyEvent(_ event: NSEvent) {
        guard isRecording else { return }
        
        capturedModifiers = event.modifierFlags.intersection([.control, .option, .shift, .command])
        capturedKey = event.charactersIgnoringModifiers?.uppercased()
        
        let displayString = formatHotkey(modifiers: capturedModifiers, key: capturedKey)
        
        if let label = recordingView.subviews.first as? NSTextField {
            label.stringValue = displayString.isEmpty ? "Press keys..." : displayString
        }
        
        // Enable save if we have both modifiers and a key
        saveButton.isEnabled = !capturedModifiers.isEmpty && capturedKey != nil
        
        stopRecording()
    }

    private func stopRecording() {
        isRecording = false
        recordingView.layer?.borderWidth = 0
        
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
    }

    private func formatHotkey(modifiers: NSEvent.ModifierFlags, key: String?) -> String {
        var parts: [String] = []
        if modifiers.contains(.control) { parts.append("⌃") }
        if modifiers.contains(.option) { parts.append("⌥") }
        if modifiers.contains(.shift) { parts.append("⇧") }
        if modifiers.contains(.command) { parts.append("⌘") }
        if let key = key { parts.append(key) }
        return parts.joined()
    }

    @objc private func savePressed() {
        guard let key = capturedKey, !capturedModifiers.isEmpty else { return }
        delegate?.didUpdateHotkey(modifiers: capturedModifiers, key: key)
        window?.close()
    }

    @objc private func cancelPressed() {
        window?.close()
    }
}

protocol HotkeySettingsDelegate: AnyObject {
    func didUpdateHotkey(modifiers: NSEvent.ModifierFlags, key: String)
}

// MARK: - App Delegate

class AppDelegate: NSObject, NSApplicationDelegate, HotkeySettingsDelegate {

    var monitor: Any?
    var clipboardMonitor: Any?
    var lastFocusedElement: AXUIElement?
    let logWindow = LogWindowController()
    var hotkeySettings: HotkeySettingsController?
    var clipboardHistoryWindow: ClipboardHistoryWindowController?
    var dictionaryManagerWindow: DictionaryManagerWindowController?
    var aiSettingsWindow: NSWindowController?
    var hotkeyManagerWindow: NSWindowController?
    
    // Menu bar
    var statusItem: NSStatusItem!
    var isEnabled: Bool = true {
        didSet {
            updateMenuBarIcon()
            UserDefaults.standard.set(isEnabled, forKey: "isEnabled")
        }
    }
    
    var clipboardManagerEnabled: Bool = true {
        didSet {
            if clipboardManagerEnabled {
                ClipboardManager.shared.startMonitoring()
            } else {
                ClipboardManager.shared.stopMonitoring()
            }
            UserDefaults.standard.set(clipboardManagerEnabled, forKey: "clipboardManagerEnabled")
        }
    }
    
    // Hotkey configuration
    var hotkeyModifiers: NSEvent.ModifierFlags = [.control, .shift]
    var hotkeyKey: String = "T"
    
    // Clipboard history hotkey (Cmd+Shift+V by default)
    var clipboardHotkeyModifiers: NSEvent.ModifierFlags = [.command, .shift]
    var clipboardHotkeyKey: String = "V"
    
    // AI translation hotkey (Cmd+Shift+T by default)
    var aiTranslationHotkeyModifiers: NSEvent.ModifierFlags = [.command, .shift]
    var aiTranslationHotkeyKey: String = "T"
    
    // Replacement method: 0 = auto (try AX, fallback to clipboard), 1 = force AX only, 2 = force clipboard only
    var replacementMethod: Int = 0
    
    // Published for SwiftUI
    static var shared: AppDelegate!
    var onHotkeyChanged: ((String) -> Void)?
    var onModeChanged: ((Int) -> Void)?
    var onEnabledChanged: ((Bool) -> Void)?

    // Dictionaries are managed by DictionaryManager

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        AppDelegate.shared = self
        
        // Start as menu bar app (no dock icon)
        NSApp.setActivationPolicy(.accessory)
        
        setupMenuBar()
        
        // Listen for dictionary changes to update menu bar
        DictionaryManager.shared.onDictionariesChanged = { [weak self] in
            DispatchQueue.main.async {
                self?.setupMenuBar() // Rebuild entire menu to show updated dictionary list
            }
        }
        
        requestAccessibility()
        requestNotificationPermission()
        loadHotkeyPreferences()
        
        // Load enabled state
        if UserDefaults.standard.object(forKey: "isEnabled") != nil {
            isEnabled = UserDefaults.standard.bool(forKey: "isEnabled")
        }
        
        // Load clipboard manager state
        if UserDefaults.standard.object(forKey: "clipboardManagerEnabled") != nil {
            clipboardManagerEnabled = UserDefaults.standard.bool(forKey: "clipboardManagerEnabled")
        } else {
            clipboardManagerEnabled = true // Enabled by default
        }
        
        // Start clipboard monitoring if enabled
        if clipboardManagerEnabled {
            ClipboardManager.shared.startMonitoring()
            log("Clipboard manager started")
        }

        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(activeAppChanged),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )

        monitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event: event)
        }

        log("Event monitor installed")
        log("KeyTranslate is \(isEnabled ? "enabled" : "disabled")")
        
        let methodNames = ["Auto", "AX Only", "Clipboard Only"]
        log("⚙️ Replacement method: \(methodNames[replacementMethod])")
        
        // Notify SwiftUI of initial values
        onHotkeyChanged?(formatHotkeyDisplay())
        onModeChanged?(replacementMethod)
        onEnabledChanged?(isEnabled)
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let monitor = monitor {
            NSEvent.removeMonitor(monitor)
        }
        saveHotkeyPreferences()
    }
    
    // MARK: - Menu Bar
    
    func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateMenuBarIcon()
        
        let menu = NSMenu()
        
        // Status item
        let statusMenuItem = NSMenuItem(title: "KeyTranslate", action: nil, keyEquivalent: "")
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Toggle enabled/disabled
        let toggleItem = NSMenuItem(title: "Enabled", action: #selector(toggleEnabled), keyEquivalent: "")
        toggleItem.state = isEnabled ? .on : .off
        toggleItem.tag = 1000
        menu.addItem(toggleItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Active dictionaries section
        let activeDicts = DictionaryManager.shared.getActive()
        if activeDicts.isEmpty {
            let noDictItem = NSMenuItem(title: "No dictionaries active", action: nil, keyEquivalent: "")
            noDictItem.isEnabled = false
            menu.addItem(noDictItem)
        } else {
            let dictHeaderItem = NSMenuItem(title: "Active Dictionaries:", action: nil, keyEquivalent: "")
            dictHeaderItem.isEnabled = false
            menu.addItem(dictHeaderItem)
            
            for dict in activeDicts {
                let dictItem = NSMenuItem(title: "  ✓ \(dict.name)", action: nil, keyEquivalent: "")
                dictItem.isEnabled = false
                menu.addItem(dictItem)
            }
        }
        
        menu.addItem(NSMenuItem.separator())
        
        // Show main window
        menu.addItem(NSMenuItem(title: "Show Settings", action: #selector(showMainWindow), keyEquivalent: "s"))
        
        // Change hotkey
        menu.addItem(NSMenuItem(title: "Change Hotkey...", action: #selector(changeHotkeyFromMenu), keyEquivalent: "h"))
        
        // View log
        menu.addItem(NSMenuItem(title: "View Activity Log", action: #selector(showLogWindowFromMenu), keyEquivalent: "l"))
        
        // Clipboard history
        menu.addItem(NSMenuItem(title: "Show Clipboard History", action: #selector(showClipboardHistoryFromMenu), keyEquivalent: "v"))
        
        // Dictionary manager
        menu.addItem(NSMenuItem(title: "Manage Dictionaries...", action: #selector(showDictionaryManagerFromMenu), keyEquivalent: "d"))
        
        menu.addItem(NSMenuItem.separator())
        
        // Launch at login
        let launchItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        launchItem.state = isLaunchAtLoginEnabled() ? .on : .off
        launchItem.tag = 2000
        menu.addItem(launchItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Quit
        menu.addItem(NSMenuItem(title: "Quit KeyTranslate", action: #selector(quitApp), keyEquivalent: "q"))
        
        statusItem.menu = menu
    }
    
    func updateMenuBarIcon() {
        if let button = statusItem.button {
            // Get active dictionaries
            let activeDicts = DictionaryManager.shared.getActive()
            
            let displayText: String
            if !isEnabled {
                // Disabled state
                displayText = "⚠️"
            } else if activeDicts.isEmpty {
                // No dictionaries active
                displayText = "—"
            } else if activeDicts.count == 1 {
                // Single dictionary: show abbreviation
                let dict = activeDicts[0]
                let abbrev = abbreviateName(dict.name)
                displayText = "\(abbrev)↔"
            } else {
                // Multiple dictionaries: show count
                displayText = "\(activeDicts.count)↔"
            }
            
            // Use attributed string for better control
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 13, weight: .medium),
                .foregroundColor: NSColor.controlTextColor
            ]
            button.attributedTitle = NSAttributedString(string: displayText, attributes: attrs)
            button.image = nil // Clear any image
        }
    }
    
    private func abbreviateName(_ name: String) -> String {
        let lower = name.lowercased()
        
        // Common abbreviations
        if lower.contains("hebrew") || lower.contains("heb") { return "HEB" }
        if lower.contains("arabic") || lower.contains("ara") { return "ARA" }
        if lower.contains("greek") || lower.contains("grk") { return "GRK" }
        if lower.contains("russian") || lower.contains("rus") { return "RUS" }
        if lower.contains("chinese") || lower.contains("chn") { return "CHN" }
        if lower.contains("japanese") || lower.contains("jpn") { return "JPN" }
        if lower.contains("korean") || lower.contains("kor") { return "KOR" }
        if lower.contains("french") || lower.contains("fra") { return "FRA" }
        if lower.contains("german") || lower.contains("deu") { return "DEU" }
        if lower.contains("spanish") || lower.contains("esp") { return "ESP" }
        if lower.contains("italian") || lower.contains("ita") { return "ITA" }
        
        // Default: first 3 letters uppercase
        let prefix = String(name.prefix(3)).uppercased()
        return prefix
    }
    
    @objc func toggleEnabled() {
        isEnabled.toggle()
        
        if let menu = statusItem.menu,
           let toggleItem = menu.item(withTag: 1000) {
            toggleItem.state = isEnabled ? .on : .off
        }
        
        log("KeyTranslate \(isEnabled ? "enabled" : "disabled")")
        
        // Make sure UI update happens on main thread
        DispatchQueue.main.async {
            self.onEnabledChanged?(self.isEnabled)
        }
    }
    
    @objc func showMainWindow() {
        // Temporarily show in dock to make window visible
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        
        if let window = NSApp.windows.first(where: { $0.title == "" || $0.contentViewController != nil }) {
            window.makeKeyAndOrderFront(nil)
            
            // Set up observer to hide dock icon when window closes
            NotificationCenter.default.addObserver(
                forName: NSWindow.willCloseNotification,
                object: window,
                queue: .main
            ) { _ in
                NSApp.setActivationPolicy(.accessory)
            }
        }
    }
    
    @objc func changeHotkeyFromMenu() {
        changeHotkey()
    }
    
    @objc func showLogWindowFromMenu() {
        showLogWindow()
    }
    
    @objc func showClipboardHistoryFromMenu() {
        showClipboardHistory()
    }
    
    func showClipboardHistory() {
        if clipboardHistoryWindow == nil {
            clipboardHistoryWindow = ClipboardHistoryWindowController()
        }
        clipboardHistoryWindow?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    @objc func showDictionaryManagerFromMenu() {
        showDictionaryManager()
    }
    
    func showDictionaryManager() {
        if dictionaryManagerWindow == nil {
            dictionaryManagerWindow = DictionaryManagerWindowController()
        }
        dictionaryManagerWindow?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    func showAISettings() {
        if aiSettingsWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 500, height: 450),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window.title = "AI Translation Settings"
            window.center()
            
            let viewController = AISettingsViewController()
            window.contentViewController = viewController
            
            aiSettingsWindow = NSWindowController(window: window)
        }
        aiSettingsWindow?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    @objc func quitApp() {
        NSApplication.shared.terminate(nil)
    }
    
    // MARK: - Launch at Login
    
    func isLaunchAtLoginEnabled() -> Bool {
        // Check if app is in login items using SMAppService (macOS 13+)
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        } else {
            // Fallback for older macOS versions - check UserDefaults
            return UserDefaults.standard.bool(forKey: "launchAtLogin")
        }
    }
    
    @objc func toggleLaunchAtLogin() {
        if #available(macOS 13.0, *) {
            let service = SMAppService.mainApp
            
            do {
                if service.status == .enabled {
                    try service.unregister()
                    log("⚙️ Launch at login disabled")
                } else {
                    try service.register()
                    log("⚙️ Launch at login enabled")
                }
                
                // Update menu item
                if let menu = statusItem.menu,
                   let launchItem = menu.item(withTag: 2000) {
                    launchItem.state = service.status == .enabled ? .on : .off
                }
            } catch {
                log("ERROR: Failed to toggle launch at login: \(error.localizedDescription)")
                showNotification(
                    title: "Launch at Login Error",
                    body: "Could not change login item settings."
                )
            }
        } else {
            // Fallback for older macOS - just toggle the setting (won't actually work without helper)
            let current = UserDefaults.standard.bool(forKey: "launchAtLogin")
            UserDefaults.standard.set(!current, forKey: "launchAtLogin")
            
            if let menu = statusItem.menu,
               let launchItem = menu.item(withTag: 2000) {
                launchItem.state = !current ? .on : .off
            }
            
            log("⚙️ Launch at login \(!current ? "enabled" : "disabled") (requires macOS 13+)")
        }
    }

    // MARK: - Logging

    func log(_ message: String) {
        print("[KeyTranslate] \(message)")
        logWindow.log(message)
    }
    
    // Methods callable from SwiftUI
    func showLogWindow() {
        logWindow.showWindow(nil)
    }
    
    func clearLog() {
        logWindow.clearLog()
    }

    // MARK: - Notifications

    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            if granted {
                self.log("Notification permission granted")
            }
        }
    }

    func showNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Hotkey Preferences

    func loadHotkeyPreferences() {
        if let modifierRaw = UserDefaults.standard.object(forKey: "hotkeyModifiers") as? UInt {
            hotkeyModifiers = NSEvent.ModifierFlags(rawValue: modifierRaw)
        }
        if let key = UserDefaults.standard.string(forKey: "hotkeyKey") {
            hotkeyKey = key
        }
        if let method = UserDefaults.standard.object(forKey: "replacementMethod") as? Int {
            replacementMethod = method
        }
    }

    func saveHotkeyPreferences() {
        UserDefaults.standard.set(hotkeyModifiers.rawValue, forKey: "hotkeyModifiers")
        UserDefaults.standard.set(hotkeyKey, forKey: "hotkeyKey")
    }

    func formatHotkeyDisplay() -> String {
        var parts: [String] = []
        if hotkeyModifiers.contains(.control) { parts.append("⌃") }
        if hotkeyModifiers.contains(.option) { parts.append("⌥") }
        if hotkeyModifiers.contains(.shift) { parts.append("⇧") }
        if hotkeyModifiers.contains(.command) { parts.append("⌘") }
        parts.append(hotkeyKey)
        return parts.joined()
    }
    
    func formatClipboardHotkeyDisplay() -> String {
        var parts: [String] = []
        if clipboardHotkeyModifiers.contains(.control) { parts.append("⌃") }
        if clipboardHotkeyModifiers.contains(.option) { parts.append("⌥") }
        if clipboardHotkeyModifiers.contains(.shift) { parts.append("⇧") }
        if clipboardHotkeyModifiers.contains(.command) { parts.append("⌘") }
        parts.append(clipboardHotkeyKey)
        return parts.joined()
    }
    
    @objc func formatAIHotkeyDisplay() -> String {
        var parts: [String] = []
        if aiTranslationHotkeyModifiers.contains(.control) { parts.append("⌃") }
        if aiTranslationHotkeyModifiers.contains(.option) { parts.append("⌥") }
        if aiTranslationHotkeyModifiers.contains(.shift) { parts.append("⇧") }
        if aiTranslationHotkeyModifiers.contains(.command) { parts.append("⌘") }
        parts.append(aiTranslationHotkeyKey)
        return parts.joined()
    }

    // MARK: - Methods for SwiftUI

    func changeHotkey() {
        if hotkeySettings == nil {
            hotkeySettings = HotkeySettingsController()
        }
        hotkeySettings?.delegate = self
        hotkeySettings?.showWindow(nil)
    }
    
    @objc func changeAIHotkey() {
        showHotkeyManager()
    }
    
    func showHotkeyManager() {
        if hotkeyManagerWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 500, height: 400),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window.title = "Hotkey Settings"
            window.center()
            
            let viewController = HotkeyManagerViewController()
            window.contentViewController = viewController
            
            hotkeyManagerWindow = NSWindowController(window: window)
        }
        hotkeyManagerWindow?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    func setReplacementMethod(_ method: Int) {
        replacementMethod = method
        
        let methodNames = ["Auto", "AX Only", "Clipboard Only"]
        let methodName = methodNames[replacementMethod]
        
        log("⚙️ Replacement method: \(methodName)")
        
        UserDefaults.standard.set(replacementMethod, forKey: "replacementMethod")
        onModeChanged?(method)
    }
    
    func toggleEnabledState() {
        toggleEnabled()
    }
    
    func toggleLaunchAtLoginState() {
        toggleLaunchAtLogin()
    }
    
    func getLaunchAtLoginState() -> Bool {
        return isLaunchAtLoginEnabled()
    }

    // MARK: - HotkeySettingsDelegate

    func didUpdateHotkey(modifiers: NSEvent.ModifierFlags, key: String) {
        hotkeyModifiers = modifiers
        hotkeyKey = key
        saveHotkeyPreferences()
        let display = formatHotkeyDisplay()
        log("⚙️ Hotkey updated: \(display)")
        showNotification(title: "Hotkey Updated", body: "New hotkey: \(display)")
        onHotkeyChanged?(display)
    }

    // MARK: - Accessibility

    func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let trusted = AXIsProcessTrustedWithOptions(options as CFDictionary)
        log("Accessibility trusted: \(trusted)")
    }

    func getFocusedElement() -> AXUIElement? {
        guard AXIsProcessTrusted() else {
            return nil
        }

        guard let frontApp = NSWorkspace.shared.frontmostApplication else {
            return nil
        }

        let pid = frontApp.processIdentifier
        let appElement = AXUIElementCreateApplication(pid)
        var element: CFTypeRef?

        let error = AXUIElementCopyAttributeValue(
            appElement,
            kAXFocusedUIElementAttribute as CFString,
            &element
        )

        guard error == .success, let el = element else {
            return nil
        }

        return unsafeBitCast(el, to: AXUIElement.self)
    }

    @objc func activeAppChanged(_ notification: Notification) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.lastFocusedElement = self.getFocusedElement()
        }
    }

    // MARK: - Hotkey Handling

    func handle(event: NSEvent) {
        let modifiers = event.modifierFlags.intersection([.control, .option, .shift, .command])
        let key = event.charactersIgnoringModifiers?.uppercased()
        
        // Check for clipboard history hotkey (Cmd+Shift+V)
        if clipboardManagerEnabled && modifiers == clipboardHotkeyModifiers && key == clipboardHotkeyKey {
            log("CLIPBOARD HOTKEY \(formatClipboardHotkeyDisplay()) pressed")
            showClipboardHistory()
            return
        }
        
        // Check for AI translation hotkey (Cmd+Shift+T)
        if modifiers == aiTranslationHotkeyModifiers && key == aiTranslationHotkeyKey {
            log("AI TRANSLATION HOTKEY pressed")
            handleAITranslation()
            return
        }
        
        // Check if app is enabled for translation
        guard isEnabled else { return }
        
        // Check if the event matches our configured translation hotkey
        let matchesModifiers = modifiers == hotkeyModifiers
        let matchesKey = key == hotkeyKey.uppercased()
        
        guard matchesModifiers && matchesKey else { return }

        log("HOTKEY \(formatHotkeyDisplay()) pressed")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            guard let element = self.getFocusedElement() else {
                self.log("ERROR: No focused element")
                self.showNotification(
                    title: "KeyTranslate Error",
                    body: "Cannot access the focused text field. Try clicking inside the text area first."
                )
                return
            }

            guard let text = self.getSelectedText(from: element) else {
                self.log("ERROR: No text selected")
                self.showNotification(
                    title: "KeyTranslate",
                    body: "No text selected. Please select some text first."
                )
                return
            }

            let translated = self.translate(text)
            self.replaceSelectedText(with: translated, in: element)
            self.log("\"\(text)\" → \"\(translated)\"")
        }
    }

    // MARK: - Translation

    func translate(_ text: String) -> String {
        return DictionaryManager.shared.translate(text)
    }
    
    // MARK: - AI Translation
    
    func handleAITranslation() {
        let useLocalAI = UserDefaults.standard.bool(forKey: "useLocalAI")
        
        // Check if any AI is configured
        if useLocalAI {
            // Check if local server is available
            if !LocalAITranslator.shared.isAvailable() {
                log("ERROR: Local AI server not available")
                showNotification(
                    title: "Local AI Not Available",
                    body: "Please start the Python server: python3 local_translation_server.py"
                )
                return
            }
        } else {
            // Check if Cloud API key is configured
            guard AITranslator.shared.hasAPIKey() else {
                log("ERROR: No Cloud API key configured")
                showNotification(
                    title: "AI Translation",
                    body: "Please configure your Anthropic API key or enable Local AI in settings."
                )
                return
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            guard let element = self.getFocusedElement() else {
                self.log("ERROR: No focused element for AI translation")
                self.showNotification(
                    title: "AI Translation Error",
                    body: "Cannot access the focused text field. Try clicking inside the text area first."
                )
                return
            }
            
            guard let text = self.getSelectedText(from: element), !text.isEmpty else {
                self.log("ERROR: No text selected for AI translation")
                self.showNotification(
                    title: "AI Translation",
                    body: "No text selected. Please select some text first."
                )
                return
            }
            
            let mode = useLocalAI ? "Local AI" : "Cloud AI"
            self.log("🤖 \(mode) translating: \"\(text.prefix(50))...\"")
            
            // Show progress notification
            self.showNotification(
                title: "AI Translation",
                body: "Translating with \(mode)..."
            )
            
            // Choose translator based on setting
            if useLocalAI {
                self.translateWithLocalAI(text: text, element: element)
            } else {
                self.translateWithCloudAI(text: text, element: element)
            }
        }
    }
    
    private func translateWithLocalAI(text: String, element: AXUIElement) {
        LocalAITranslator.shared.translateSmart(text: text) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let translatedText):
                    self.log("✓ Local AI translated: \"\(translatedText.prefix(50))...\"")
                    self.replaceSelectedText(with: translatedText, in: element)
                    self.showNotification(
                        title: "Local AI Translation Complete",
                        body: "Text translated successfully"
                    )
                    
                case .failure(let error):
                    self.log("ERROR: Local AI translation failed: \(error.localizedDescription)")
                    self.showNotification(
                        title: "Local AI Translation Failed",
                        body: error.localizedDescription
                    )
                }
            }
        }
    }
    
    private func translateWithCloudAI(text: String, element: AXUIElement) {
        AITranslator.shared.translateSmart(text: text) { result in
            DispatchQueue.main.async {
                switch result {
                case .success(let translatedText):
                    self.log("✓ Cloud AI translated: \"\(translatedText.prefix(50))...\"")
                    self.replaceSelectedText(with: translatedText, in: element)
                    self.showNotification(
                        title: "Cloud AI Translation Complete",
                        body: "Text translated successfully"
                    )
                    
                case .failure(let error):
                    self.log("ERROR: Cloud AI translation failed: \(error.localizedDescription)")
                    self.showNotification(
                        title: "Cloud AI Translation Failed",
                        body: error.localizedDescription
                    )
                }
            }
        }
    }

    // MARK: - AX Text Operations

    func getSelectedText(from element: AXUIElement) -> String? {
        var selectedText: CFTypeRef?

        guard AXUIElementCopyAttributeValue(
            element,
            kAXSelectedTextAttribute as CFString,
            &selectedText
        ) == .success else {
            return nil
        }

        guard let text = selectedText as? String, !text.isEmpty else {
            return nil
        }

        return text
    }

    func replaceSelectedText(with newText: String, in element: AXUIElement) {
        // Mode 2: Force clipboard method
        if replacementMethod == 2 {
            log("Using clipboard method (forced)")
            pasteViaClipboard(newText)
            return
        }
        
        // Mode 0 (auto) or Mode 1 (AX only): try direct AX replacement first
        let result = AXUIElementSetAttributeValue(
            element,
            kAXSelectedTextAttribute as CFString,
            newText as CFTypeRef
        )

        if result == .success {
            return
        }

        // Mode 1: AX only, show error if it fails
        if replacementMethod == 1 {
            log("ERROR: Direct replacement failed (code \(result.rawValue)), AX Only mode")
            showNotification(
                title: "KeyTranslate Error",
                body: "Direct text replacement failed. Try switching to Clipboard mode."
            )
            return
        }
        
        // Mode 0: Auto fallback to clipboard
        log("Direct replacement failed (code \(result.rawValue)), using clipboard method...")
        pasteViaClipboard(newText)
    }
    
    private func pasteViaClipboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        
        // Simulate Cmd+V
        let source = CGEventSource(stateID: .hidSystemState)
        
        // Key down: Cmd+V
        let keyVDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true) // V key
        keyVDown?.flags = .maskCommand
        
        // Key up: Cmd+V
        let keyVUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false)
        keyVUp?.flags = .maskCommand
        
        let location = CGEventTapLocation.cghidEventTap
        keyVDown?.post(tap: location)
        keyVUp?.post(tap: location)
        
        log("Text pasted via clipboard")
    }
}
