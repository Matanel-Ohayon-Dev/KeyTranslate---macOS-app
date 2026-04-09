import Cocoa

class HotkeyManagerViewController: NSViewController {
    
    // UI Elements
    private var translationHotkeyButton: NSButton!
    private var aiTranslationHotkeyButton: NSButton!
    private var clipboardHotkeyButton: NSButton!
    private var statusLabel: NSTextField!
    
    // Current hotkey being edited
    private var editingHotkey: HotkeyType?
    private var capturedModifiers: NSEvent.ModifierFlags = []
    private var capturedKey: String = ""
    
    // Event monitors
    private var keyDownMonitor: Any?
    private var flagsChangedMonitor: Any?
    
    enum HotkeyType {
        case translation
        case aiTranslation
        case clipboard
    }
    
    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 500, height: 400))
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor(white: 0.14, alpha: 1).cgColor
        
        setupUI()
    }
    
    private func setupUI() {
        // Title
        let titleLabel = NSTextField(labelWithString: "Hotkey Settings")
        titleLabel.frame = NSRect(x: 20, y: 350, width: 460, height: 30)
        titleLabel.font = .systemFont(ofSize: 20, weight: .semibold)
        titleLabel.textColor = .white
        view.addSubview(titleLabel)
        
        // Description
        let descLabel = NSTextField(labelWithString: "Click a hotkey button and press your desired key combination")
        descLabel.frame = NSRect(x: 20, y: 320, width: 460, height: 20)
        descLabel.font = .systemFont(ofSize: 12)
        descLabel.textColor = NSColor(white: 0.7, alpha: 1)
        view.addSubview(descLabel)
        
        // Separator
        let separator1 = NSBox(frame: NSRect(x: 20, y: 305, width: 460, height: 1))
        separator1.boxType = .separator
        view.addSubview(separator1)
        
        // Translation Hotkey
        let translationLabel = NSTextField(labelWithString: "Dictionary Translation:")
        translationLabel.frame = NSRect(x: 20, y: 270, width: 200, height: 20)
        translationLabel.font = .systemFont(ofSize: 14, weight: .medium)
        translationLabel.textColor = .white
        view.addSubview(translationLabel)
        
        translationHotkeyButton = NSButton(frame: NSRect(x: 230, y: 265, width: 250, height: 32))
        translationHotkeyButton.title = getCurrentTranslationHotkey()
        translationHotkeyButton.bezelStyle = .rounded
        translationHotkeyButton.target = self
        translationHotkeyButton.action = #selector(editTranslationHotkey)
        view.addSubview(translationHotkeyButton)
        
        let translationDesc = NSTextField(labelWithString: "Translates using active dictionaries")
        translationDesc.frame = NSRect(x: 230, y: 245, width: 250, height: 16)
        translationDesc.font = .systemFont(ofSize: 10)
        translationDesc.textColor = NSColor(white: 0.5, alpha: 1)
        view.addSubview(translationDesc)
        
        // AI Translation Hotkey
        let aiLabel = NSTextField(labelWithString: "AI Translation:")
        aiLabel.frame = NSRect(x: 20, y: 210, width: 200, height: 20)
        aiLabel.font = .systemFont(ofSize: 14, weight: .medium)
        aiLabel.textColor = .white
        view.addSubview(aiLabel)
        
        aiTranslationHotkeyButton = NSButton(frame: NSRect(x: 230, y: 205, width: 250, height: 32))
        aiTranslationHotkeyButton.title = getCurrentAIHotkey()
        aiTranslationHotkeyButton.bezelStyle = .rounded
        aiTranslationHotkeyButton.target = self
        aiTranslationHotkeyButton.action = #selector(editAIHotkey)
        view.addSubview(aiTranslationHotkeyButton)
        
        let aiDesc = NSTextField(labelWithString: "Translates using AI (Cloud or Local)")
        aiDesc.frame = NSRect(x: 230, y: 185, width: 250, height: 16)
        aiDesc.font = .systemFont(ofSize: 10)
        aiDesc.textColor = NSColor(white: 0.5, alpha: 1)
        view.addSubview(aiDesc)
        
        // Clipboard Hotkey
        let clipboardLabel = NSTextField(labelWithString: "Clipboard History:")
        clipboardLabel.frame = NSRect(x: 20, y: 150, width: 200, height: 20)
        clipboardLabel.font = .systemFont(ofSize: 14, weight: .medium)
        clipboardLabel.textColor = .white
        view.addSubview(clipboardLabel)
        
        clipboardHotkeyButton = NSButton(frame: NSRect(x: 230, y: 145, width: 250, height: 32))
        clipboardHotkeyButton.title = getCurrentClipboardHotkey()
        clipboardHotkeyButton.bezelStyle = .rounded
        clipboardHotkeyButton.target = self
        clipboardHotkeyButton.action = #selector(editClipboardHotkey)
        view.addSubview(clipboardHotkeyButton)
        
        let clipboardDesc = NSTextField(labelWithString: "Shows clipboard history window")
        clipboardDesc.frame = NSRect(x: 230, y: 125, width: 250, height: 16)
        clipboardDesc.font = .systemFont(ofSize: 10)
        clipboardDesc.textColor = NSColor(white: 0.5, alpha: 1)
        view.addSubview(clipboardDesc)
        
        // Status/Instructions
        statusLabel = NSTextField(labelWithString: "")
        statusLabel.frame = NSRect(x: 20, y: 70, width: 460, height: 40)
        statusLabel.font = .systemFont(ofSize: 13)
        statusLabel.textColor = .systemYellow
        statusLabel.alignment = .center
        statusLabel.maximumNumberOfLines = 2
        statusLabel.lineBreakMode = .byWordWrapping
        view.addSubview(statusLabel)
        
        // Separator
        let separator2 = NSBox(frame: NSRect(x: 20, y: 55, width: 460, height: 1))
        separator2.boxType = .separator
        view.addSubview(separator2)
        
        // Bottom buttons
        let resetButton = NSButton(frame: NSRect(x: 20, y: 15, width: 120, height: 32))
        resetButton.title = "Reset to Defaults"
        resetButton.bezelStyle = .rounded
        resetButton.target = self
        resetButton.action = #selector(resetToDefaults)
        view.addSubview(resetButton)
        
        let closeButton = NSButton(frame: NSRect(x: 390, y: 15, width: 90, height: 32))
        closeButton.title = "Done"
        closeButton.bezelStyle = .rounded
        closeButton.target = self
        closeButton.action = #selector(closeWindow)
        closeButton.keyEquivalent = "\r"
        view.addSubview(closeButton)
    }
    
    // MARK: - Get Current Hotkeys
    
    private func getCurrentTranslationHotkey() -> String {
        return AppDelegate.shared?.formatHotkeyDisplay() ?? "⌃⇧T"
    }
    
    private func getCurrentAIHotkey() -> String {
        return AppDelegate.shared?.formatAIHotkeyDisplay() ?? "⌘⇧T"
    }
    
    private func getCurrentClipboardHotkey() -> String {
        return AppDelegate.shared?.formatClipboardHotkeyDisplay() ?? "⌘⇧V"
    }
    
    // MARK: - Edit Actions
    
    @objc private func editTranslationHotkey() {
        startEditingHotkey(.translation, button: translationHotkeyButton)
    }
    
    @objc private func editAIHotkey() {
        startEditingHotkey(.aiTranslation, button: aiTranslationHotkeyButton)
    }
    
    @objc private func editClipboardHotkey() {
        startEditingHotkey(.clipboard, button: clipboardHotkeyButton)
    }
    
    private func startEditingHotkey(_ type: HotkeyType, button: NSButton) {
        // Reset previous editing state
        if let prevType = editingHotkey {
            finishEditingHotkey(prevType, cancelled: true)
        }
        
        editingHotkey = type
        capturedModifiers = []
        capturedKey = ""
        
        // Update UI
        button.title = "Press keys..."
        button.isEnabled = false
        statusLabel.stringValue = "Press your desired key combination (e.g., ⌘⇧T)\nPress Escape to cancel"
        statusLabel.textColor = .systemYellow
        
        // Remove any existing monitors
        removeEventMonitors()
        
        // Start monitoring key down events
        keyDownMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKeyDown(event)
            return nil // Consume the event
        }
        
        // Start monitoring modifier flags
        flagsChangedMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handleFlagsChanged(event)
            return event
        }
    }
    
    private func handleKeyDown(_ event: NSEvent) {
        guard editingHotkey != nil else { return }
        
        // Check for Escape to cancel
        if event.keyCode == 53 { // Escape
            if let type = editingHotkey {
                finishEditingHotkey(type, cancelled: true)
            }
            return
        }
        
        // Capture the key and modifiers at time of key press
        if let key = event.charactersIgnoringModifiers?.uppercased() {
            capturedKey = key
            // Capture modifiers from the key event itself
            capturedModifiers = event.modifierFlags.intersection([.command, .shift, .option, .control])
            
            print("[HotkeyManager] Captured key: \(key), modifiers: \(capturedModifiers)")
            
            // Validate hotkey
            if validateHotkey(modifiers: capturedModifiers, key: capturedKey) {
                if let type = editingHotkey {
                    finishEditingHotkey(type, cancelled: false)
                }
            } else {
                statusLabel.stringValue = "Invalid hotkey. Please include at least one modifier key."
                statusLabel.textColor = .systemRed
                
                // Allow retry - don't finish editing
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                    if self?.editingHotkey != nil {
                        self?.statusLabel.stringValue = "Press your desired key combination\nPress Escape to cancel"
                        self?.statusLabel.textColor = .systemYellow
                    }
                }
            }
        }
    }
    
    private func handleFlagsChanged(_ event: NSEvent) {
        guard editingHotkey != nil else { return }
        
        // Update status to show current modifiers
        let modifiers = event.modifierFlags.intersection([.command, .shift, .option, .control])
        var parts: [String] = []
        if modifiers.contains(.control) { parts.append("⌃") }
        if modifiers.contains(.option) { parts.append("⌥") }
        if modifiers.contains(.shift) { parts.append("⇧") }
        if modifiers.contains(.command) { parts.append("⌘") }
        
        if !parts.isEmpty {
            statusLabel.stringValue = "Modifiers: \(parts.joined()) — Now press a key..."
            statusLabel.textColor = .systemYellow
        }
    }
    
    private func finishEditingHotkey(_ type: HotkeyType, cancelled: Bool) {
        print("[HotkeyManager] Finishing editing - cancelled: \(cancelled)")
        
        // Remove event monitors
        removeEventMonitors()
        
        if cancelled {
            // Restore original hotkey
            switch type {
            case .translation:
                translationHotkeyButton.title = getCurrentTranslationHotkey()
                translationHotkeyButton.isEnabled = true
            case .aiTranslation:
                aiTranslationHotkeyButton.title = getCurrentAIHotkey()
                aiTranslationHotkeyButton.isEnabled = true
            case .clipboard:
                clipboardHotkeyButton.title = getCurrentClipboardHotkey()
                clipboardHotkeyButton.isEnabled = true
            }
            
            statusLabel.stringValue = "Cancelled"
            statusLabel.textColor = .systemOrange
        } else {
            // Save new hotkey
            print("[HotkeyManager] Saving hotkey - modifiers: \(capturedModifiers), key: \(capturedKey)")
            saveHotkey(type: type, modifiers: capturedModifiers, key: capturedKey)
            
            // Update button
            let hotkeyString = formatHotkey(modifiers: capturedModifiers, key: capturedKey)
            print("[HotkeyManager] Formatted hotkey: \(hotkeyString)")
            
            switch type {
            case .translation:
                translationHotkeyButton.title = hotkeyString
                translationHotkeyButton.isEnabled = true
            case .aiTranslation:
                aiTranslationHotkeyButton.title = hotkeyString
                aiTranslationHotkeyButton.isEnabled = true
            case .clipboard:
                clipboardHotkeyButton.title = hotkeyString
                clipboardHotkeyButton.isEnabled = true
            }
            
            statusLabel.stringValue = "✓ Hotkey saved successfully"
            statusLabel.textColor = .systemGreen
        }
        
        editingHotkey = nil
        
        // Clear status after 2 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            self?.statusLabel.stringValue = ""
        }
    }
    
    private func removeEventMonitors() {
        if let monitor = keyDownMonitor {
            NSEvent.removeMonitor(monitor)
            keyDownMonitor = nil
        }
        if let monitor = flagsChangedMonitor {
            NSEvent.removeMonitor(monitor)
            flagsChangedMonitor = nil
        }
    }
    
    private func validateHotkey(modifiers: NSEvent.ModifierFlags, key: String) -> Bool {
        // Must have at least one modifier
        let hasModifier = !modifiers.intersection([.command, .shift, .option, .control]).isEmpty
        // Must have a valid key
        let hasKey = !key.isEmpty && key.count == 1
        
        return hasModifier && hasKey
    }
    
    private func formatHotkey(modifiers: NSEvent.ModifierFlags, key: String) -> String {
        var parts: [String] = []
        if modifiers.contains(.control) { parts.append("⌃") }
        if modifiers.contains(.option) { parts.append("⌥") }
        if modifiers.contains(.shift) { parts.append("⇧") }
        if modifiers.contains(.command) { parts.append("⌘") }
        parts.append(key.uppercased())
        return parts.joined()
    }
    
    private func saveHotkey(type: HotkeyType, modifiers: NSEvent.ModifierFlags, key: String) {
        guard let delegate = AppDelegate.shared else { return }
        
        switch type {
        case .translation:
            delegate.hotkeyModifiers = modifiers
            delegate.hotkeyKey = key
            delegate.onHotkeyChanged?(delegate.formatHotkeyDisplay())
            delegate.log("⚙️ Translation hotkey changed to: \(formatHotkey(modifiers: modifiers, key: key))")
            
        case .aiTranslation:
            delegate.aiTranslationHotkeyModifiers = modifiers
            delegate.aiTranslationHotkeyKey = key
            delegate.log("⚙️ AI Translation hotkey changed to: \(formatHotkey(modifiers: modifiers, key: key))")
            
        case .clipboard:
            delegate.clipboardHotkeyModifiers = modifiers
            delegate.clipboardHotkeyKey = key
            delegate.log("⚙️ Clipboard hotkey changed to: \(formatHotkey(modifiers: modifiers, key: key))")
        }
    }
    
    @objc private func resetToDefaults() {
        let alert = NSAlert()
        alert.messageText = "Reset Hotkeys?"
        alert.informativeText = "This will reset all hotkeys to their default values:\n\nDictionary Translation: ⌃⇧T\nAI Translation: ⌘⇧T\nClipboard History: ⌘⇧V"
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Reset")
        alert.addButton(withTitle: "Cancel")
        
        if alert.runModal() == .alertFirstButtonReturn {
            guard let delegate = AppDelegate.shared else { return }
            
            // Reset to defaults
            delegate.hotkeyModifiers = [.control, .shift]
            delegate.hotkeyKey = "T"
            delegate.aiTranslationHotkeyModifiers = [.command, .shift]
            delegate.aiTranslationHotkeyKey = "T"
            delegate.clipboardHotkeyModifiers = [.command, .shift]
            delegate.clipboardHotkeyKey = "V"
            
            // Update UI
            translationHotkeyButton.title = "⌃⇧T"
            aiTranslationHotkeyButton.title = "⌘⇧T"
            clipboardHotkeyButton.title = "⌘⇧V"
            
            statusLabel.stringValue = "✓ All hotkeys reset to defaults"
            statusLabel.textColor = .systemGreen
            
            delegate.log("⚙️ All hotkeys reset to defaults")
            delegate.onHotkeyChanged?(delegate.formatHotkeyDisplay())
        }
    }
    
    @objc private func closeWindow() {
        removeEventMonitors()
        view.window?.close()
    }
    
    deinit {
        removeEventMonitors()
    }
}
