//  KeyTranslate
//
//  Created by Matanel Ohayon on 16/02/2026.
//


import Cocoa
import UniformTypeIdentifiers
import UserNotifications

// MARK: - Clipboard Item Model

struct ClipboardItem: Codable, Identifiable {
    let id: UUID
    let timestamp: Date
    var isPinned: Bool
    let type: ClipboardItemType
    let textContent: String?
    let imageData: Data?
    let fileURLs: [String]?
    
    enum ClipboardItemType: String, Codable {
        case text
        case image
        case files
    }
    
    var displayText: String {
        switch type {
        case .text:
            return textContent ?? ""
        case .image:
            return "[Image]"
        case .files:
            if let urls = fileURLs {
                return urls.map { URL(fileURLWithPath: $0).lastPathComponent }.joined(separator: ", ")
            }
            return "[Files]"
        }
    }
    
    var preview: String {
        let text = displayText
        if text.count > 100 {
            return String(text.prefix(100)) + "..."
        }
        return text
    }
}

// MARK: - Clipboard Manager

class ClipboardManager: NSObject {
    static let shared = ClipboardManager()
    
    private var clipboardHistory: [ClipboardItem] = []
    private var changeCount: Int = 0
    private var timer: Timer?
    
    private let maxHistoryCount = 100
    private let userDefaultsKey = "clipboardHistory"
    
    var onHistoryUpdated: (() -> Void)?
    
    private override init() {
        super.init()
        loadHistory()
        startMonitoring()
    }
    
    func startMonitoring() {
        changeCount = NSPasteboard.general.changeCount
        
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.checkForClipboardChanges()
        }
    }
    
    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }
    
    private func checkForClipboardChanges() {
        let pasteboard = NSPasteboard.general
        
        guard pasteboard.changeCount != changeCount else { return }
        changeCount = pasteboard.changeCount
        
        addCurrentClipboardItem()
    }
    
    private func addCurrentClipboardItem() {
        let pasteboard = NSPasteboard.general
        
        // Try to get text
        if let text = pasteboard.string(forType: .string), !text.isEmpty {
            // Check if it's a duplicate of the most recent item
            if let last = clipboardHistory.first, last.textContent == text {
                return
            }
            
            let item = ClipboardItem(
                id: UUID(),
                timestamp: Date(),
                isPinned: false,
                type: .text,
                textContent: text,
                imageData: nil,
                fileURLs: nil
            )
            
            addToHistory(item)
            return
        }
        
        // Try to get image
        if let imageData = pasteboard.data(forType: .tiff) {
            let item = ClipboardItem(
                id: UUID(),
                timestamp: Date(),
                isPinned: false,
                type: .image,
                textContent: nil,
                imageData: imageData,
                fileURLs: nil
            )
            
            addToHistory(item)
            return
        }
        
        // Try to get file URLs
        if let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: nil) as? [URL] {
            let filePaths = urls.map { $0.path }
            
            let item = ClipboardItem(
                id: UUID(),
                timestamp: Date(),
                isPinned: false,
                type: .files,
                textContent: nil,
                imageData: nil,
                fileURLs: filePaths
            )
            
            addToHistory(item)
            return
        }
    }
    
    private func addToHistory(_ item: ClipboardItem) {
        clipboardHistory.insert(item, at: 0)
        
        // Remove old unpinned items if over limit
        let unpinnedCount = clipboardHistory.filter { !$0.isPinned }.count
        if unpinnedCount > maxHistoryCount {
            // Remove oldest unpinned item
            if let index = clipboardHistory.lastIndex(where: { !$0.isPinned }) {
                clipboardHistory.remove(at: index)
            }
        }
        
        saveHistory()
        onHistoryUpdated?()
    }
    
    func getHistory(searchText: String = "") -> [ClipboardItem] {
        let filtered = searchText.isEmpty ? clipboardHistory : clipboardHistory.filter { item in
            item.displayText.localizedCaseInsensitiveContains(searchText)
        }
        
        // Sort: pinned items first, then by timestamp
        return filtered.sorted { a, b in
            if a.isPinned != b.isPinned {
                return a.isPinned
            }
            return a.timestamp > b.timestamp
        }
    }
    
    func togglePin(for itemID: UUID) {
        if let index = clipboardHistory.firstIndex(where: { $0.id == itemID }) {
            clipboardHistory[index].isPinned.toggle()
            saveHistory()
            onHistoryUpdated?()
        }
    }
    
    func deleteItem(withID itemID: UUID) {
        clipboardHistory.removeAll { $0.id == itemID }
        saveHistory()
        onHistoryUpdated?()
    }
    
    func clearHistory() {
        clipboardHistory.removeAll { !$0.isPinned }
        saveHistory()
        onHistoryUpdated?()
    }
    
    func pasteItem(_ item: ClipboardItem) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        
        switch item.type {
        case .text:
            if let text = item.textContent {
                pasteboard.setString(text, forType: .string)
            }
        case .image:
            if let imageData = item.imageData {
                pasteboard.setData(imageData, forType: .tiff)
            }
        case .files:
            if let urls = item.fileURLs {
                let fileURLs = urls.compactMap { URL(fileURLWithPath: $0) }
                pasteboard.writeObjects(fileURLs as [NSURL])
            }
        }
        
        // Simulate Cmd+V to paste
        let source = CGEventSource(stateID: .hidSystemState)
        let keyVDown = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: true)
        keyVDown?.flags = .maskCommand
        let keyVUp = CGEvent(keyboardEventSource: source, virtualKey: 0x09, keyDown: false)
        keyVUp?.flags = .maskCommand
        
        keyVDown?.post(tap: .cghidEventTap)
        keyVUp?.post(tap: .cghidEventTap)
    }
    
    // MARK: - Persistence
    
    private func saveHistory() {
        // Only save text items to UserDefaults (images/files would be too large)
        let textItems = clipboardHistory.filter { $0.type == .text }
        
        if let encoded = try? JSONEncoder().encode(textItems) {
            UserDefaults.standard.set(encoded, forKey: userDefaultsKey)
        }
    }
    
    private func loadHistory() {
        if let data = UserDefaults.standard.data(forKey: userDefaultsKey),
           let decoded = try? JSONDecoder().decode([ClipboardItem].self, from: data) {
            clipboardHistory = decoded
        }
    }
}

// MARK: - Clipboard History Window

class ClipboardHistoryWindowController: NSWindowController {
    
    private var tableView: NSTableView!
    private var scrollView: NSScrollView!
    private var searchField: NSSearchField!
    private var clearButton: NSButton!
    private var statusLabel: NSTextField!
    
    private var filteredItems: [ClipboardItem] = []
    
    convenience init() {
        let window = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 500),
            styleMask: [.titled, .closable, .resizable, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        window.title = "Clipboard History"
        window.level = .floating
        window.isFloatingPanel = true
        window.becomesKeyOnlyIfNeeded = true
        window.center()
        window.setFrameAutosaveName("ClipboardHistoryWindow")
        
        self.init(window: window)
        setupUI()
        refreshData()
        
        ClipboardManager.shared.onHistoryUpdated = { [weak self] in
            self?.refreshData()
        }
    }
    
    private func setupUI() {
        guard let contentView = window?.contentView else { return }
        
        contentView.wantsLayer = true
        contentView.layer?.backgroundColor = NSColor(white: 0.12, alpha: 1.0).cgColor
        
        // Search field
        searchField = NSSearchField(frame: NSRect(x: 20, y: 450, width: 460, height: 30))
        searchField.autoresizingMask = [.width, .minYMargin]
        searchField.placeholderString = "Search clipboard history..."
        searchField.target = self
        searchField.action = #selector(searchTextChanged)
        contentView.addSubview(searchField)
        
        // Clear button
        clearButton = NSButton(frame: NSRect(x: 490, y: 450, width: 90, height: 30))
        clearButton.autoresizingMask = [.minXMargin, .minYMargin]
        clearButton.title = "Clear All"
        clearButton.bezelStyle = .rounded
        clearButton.target = self
        clearButton.action = #selector(clearHistory)
        contentView.addSubview(clearButton)
        
        // Status label at bottom
        statusLabel = NSTextField(labelWithString: "Double-click an item to copy to clipboard")
        statusLabel.frame = NSRect(x: 20, y: 5, width: 560, height: 20)
        statusLabel.autoresizingMask = [.width, .maxYMargin]
        statusLabel.font = .systemFont(ofSize: 11)
        statusLabel.textColor = NSColor(white: 0.6, alpha: 1.0)
        statusLabel.alignment = .center
        contentView.addSubview(statusLabel)
        
        // Table view (adjusted for status bar)
        scrollView = NSScrollView(frame: NSRect(x: 0, y: 30, width: 600, height: 410))
        scrollView.autoresizingMask = [.width, .height]
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.borderType = .noBorder
        
        tableView = NSTableView(frame: scrollView.bounds)
        tableView.backgroundColor = NSColor(white: 0.08, alpha: 1.0)
        tableView.rowHeight = 60
        tableView.headerView = nil
        tableView.delegate = self
        tableView.dataSource = self
        tableView.target = self
        tableView.doubleAction = #selector(tableViewDoubleClicked)
        
        // Column
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("content"))
        column.width = 580
        tableView.addTableColumn(column)
        
        scrollView.documentView = tableView
        contentView.addSubview(scrollView)
    }
    
    private func refreshData() {
        DispatchQueue.main.async {
            let searchText = self.searchField?.stringValue ?? ""
            self.filteredItems = ClipboardManager.shared.getHistory(searchText: searchText)
            self.tableView?.reloadData()
        }
    }
    
    @objc private func searchTextChanged() {
        refreshData()
    }
    
    @objc private func clearHistory() {
        let alert = NSAlert()
        alert.messageText = "Clear Clipboard History?"
        alert.informativeText = "This will remove all unpinned items from your clipboard history. Pinned items will be kept."
        alert.addButton(withTitle: "Clear")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .warning
        
        if alert.runModal() == .alertFirstButtonReturn {
            ClipboardManager.shared.clearHistory()
        }
    }
    
    @objc private func tableViewDoubleClicked() {
        let row = tableView.selectedRow
        guard row >= 0, row < filteredItems.count else { return }
        
        let item = filteredItems[row]
        ClipboardManager.shared.pasteItem(item)
        
        // Update status label
        statusLabel.stringValue = "✓ Copied: \(item.preview)"
        statusLabel.textColor = NSColor.systemGreen
        
        // Reset status after 2 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            self.statusLabel.stringValue = "Double-click an item to copy to clipboard"
            self.statusLabel.textColor = NSColor(white: 0.6, alpha: 1.0)
        }
        
        // Visual feedback - flash the row green
        if let cellView = tableView.view(atColumn: 0, row: row, makeIfNecessary: false) {
            let originalColor = cellView.layer?.backgroundColor
            
            // Flash green
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.15
                cellView.layer?.backgroundColor = NSColor.systemGreen.withAlphaComponent(0.3).cgColor
            }, completionHandler: {
                NSAnimationContext.runAnimationGroup({ context in
                    context.duration = 0.3
                    cellView.layer?.backgroundColor = originalColor
                })
            })
        }
        
        // Show macOS notification
        let content = UNMutableNotificationContent()
        content.title = "✓ Copied to Clipboard"
        content.body = item.preview
        content.sound = .default
        
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        
        UNUserNotificationCenter.current().add(request)
    }
}

// MARK: - Table View Delegate & Data Source

extension ClipboardHistoryWindowController: NSTableViewDelegate, NSTableViewDataSource {
    
    func numberOfRows(in tableView: NSTableView) -> Int {
        return filteredItems.count
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let item = filteredItems[row]
        
        let cellView = NSView(frame: NSRect(x: 0, y: 0, width: 580, height: 60))
        cellView.wantsLayer = true
        
        // Background
        let bgColor = row % 2 == 0 ? NSColor(white: 0.1, alpha: 1.0) : NSColor(white: 0.12, alpha: 1.0)
        cellView.layer?.backgroundColor = bgColor.cgColor
        
        // Pin button
        let pinButton = NSButton(frame: NSRect(x: 10, y: 20, width: 30, height: 20))
        pinButton.image = NSImage(systemSymbolName: item.isPinned ? "pin.fill" : "pin", accessibilityDescription: "Pin")
        pinButton.bezelStyle = .shadowlessSquare
        pinButton.isBordered = false
        pinButton.target = self
        pinButton.action = #selector(pinButtonClicked(_:))
        pinButton.tag = row
        cellView.addSubview(pinButton)
        
        // Icon
        let icon = NSTextField(labelWithString: item.type == .text ? "📝" : item.type == .image ? "🖼️" : "📁")
        icon.frame = NSRect(x: 50, y: 20, width: 30, height: 20)
        icon.font = .systemFont(ofSize: 18)
        cellView.addSubview(icon)
        
        // Content text
        let textField = NSTextField(labelWithString: item.preview)
        textField.frame = NSRect(x: 90, y: 22, width: 400, height: 16)
        textField.font = .systemFont(ofSize: 13)
        textField.textColor = .white
        textField.isBordered = false
        textField.isEditable = false
        textField.backgroundColor = .clear
        textField.lineBreakMode = .byTruncatingTail
        cellView.addSubview(textField)
        
        // Timestamp
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        let timeText = formatter.localizedString(for: item.timestamp, relativeTo: Date())
        
        let timeLabel = NSTextField(labelWithString: timeText)
        timeLabel.frame = NSRect(x: 90, y: 5, width: 200, height: 14)
        timeLabel.font = .systemFont(ofSize: 11)
        timeLabel.textColor = NSColor(white: 0.6, alpha: 1.0)
        timeLabel.isBordered = false
        timeLabel.isEditable = false
        timeLabel.backgroundColor = .clear
        cellView.addSubview(timeLabel)
        
        // Delete button
        let deleteButton = NSButton(frame: NSRect(x: 540, y: 20, width: 30, height: 20))
        deleteButton.image = NSImage(systemSymbolName: "trash", accessibilityDescription: "Delete")
        deleteButton.bezelStyle = .shadowlessSquare
        deleteButton.isBordered = false
        deleteButton.target = self
        deleteButton.action = #selector(deleteButtonClicked(_:))
        deleteButton.tag = row
        cellView.addSubview(deleteButton)
        
        return cellView
    }
    
    @objc private func pinButtonClicked(_ sender: NSButton) {
        let row = sender.tag
        guard row >= 0, row < filteredItems.count else { return }
        
        let item = filteredItems[row]
        ClipboardManager.shared.togglePin(for: item.id)
    }
    
    @objc private func deleteButtonClicked(_ sender: NSButton) {
        let row = sender.tag
        guard row >= 0, row < filteredItems.count else { return }
        
        let item = filteredItems[row]
        ClipboardManager.shared.deleteItem(withID: item.id)
    }
}
