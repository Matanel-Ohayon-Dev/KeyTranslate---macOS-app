import Cocoa

class AISettingsViewController: NSViewController {
    
    private var apiKeyField: NSSecureTextField!
    private var statusLabel: NSTextField!
    private var saveButton: NSButton!
    private var testButton: NSButton!
    private var hotkeyLabel: NSTextField!
    private var useLocalAICheckbox: NSButton!
    private var localAIStatusLabel: NSTextField!
    private var testLocalButton: NSButton!
    private var startServerButton: NSButton!
    private var stopServerButton: NSButton!
    
    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 500, height: 450))
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor(white: 0.14, alpha: 1).cgColor
        
        setupUI()
    }
    
    private func setupUI() {
        // Title
        let titleLabel = NSTextField(labelWithString: "AI Translation Settings")
        titleLabel.frame = NSRect(x: 20, y: 430, width: 460, height: 30)
        titleLabel.font = .systemFont(ofSize: 20, weight: .semibold)
        titleLabel.textColor = .white
        view.addSubview(titleLabel)
        
        // Description
        let descLabel = NSTextField(labelWithString: "Choose between cloud-based Claude API or local offline translation")
        descLabel.frame = NSRect(x: 20, y: 400, width: 460, height: 20)
        descLabel.font = .systemFont(ofSize: 12)
        descLabel.textColor = NSColor(white: 0.7, alpha: 1)
        view.addSubview(descLabel)
        
        // Separator
        let separator1 = NSBox(frame: NSRect(x: 20, y: 385, width: 460, height: 1))
        separator1.boxType = .separator
        view.addSubview(separator1)
        
        // === LOCAL AI SECTION ===
        let localAITitle = NSTextField(labelWithString: "🖥️ Local AI (Offline)")
        localAITitle.frame = NSRect(x: 20, y: 355, width: 200, height: 20)
        localAITitle.font = .systemFont(ofSize: 14, weight: .semibold)
        localAITitle.textColor = .white
        view.addSubview(localAITitle)
        
        useLocalAICheckbox = NSButton(checkboxWithTitle: "Use Local AI Server", target: self, action: #selector(localAIToggled))
        useLocalAICheckbox.frame = NSRect(x: 20, y: 330, width: 200, height: 20)
        useLocalAICheckbox.state = UserDefaults.standard.bool(forKey: "useLocalAI") ? .on : .off
        view.addSubview(useLocalAICheckbox)
        
        localAIStatusLabel = NSTextField(labelWithString: "Checking server status...")
        localAIStatusLabel.frame = NSRect(x: 20, y: 305, width: 460, height: 20)
        localAIStatusLabel.font = .systemFont(ofSize: 12)
        localAIStatusLabel.textColor = NSColor(white: 0.6, alpha: 1)
        view.addSubview(localAIStatusLabel)
        
        // Server control buttons
        let buttonY = 277
        startServerButton = NSButton(frame: NSRect(x: 20, y: buttonY, width: 110, height: 24))
        startServerButton.title = "▶ Start Server"
        startServerButton.bezelStyle = .rounded
        startServerButton.font = .systemFont(ofSize: 11)
        startServerButton.target = self
        startServerButton.action = #selector(startServer)
        view.addSubview(startServerButton)
        
        stopServerButton = NSButton(frame: NSRect(x: 140, y: buttonY, width: 110, height: 24))
        stopServerButton.title = "⏹ Stop Server"
        stopServerButton.bezelStyle = .rounded
        stopServerButton.font = .systemFont(ofSize: 11)
        stopServerButton.target = self
        stopServerButton.action = #selector(stopServer)
        view.addSubview(stopServerButton)
        
        testLocalButton = NSButton(frame: NSRect(x: 260, y: buttonY, width: 110, height: 24))
        testLocalButton.title = "Test Local"
        testLocalButton.bezelStyle = .rounded
        testLocalButton.font = .systemFont(ofSize: 11)
        testLocalButton.target = self
        testLocalButton.action = #selector(testLocalAI)
        view.addSubview(testLocalButton)
        
        let localAINote = NSTextField(labelWithString: "Server runs automatically in background")
        localAINote.frame = NSRect(x: 20, y: 254, width: 460, height: 16)
        localAINote.font = .systemFont(ofSize: 10)
        localAINote.textColor = NSColor(white: 0.5, alpha: 1)
        view.addSubview(localAINote)
        
        // Separator
        let separator2 = NSBox(frame: NSRect(x: 20, y: 239, width: 460, height: 1))
        separator2.boxType = .separator
        view.addSubview(separator2)
        
        // === CLOUD API SECTION ===
        let cloudAPITitle = NSTextField(labelWithString: "☁️ Cloud API (Anthropic Claude)")
        cloudAPITitle.frame = NSRect(x: 20, y: 209, width: 300, height: 20)
        cloudAPITitle.font = .systemFont(ofSize: 14, weight: .semibold)
        cloudAPITitle.textColor = .white
        view.addSubview(cloudAPITitle)
        
        // API Key label
        let apiKeyLabel = NSTextField(labelWithString: "API Key:")
        apiKeyLabel.frame = NSRect(x: 20, y: 179, width: 80, height: 20)
        apiKeyLabel.font = .systemFont(ofSize: 13)
        apiKeyLabel.textColor = .white
        view.addSubview(apiKeyLabel)
        
        // API Key field
        apiKeyField = NSSecureTextField(frame: NSRect(x: 110, y: 176, width: 370, height: 24))
        apiKeyField.placeholderString = "sk-ant-..."
        if let existingKey = UserDefaults.standard.string(forKey: "anthropicAPIKey") {
            apiKeyField.stringValue = existingKey
        }
        view.addSubview(apiKeyField)
        
        // Get API key link
        let getLinkLabel = NSTextField(labelWithString: "Get your API key from: console.anthropic.com")
        getLinkLabel.frame = NSRect(x: 110, y: 154, width: 370, height: 16)
        getLinkLabel.font = .systemFont(ofSize: 11)
        getLinkLabel.textColor = NSColor(white: 0.6, alpha: 1)
        view.addSubview(getLinkLabel)
        
        // Status label
        statusLabel = NSTextField(labelWithString: "")
        statusLabel.frame = NSRect(x: 20, y: 110, width: 460, height: 30)
        statusLabel.font = .systemFont(ofSize: 12)
        statusLabel.textColor = .white
        statusLabel.alignment = .center
        statusLabel.maximumNumberOfLines = 2
        statusLabel.lineBreakMode = .byWordWrapping
        view.addSubview(statusLabel)
        
        // Buttons
        saveButton = NSButton(frame: NSRect(x: 390, y: 60, width: 90, height: 32))
        saveButton.title = "Save"
        saveButton.bezelStyle = .rounded
        saveButton.target = self
        saveButton.action = #selector(saveAPIKey)
        saveButton.keyEquivalent = "\r"
        view.addSubview(saveButton)
        
        testButton = NSButton(frame: NSRect(x: 290, y: 60, width: 90, height: 32))
        testButton.title = "Test Cloud"
        testButton.bezelStyle = .rounded
        testButton.target = self
        testButton.action = #selector(testAPIKey)
        view.addSubview(testButton)
        
        let clearButton = NSButton(frame: NSRect(x: 190, y: 60, width: 90, height: 32))
        clearButton.title = "Clear"
        clearButton.bezelStyle = .rounded
        clearButton.target = self
        clearButton.action = #selector(clearAPIKey)
        view.addSubview(clearButton)
        
        // Initial status update
        updateStatus()
        checkLocalAIStatus()
        updateServerButtons()
        
        // Listen for server status changes
        LocalAIServerManager.shared.onServerStatusChanged = { [weak self] isRunning in
            DispatchQueue.main.async {
                self?.updateServerButtons()
                self?.checkLocalAIStatus()
            }
        }
    }
    
    @objc private func startServer() {
        LocalAIServerManager.shared.startServer()
        localAIStatusLabel.stringValue = "Starting server..."
        localAIStatusLabel.textColor = .systemYellow
    }
    
    @objc private func stopServer() {
        LocalAIServerManager.shared.stopServer()
        localAIStatusLabel.stringValue = "Server stopped"
        localAIStatusLabel.textColor = .systemOrange
        updateServerButtons()
    }
    
    private func updateServerButtons() {
        let isRunning = LocalAIServerManager.shared.isRunning()
        startServerButton.isEnabled = !isRunning
        stopServerButton.isEnabled = isRunning
    }
    
    @objc private func localAIToggled() {
        let useLocal = useLocalAICheckbox.state == .on
        UserDefaults.standard.set(useLocal, forKey: "useLocalAI")
        
        if useLocal {
            statusLabel.stringValue = "✓ Using Local AI Server"
            statusLabel.textColor = .systemGreen
        } else {
            updateStatus()
        }
        
        AppDelegate.shared?.log("⚙️ AI mode changed to: \(useLocal ? "Local" : "Cloud")")
    }
    
    @objc private func testLocalAI() {
        localAIStatusLabel.stringValue = "Testing local server..."
        localAIStatusLabel.textColor = .white
        testLocalButton.isEnabled = false
        
        LocalAITranslator.shared.checkServerHealth { [weak self] isAvailable in
            DispatchQueue.main.async {
                self?.testLocalButton.isEnabled = true
                
                if isAvailable {
                    // Test with actual translation
                    LocalAITranslator.shared.translateSmart(text: "Hello") { result in
                        DispatchQueue.main.async {
                            switch result {
                            case .success(let translated):
                                self?.localAIStatusLabel.stringValue = "✓ Server is running! Test: Hello → \(translated)"
                                self?.localAIStatusLabel.textColor = .systemGreen
                                AppDelegate.shared?.log("✓ Local AI test successful")
                                
                            case .failure(let error):
                                self?.localAIStatusLabel.stringValue = "✗ Server error: \(error.localizedDescription)"
                                self?.localAIStatusLabel.textColor = .systemRed
                                AppDelegate.shared?.log("ERROR: Local AI test failed: \(error)")
                            }
                        }
                    }
                } else {
                    self?.localAIStatusLabel.stringValue = "✗ Server not running. Start with: python3 local_translation_server.py"
                    self?.localAIStatusLabel.textColor = .systemRed
                    AppDelegate.shared?.log("ERROR: Local AI server not available")
                }
            }
        }
    }
    
    private func checkLocalAIStatus() {
        LocalAITranslator.shared.checkServerHealth { [weak self] isAvailable in
            DispatchQueue.main.async {
                if isAvailable {
                    self?.localAIStatusLabel.stringValue = "✓ Server is running on port 5000"
                    self?.localAIStatusLabel.textColor = .systemGreen
                } else {
                    self?.localAIStatusLabel.stringValue = "⚠️ Server not detected. Start with: python3 local_translation_server.py"
                    self?.localAIStatusLabel.textColor = .systemOrange
                }
            }
        }
    }
    
    @objc private func saveAPIKey() {
        let key = apiKeyField.stringValue.trimmingCharacters(in: .whitespaces)
        
        guard !key.isEmpty else {
            statusLabel.stringValue = "⚠️ Please enter an API key"
            statusLabel.textColor = .systemOrange
            return
        }
        
        AITranslator.shared.setAPIKey(key)
        statusLabel.stringValue = "✓ API key saved successfully"
        statusLabel.textColor = .systemGreen
        
        AppDelegate.shared?.log("⚙️ Cloud AI API key configured")
    }
    
    @objc private func testAPIKey() {
        let key = apiKeyField.stringValue.trimmingCharacters(in: .whitespaces)
        
        guard !key.isEmpty else {
            statusLabel.stringValue = "⚠️ Please enter an API key first"
            statusLabel.textColor = .systemOrange
            return
        }
        
        AITranslator.shared.setAPIKey(key)
        
        statusLabel.stringValue = "Testing Cloud API key..."
        statusLabel.textColor = .white
        testButton.isEnabled = false
        saveButton.isEnabled = false
        
        AITranslator.shared.translateSmart(text: "Hello") { [weak self] result in
            DispatchQueue.main.async {
                self?.testButton.isEnabled = true
                self?.saveButton.isEnabled = true
                
                switch result {
                case .success:
                    self?.statusLabel.stringValue = "✓ Cloud API key is valid and working!"
                    self?.statusLabel.textColor = .systemGreen
                    AppDelegate.shared?.log("✓ Cloud AI API test successful")
                    
                case .failure(let error):
                    self?.statusLabel.stringValue = "✗ Test failed: \(error.localizedDescription)"
                    self?.statusLabel.textColor = .systemRed
                    AppDelegate.shared?.log("ERROR: Cloud AI API test failed: \(error.localizedDescription)")
                }
            }
        }
    }
    
    @objc private func clearAPIKey() {
        apiKeyField.stringValue = ""
        AITranslator.shared.clearAPIKey()
        statusLabel.stringValue = "API key cleared"
        statusLabel.textColor = .systemOrange
        AppDelegate.shared?.log("⚙️ Cloud AI API key cleared")
    }
    
    private func updateStatus() {
        if UserDefaults.standard.bool(forKey: "useLocalAI") {
            statusLabel.stringValue = "✓ Using Local AI Server"
            statusLabel.textColor = .systemGreen
        } else if AITranslator.shared.hasAPIKey() {
            statusLabel.stringValue = "✓ Using Cloud API (Anthropic Claude)"
            statusLabel.textColor = .systemGreen
        } else {
            statusLabel.stringValue = "No AI configured. Choose Local AI or add Cloud API key."
            statusLabel.textColor = NSColor(white: 0.6, alpha: 1)
        }
    }
}
