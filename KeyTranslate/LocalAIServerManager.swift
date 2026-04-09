import Foundation
import Cocoa

// MARK: - Local AI Server Manager

class LocalAIServerManager {
    static let shared = LocalAIServerManager()
    
    private var serverProcess: Process?
    private var isServerRunning = false
    
    var onServerStatusChanged: ((Bool) -> Void)?
    
    private init() {}
    
    // MARK: - Server Control
    
    func startServer() {
        guard !isServerRunning else {
            print("[LocalAIServer] Server already running")
            return
        }
        
        print("[LocalAIServer] Starting embedded Python server...")
        
        // Find Python 3
        guard let pythonPath = findPython3() else {
            print("[LocalAIServer] ERROR: Python 3 not found")
            showErrorAlert(message: "Python 3 not found. Please install Python 3 to use Local AI.")
            return
        }
        
        // Find the server script
        guard let scriptPath = findServerScript() else {
            print("[LocalAIServer] ERROR: Server script not found")
            showErrorAlert(message: "Local AI server script not found in app bundle.")
            return
        }
        
        // Create process
        let process = Process()
        process.executableURL = URL(fileURLWithPath: pythonPath)
        process.arguments = [scriptPath]
        
        // Capture output
        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe
        
        // Log output
        outputPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if let output = String(data: data, encoding: .utf8), !output.isEmpty {
                print("[LocalAIServer] \(output.trimmingCharacters(in: .whitespacesAndNewlines))")
            }
        }
        
        errorPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            if let output = String(data: data, encoding: .utf8), !output.isEmpty {
                print("[LocalAIServer] ERROR: \(output.trimmingCharacters(in: .whitespacesAndNewlines))")
            }
        }
        
        // Handle termination
        process.terminationHandler = { [weak self] process in
            print("[LocalAIServer] Server stopped with exit code: \(process.terminationStatus)")
            self?.isServerRunning = false
            self?.onServerStatusChanged?(false)
        }
        
        // Start server
        do {
            try process.run()
            serverProcess = process
            isServerRunning = true
            print("[LocalAIServer] ✓ Server started successfully")
            
            // Wait a moment for server to initialize, then notify
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                self?.onServerStatusChanged?(true)
            }
        } catch {
            print("[LocalAIServer] ERROR: Failed to start server: \(error)")
            showErrorAlert(message: "Failed to start Local AI server: \(error.localizedDescription)")
        }
    }
    
    func stopServer() {
        guard isServerRunning, let process = serverProcess else {
            print("[LocalAIServer] No server to stop")
            return
        }
        
        print("[LocalAIServer] Stopping server...")
        process.terminate()
        
        // Force kill if not terminated after 3 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak process] in
            if process?.isRunning == true {
                print("[LocalAIServer] Force killing server")
                process?.interrupt()
            }
        }
        
        serverProcess = nil
        isServerRunning = false
        onServerStatusChanged?(false)
    }
    
    func restartServer() {
        print("[LocalAIServer] Restarting server...")
        stopServer()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.startServer()
        }
    }
    
    func isRunning() -> Bool {
        return isServerRunning
    }
    
    // MARK: - Helper Methods
    
    private func findPython3() -> String? {
        let possiblePaths = [
            "/usr/local/bin/python3",
            "/opt/homebrew/bin/python3",
            "/usr/bin/python3",
            "/Library/Frameworks/Python.framework/Versions/Current/bin/python3"
        ]
        
        for path in possiblePaths {
            if FileManager.default.fileExists(atPath: path) {
                print("[LocalAIServer] Found Python at: \(path)")
                return path
            }
        }
        
        // Try using 'which' command
        let task = Process()
        task.launchPath = "/usr/bin/which"
        task.arguments = ["python3"]
        
        let pipe = Pipe()
        task.standardOutput = pipe
        
        do {
            try task.run()
            task.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let path = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
               !path.isEmpty {
                print("[LocalAIServer] Found Python via which: \(path)")
                return path
            }
        } catch {
            print("[LocalAIServer] Failed to find Python via which: \(error)")
        }
        
        return nil
    }
    
    private func findServerScript() -> String? {
        // First, check if server is in the app bundle Resources
        if let bundlePath = Bundle.main.resourcePath {
            let scriptPath = "\(bundlePath)/local_translation_server.py"
            if FileManager.default.fileExists(atPath: scriptPath) {
                print("[LocalAIServer] Found server script in bundle: \(scriptPath)")
                return scriptPath
            }
        }
        
        // Fallback: Check in app's parent directory (for development)
        if let appPath = Bundle.main.bundlePath as NSString? {
            let parentDir = appPath.deletingLastPathComponent
            let scriptPath = "\(parentDir)/local_translation_server.py"
            if FileManager.default.fileExists(atPath: scriptPath) {
                print("[LocalAIServer] Found server script in parent dir: \(scriptPath)")
                return scriptPath
            }
        }
        
        // Another fallback: Check in user's Documents
        if let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let scriptPath = documentsPath.appendingPathComponent("KeyTranslate/local_translation_server.py").path
            if FileManager.default.fileExists(atPath: scriptPath) {
                print("[LocalAIServer] Found server script in Documents: \(scriptPath)")
                return scriptPath
            }
        }
        
        print("[LocalAIServer] Server script not found")
        return nil
    }
    
    private func showErrorAlert(message: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "Local AI Server Error"
            alert.informativeText = message
            alert.alertStyle = .warning
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
    }
    
    // MARK: - Install Server Script
    
    func installServerScript() -> Bool {
        guard let bundlePath = Bundle.main.resourcePath else {
            return false
        }
        
        let sourcePath = "\(bundlePath)/local_translation_server.py"
        
        // Check if already in bundle
        if FileManager.default.fileExists(atPath: sourcePath) {
            print("[LocalAIServer] Server script already in bundle")
            return true
        }
        
        return false
    }
}
