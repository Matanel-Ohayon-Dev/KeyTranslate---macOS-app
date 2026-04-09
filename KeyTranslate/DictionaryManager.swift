import Cocoa
import SwiftUI

// MARK: - Dictionary Model

struct TranslationDictionary: Codable, Identifiable {
    var id: UUID
    var name: String
    var description: String
    var isActive: Bool
    var isBuiltIn: Bool
    var entries: [String: String] // key: source char, value: target char
    
    // Derived reverse mapping
    var reverseEntries: [String: String] {
        Dictionary(uniqueKeysWithValues: entries.compactMap { k, v in
            v != k ? (v, k) : nil
        })
    }
    
    init(id: UUID = UUID(), name: String, description: String, isActive: Bool = true, isBuiltIn: Bool = false, entries: [String: String]) {
        self.id = id
        self.name = name
        self.description = description
        self.isActive = isActive
        self.isBuiltIn = isBuiltIn
        self.entries = entries
    }
}

// MARK: - Dictionary Manager

class DictionaryManager {
    static let shared = DictionaryManager()
    
    private var dictionaries: [TranslationDictionary] = []
    private let fileName = "dictionaries.bin"
    
    var onDictionariesChanged: (() -> Void)?
    
    var fileURL: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appFolder = appSupport.appendingPathComponent("KeyTranslate", isDirectory: true)
        try? FileManager.default.createDirectory(at: appFolder, withIntermediateDirectories: true)
        return appFolder.appendingPathComponent(fileName)
    }
    
    private init() {
        load()
        
        // Seed built-in dictionary if no dictionaries exist
        if dictionaries.isEmpty {
            dictionaries.append(TranslationDictionary.hebrewBuiltIn())
            save()
        }
    }
    
    // MARK: - CRUD
    
    func getAll() -> [TranslationDictionary] {
        return dictionaries
    }
    
    func getActive() -> [TranslationDictionary] {
        return dictionaries.filter { $0.isActive }
    }
    
    func add(_ dict: TranslationDictionary) {
        dictionaries.append(dict)
        save()
        onDictionariesChanged?()
    }
    
    func update(_ dict: TranslationDictionary) {
        if let index = dictionaries.firstIndex(where: { $0.id == dict.id }) {
            dictionaries[index] = dict
            save()
            onDictionariesChanged?()
        }
    }
    
    func delete(_ id: UUID) {
        dictionaries.removeAll { $0.id == id && !$0.isBuiltIn }
        save()
        onDictionariesChanged?()
    }
    
    func toggleActive(_ id: UUID) {
        if let index = dictionaries.firstIndex(where: { $0.id == id }) {
            dictionaries[index].isActive.toggle()
            save()
            onDictionariesChanged?()
        }
    }
    
    // MARK: - Translation
    
    func translate(_ text: String) -> String {
        let active = getActive()
        guard !active.isEmpty else { return text }
        
        // Auto-detect direction: check if text contains any target characters
        let isReverse = active.contains { dict in
            text.unicodeScalars.contains { scalar in
                dict.entries.values.contains { val in
                    val.unicodeScalars.contains { $0 == scalar }
                }
            }
        }
        
        return text.map { char in
            let charStr = String(char)
            let lowerStr = charStr.lowercased()
            
            for dict in active {
                let mapping = isReverse ? dict.reverseEntries : dict.entries
                
                if let mapped = mapping[lowerStr] {
                    return char.isUppercase ? mapped.uppercased() : mapped
                }
                if let mapped = mapping[charStr] {
                    return mapped
                }
            }
            return charStr
        }.joined()
    }
    
    // MARK: - Binary File I/O
    
    func save() {
        do {
            let data = try PropertyListEncoder().encode(dictionaries)
            try data.write(to: fileURL, options: .atomic)
            print("[DictionaryManager] Saved \(dictionaries.count) dictionaries to \(fileURL.path)")
        } catch {
            print("[DictionaryManager] ERROR saving: \(error)")
        }
    }
    
    func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            print("[DictionaryManager] No file found, starting fresh")
            return
        }
        
        do {
            let data = try Data(contentsOf: fileURL)
            dictionaries = try PropertyListDecoder().decode([TranslationDictionary].self, from: data)
            print("[DictionaryManager] Loaded \(dictionaries.count) dictionaries")
        } catch {
            print("[DictionaryManager] ERROR loading: \(error)")
        }
    }
    
    // MARK: - Import / Export
    
    func exportDictionary(_ dict: TranslationDictionary) -> URL? {
        let exportURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(dict.name).ktdict")
        
        do {
            let data = try PropertyListEncoder().encode(dict)
            try data.write(to: exportURL)
            return exportURL
        } catch {
            print("[DictionaryManager] ERROR exporting: \(error)")
            return nil
        }
    }
    
    func importDictionary(from url: URL) throws {
        let data = try Data(contentsOf: url)
        var dict = try PropertyListDecoder().decode(TranslationDictionary.self, from: data)
        dict.id = UUID() // Fresh ID on import
        dict.isBuiltIn = false
        dictionaries.append(dict)
        save()
        onDictionariesChanged?()
    }
}

// MARK: - Built-in Dictionaries

extension TranslationDictionary {
    static func hebrewBuiltIn() -> TranslationDictionary {
        TranslationDictionary(
            name: "Hebrew",
            description: "Standard English → Hebrew keyboard layout",
            isActive: true,
            isBuiltIn: true,
            entries: [
                "a": "ש", "b": "נ", "c": "ב", "d": "ג",
                "e": "ק", "f": "כ", "g": "ע", "h": "י",
                "i": "ן", "j": "ח", "k": "ל", "l": "ך",
                "m": "צ", "n": "מ", "o": "ם", "p": "פ",
                "q": "/", "r": "ר", "s": "ד", "t": "א",
                "u": "ו", "v": "ה", "w": "'", "x": "ס",
                "y": "ט", "z": "ז"
            ]
        )
    }
}

// MARK: - Dictionary Manager Window

class DictionaryManagerWindowController: NSWindowController, NSWindowDelegate {
    
    private var tableView: NSTableView!
    private var scrollView: NSScrollView!
    private var addButton: NSButton!
    private var removeButton: NSButton!
    private var editButton: NSButton!
    private var importButton: NSButton!
    private var exportButton: NSButton!
    private var detailLabel: NSTextField!
    
    private var dictionaries: [TranslationDictionary] = []
    private var currentEditor: DictionaryEditorWindowController?
    
    convenience init() {
        let window = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 680, height: 480),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Dictionary Manager"
        window.center()
        window.setFrameAutosaveName("DictionaryManagerWindow")
        
        self.init(window: window)
        setupUI()
        refreshData()
        
        DictionaryManager.shared.onDictionariesChanged = { [weak self] in
            DispatchQueue.main.async { self?.refreshData() }
        }
    }
    
    private func setupUI() {
        guard let contentView = window?.contentView else { return }
        contentView.wantsLayer = true
        contentView.layer?.backgroundColor = NSColor(white: 0.12, alpha: 1.0).cgColor
        
        // Title
        let titleLabel = NSTextField(labelWithString: "Translation Dictionaries")
        titleLabel.frame = NSRect(x: 20, y: 440, width: 400, height: 24)
        titleLabel.autoresizingMask = [.minYMargin]
        titleLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        titleLabel.textColor = .white
        contentView.addSubview(titleLabel)
        
        let subtitleLabel = NSTextField(labelWithString: "Active dictionaries are applied when you use the translation hotkey.")
        subtitleLabel.frame = NSRect(x: 20, y: 420, width: 640, height: 16)
        subtitleLabel.autoresizingMask = [.minYMargin]
        subtitleLabel.font = .systemFont(ofSize: 11)
        subtitleLabel.textColor = NSColor(white: 0.6, alpha: 1.0)
        contentView.addSubview(subtitleLabel)
        
        // Table
        scrollView = NSScrollView(frame: NSRect(x: 20, y: 110, width: 640, height: 300))
        scrollView.autoresizingMask = [.width, .height]
        scrollView.hasVerticalScroller = true
        scrollView.borderType = .bezelBorder
        scrollView.layer?.cornerRadius = 6
        
        tableView = NSTableView()
        tableView.backgroundColor = NSColor(white: 0.1, alpha: 1.0)
        tableView.rowHeight = 52
        tableView.delegate = self
        tableView.dataSource = self
        tableView.target = self
        tableView.action = #selector(tableViewClicked)
        
        let activeCol = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("active"))
        activeCol.title = "Active"
        activeCol.width = 60
        
        let nameCol = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("name"))
        nameCol.title = "Name"
        nameCol.width = 180
        
        let descCol = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("desc"))
        descCol.title = "Description"
        descCol.width = 280
        
        let countCol = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("count"))
        countCol.title = "Entries"
        countCol.width = 70
        
        tableView.addTableColumn(activeCol)
        tableView.addTableColumn(nameCol)
        tableView.addTableColumn(descCol)
        tableView.addTableColumn(countCol)
        
        // Style the header
        if let header = tableView.headerView {
            header.wantsLayer = true
            header.layer?.backgroundColor = NSColor(white: 0.15, alpha: 1.0).cgColor
        }
        
        scrollView.documentView = tableView
        contentView.addSubview(scrollView)
        
        // Detail label
        detailLabel = NSTextField(labelWithString: "Select a dictionary to see details")
        detailLabel.frame = NSRect(x: 20, y: 70, width: 640, height: 32)
        detailLabel.autoresizingMask = [.width, .maxYMargin]
        detailLabel.font = .systemFont(ofSize: 12)
        detailLabel.textColor = NSColor(white: 0.7, alpha: 1.0)
        detailLabel.isBordered = false
        detailLabel.isEditable = false
        detailLabel.backgroundColor = .clear
        detailLabel.lineBreakMode = .byWordWrapping
        contentView.addSubview(detailLabel)
        
        // Bottom buttons
        let buttonY = 20
        
        addButton = NSButton(frame: NSRect(x: 20, y: buttonY, width: 80, height: 32))
        addButton.title = "＋ New"
        addButton.bezelStyle = .rounded
        addButton.target = self
        addButton.action = #selector(addDictionary)
        contentView.addSubview(addButton)
        
        editButton = NSButton(frame: NSRect(x: 110, y: buttonY, width: 70, height: 32))
        editButton.title = "✎ Edit"
        editButton.bezelStyle = .rounded
        editButton.target = self
        editButton.action = #selector(editDictionary)
        editButton.isEnabled = false
        contentView.addSubview(editButton)
        
        removeButton = NSButton(frame: NSRect(x: 190, y: buttonY, width: 90, height: 32))
        removeButton.title = "🗑 Remove"
        removeButton.bezelStyle = .rounded
        removeButton.target = self
        removeButton.action = #selector(removeDictionary)
        removeButton.isEnabled = false
        contentView.addSubview(removeButton)
        
        importButton = NSButton(frame: NSRect(x: 460, y: buttonY, width: 90, height: 32))
        importButton.title = "⬇ Import"
        importButton.bezelStyle = .rounded
        importButton.target = self
        importButton.action = #selector(importDictionary)
        contentView.addSubview(importButton)
        
        exportButton = NSButton(frame: NSRect(x: 560, y: buttonY, width: 90, height: 32))
        exportButton.title = "⬆ Export"
        exportButton.bezelStyle = .rounded
        exportButton.target = self
        exportButton.action = #selector(exportDictionary)
        exportButton.isEnabled = false
        contentView.addSubview(exportButton)
    }
    
    private func refreshData() {
        dictionaries = DictionaryManager.shared.getAll()
        tableView.reloadData()
    }
    
    @objc private func tableViewClicked() {
        let row = tableView.selectedRow
        guard row >= 0, row < dictionaries.count else {
            editButton.isEnabled = false
            removeButton.isEnabled = false
            exportButton.isEnabled = false
            detailLabel.stringValue = "Select a dictionary to see details"
            return
        }
        
        let dict = dictionaries[row]
        editButton.isEnabled = true
        removeButton.isEnabled = !dict.isBuiltIn
        exportButton.isEnabled = true
        
        let entryPreview = dict.entries.prefix(5).map { "\($0.key)→\($0.value)" }.joined(separator: ", ")
        detailLabel.stringValue = "\(dict.entries.count) entries · Sample: \(entryPreview)..."
    }
    
    @objc private func addDictionary() {
        let editor = DictionaryEditorWindowController(dictionary: nil)
        editor.onSave = { [weak self] newDict in
            print("DictionaryManagerWindow: Saving new dictionary")
            DictionaryManager.shared.add(newDict)
            self?.refreshData()
            self?.currentEditor = nil
        }
        editor.window?.delegate = self
        currentEditor = editor // Keep strong reference
        editor.showWindow(nil)
    }
    
    @objc private func editDictionary() {
        let row = tableView.selectedRow
        guard row >= 0, row < dictionaries.count else { return }
        
        let dict = dictionaries[row]
        let editor = DictionaryEditorWindowController(dictionary: dict)
        editor.onSave = { [weak self] updatedDict in
            print("DictionaryManagerWindow: Updating dictionary")
            DictionaryManager.shared.update(updatedDict)
            self?.refreshData()
            self?.currentEditor = nil
        }
        editor.window?.delegate = self
        currentEditor = editor // Keep strong reference
        editor.showWindow(nil)
    }
    
    @objc private func removeDictionary() {
        let row = tableView.selectedRow
        guard row >= 0, row < dictionaries.count else { return }
        
        let dict = dictionaries[row]
        guard !dict.isBuiltIn else { return }
        
        let alert = NSAlert()
        alert.messageText = "Delete \"\(dict.name)\"?"
        alert.informativeText = "This cannot be undone."
        alert.addButton(withTitle: "Delete")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .warning
        
        if alert.runModal() == .alertFirstButtonReturn {
            DictionaryManager.shared.delete(dict.id)
        }
    }
    
    @objc private func importDictionary() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.init(filenameExtension: "ktdict")!]
        panel.allowsMultipleSelection = false
        panel.message = "Select a .ktdict file to import"
        
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try DictionaryManager.shared.importDictionary(from: url)
                
                let alert = NSAlert()
                alert.messageText = "Dictionary Imported"
                alert.informativeText = "The dictionary was imported successfully."
                alert.runModal()
            } catch {
                let alert = NSAlert()
                alert.messageText = "Import Failed"
                alert.informativeText = error.localizedDescription
                alert.alertStyle = .critical
                alert.runModal()
            }
        }
    }
    
    @objc private func exportDictionary() {
        let row = tableView.selectedRow
        guard row >= 0, row < dictionaries.count else { return }
        
        let dict = dictionaries[row]
        
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(dict.name).ktdict"
        panel.message = "Export dictionary as .ktdict file"
        
        if panel.runModal() == .OK, let url = panel.url {
            if let exportURL = DictionaryManager.shared.exportDictionary(dict) {
                do {
                    if FileManager.default.fileExists(atPath: url.path) {
                        try FileManager.default.removeItem(at: url)
                    }
                    try FileManager.default.copyItem(at: exportURL, to: url)
                    
                    let alert = NSAlert()
                    alert.messageText = "Dictionary Exported"
                    alert.informativeText = "Saved to \(url.lastPathComponent)"
                    alert.runModal()
                } catch {
                    let alert = NSAlert()
                    alert.messageText = "Export Failed"
                    alert.informativeText = error.localizedDescription
                    alert.alertStyle = .critical
                    alert.runModal()
                }
            }
        }
    }
}

// MARK: - Table Delegate & Data Source

extension DictionaryManagerWindowController: NSTableViewDelegate, NSTableViewDataSource {
    
    func numberOfRows(in tableView: NSTableView) -> Int {
        return dictionaries.count
    }
    
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let dict = dictionaries[row]
        
        switch tableColumn?.identifier.rawValue {
            
        case "active":
            let container = NSView(frame: NSRect(x: 0, y: 0, width: 60, height: 52))
            let checkbox = NSButton(checkboxWithTitle: "", target: self, action: #selector(toggleActive(_:)))
            checkbox.frame = NSRect(x: 18, y: 16, width: 24, height: 20)
            checkbox.state = dict.isActive ? .on : .off
            checkbox.tag = row
            container.addSubview(checkbox)
            return container
            
        case "name":
            let container = NSView(frame: NSRect(x: 0, y: 0, width: 180, height: 52))
            
            let nameLabel = NSTextField(labelWithString: dict.name)
            nameLabel.frame = NSRect(x: 8, y: 24, width: 164, height: 16)
            nameLabel.font = .systemFont(ofSize: 13, weight: .medium)
            nameLabel.textColor = .white
            container.addSubview(nameLabel)
            
            if dict.isBuiltIn {
                let badge = NSTextField(labelWithString: "built-in")
                badge.frame = NSRect(x: 8, y: 8, width: 60, height: 14)
                badge.font = .systemFont(ofSize: 10)
                badge.textColor = NSColor(white: 0.6, alpha: 1.0)
                container.addSubview(badge)
            }
            
            return container
            
        case "desc":
            let label = NSTextField(labelWithString: dict.description)
            label.font = .systemFont(ofSize: 12)
            label.textColor = NSColor(white: 0.8, alpha: 1.0)
            label.lineBreakMode = .byTruncatingTail
            return label
            
        case "count":
            let label = NSTextField(labelWithString: "\(dict.entries.count)")
            label.font = .monospacedSystemFont(ofSize: 12, weight: .regular)
            label.textColor = NSColor(white: 0.8, alpha: 1.0)
            label.alignment = .center
            return label
            
        default:
            return nil
        }
    }
    
    func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let rowView = NSTableRowView()
        rowView.wantsLayer = true
        rowView.layer?.backgroundColor = (row % 2 == 0
            ? NSColor(white: 0.1, alpha: 1.0)
            : NSColor(white: 0.13, alpha: 1.0)).cgColor
        return rowView
    }
    
    @objc private func toggleActive(_ sender: NSButton) {
        let row = sender.tag
        guard row >= 0, row < dictionaries.count else { return }
        DictionaryManager.shared.toggleActive(dictionaries[row].id)
    }
}


// MARK: - Dictionary Editor (SwiftUI)

// Represents a physical key with its unshifted/shifted labels
struct KeyDef: Hashable {
    let id: String       // unique key identifier used in mappings dict
    let primary: String  // main label (shown large)
    let shifted: String  // shifted label (shown small top-left), empty if same
    let width: CGFloat   // relative width multiplier (1.0 = standard key)

    init(_ id: String, _ primary: String, _ shifted: String = "", width: CGFloat = 1.0) {
        self.id = id
        self.primary = primary
        self.shifted = shifted.isEmpty ? primary.uppercased() == primary ? "" : primary.uppercased()
                       : shifted
        self.width = width
    }
}

let fullKeyboard: [[KeyDef]] = [
    // Row 0: numbers + symbols
    [
        KeyDef("`",  "`", "~"),
        KeyDef("1",  "1", "!"),
        KeyDef("2",  "2", "@"),
        KeyDef("3",  "3", "#"),
        KeyDef("4",  "4", "$"),
        KeyDef("5",  "5", "%"),
        KeyDef("6",  "6", "^"),
        KeyDef("7",  "7", "&"),
        KeyDef("8",  "8", "*"),
        KeyDef("9",  "9", "("),
        KeyDef("0",  "0", ")"),
        KeyDef("-",  "-", "_"),
        KeyDef("=",  "=", "+"),
    ],
    // Row 1: QWERTY
    [
        KeyDef("q","q"), KeyDef("w","w"), KeyDef("e","e"), KeyDef("r","r"),
        KeyDef("t","t"), KeyDef("y","y"), KeyDef("u","u"), KeyDef("i","i"),
        KeyDef("o","o"), KeyDef("p","p"),
        KeyDef("[", "[", "{"),
        KeyDef("]", "]", "}"),
        KeyDef("\\","\\","|"),
    ],
    // Row 2: ASDF
    [
        KeyDef("a","a"), KeyDef("s","s"), KeyDef("d","d"), KeyDef("f","f"),
        KeyDef("g","g"), KeyDef("h","h"), KeyDef("j","j"), KeyDef("k","k"),
        KeyDef("l","l"),
        KeyDef(";", ";", ":"),
        KeyDef("'", "'", "\""),
    ],
    // Row 3: ZXCV
    [
        KeyDef("z","z"), KeyDef("x","x"), KeyDef("c","c"), KeyDef("v","v"),
        KeyDef("b","b"), KeyDef("n","n"), KeyDef("m","m"),
        KeyDef(",", ",", "<"),
        KeyDef(".", ".", ">"),
        KeyDef("/", "/", "?"),
    ],
    // Row 4: Space
    [
        KeyDef("space", "space", "", width: 6.0),
    ]
]

struct DictionaryEditorView: View {
    let editingDictionary: TranslationDictionary?
    let onSave: ((TranslationDictionary) -> Void)?
    let onCancel: (() -> Void)?

    @State private var name: String
    @State private var description: String
    @State private var mappings: [String: String]
    @State private var selectedKey: String? = nil
    @State private var inputValue: String = ""

    init(dictionary: TranslationDictionary?, onSave: ((TranslationDictionary) -> Void)?, onCancel: (() -> Void)?) {
        self.editingDictionary = dictionary
        self.onSave = onSave
        self.onCancel = onCancel
        _name = State(initialValue: dictionary?.name ?? "")
        _description = State(initialValue: dictionary?.description ?? "")
        _mappings = State(initialValue: dictionary?.entries ?? [:])
    }

    var allKeys: [KeyDef] { fullKeyboard.flatMap { $0 } }
    var mappedCount: Int { mappings.filter { !$0.value.isEmpty }.count }
    var totalKeys: Int { allKeys.filter { $0.id != "space" }.count }

    var body: some View {
        VStack(spacing: 0) {

            // Header
            VStack(alignment: .leading, spacing: 10) {
                Text(editingDictionary == nil ? "New Dictionary" : "Edit Dictionary")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)

                HStack(spacing: 16) {
                    HStack(spacing: 6) {
                        Text("Name").font(.system(size: 12)).foregroundColor(.white.opacity(0.6))
                        TextField("e.g. Hebrew, Greek...", text: $name)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 200)
                    }
                    HStack(spacing: 6) {
                        Text("Description").font(.system(size: 12)).foregroundColor(.white.opacity(0.6))
                        TextField("Short description...", text: $description)
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 14)

            Divider().background(Color.white.opacity(0.15))

            // Keyboard
            VStack(spacing: 4) {
                Text("Click a key to select it, then type the target character below")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.6))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                ForEach(Array(fullKeyboard.enumerated()), id: \.offset) { _, row in
                    HStack(spacing: 4) {
                        ForEach(row, id: \.id) { keyDef in
                            KeyCapView(
                                keyDef: keyDef,
                                mapped: mappings[keyDef.id],
                                isSelected: selectedKey == keyDef.id
                            )
                            .onTapGesture {
                                if let prev = selectedKey {
                                    mappings[prev] = inputValue.isEmpty ? nil : inputValue
                                }
                                selectedKey = keyDef.id
                                inputValue = mappings[keyDef.id] ?? ""
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }

                // Legend + counter
                HStack(spacing: 14) {
                    HStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color(red: 0.18, green: 0.42, blue: 0.28))
                            .frame(width: 12, height: 12)
                        Text("mapped").font(.system(size: 10)).foregroundColor(.white.opacity(0.5))
                    }
                    HStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color(white: 0.22))
                            .frame(width: 12, height: 12)
                        Text("unmapped").font(.system(size: 10)).foregroundColor(.white.opacity(0.5))
                    }
                    HStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.blue.opacity(0.75))
                            .frame(width: 12, height: 12)
                        Text("selected").font(.system(size: 10)).foregroundColor(.white.opacity(0.5))
                    }
                    Spacer()
                    Text("\(mappedCount)/\(totalKeys) keys mapped")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.45))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }

            Divider().background(Color.white.opacity(0.15))

            // Input area
            VStack(alignment: .leading, spacing: 8) {
                if let key = selectedKey {
                    let keyDef = allKeys.first(where: { $0.id == key })
                    let displayLabel = keyDef?.primary == "space" ? "Space" : (keyDef?.primary.uppercased() ?? key.uppercased())

                    Text("Mapping for  \"\(displayLabel)\"  →")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white.opacity(0.8))

                    HStack(spacing: 12) {
                        TextField("Type target character(s)...", text: $inputValue)
                            .textFieldStyle(.roundedBorder)
                            .font(.system(size: 18))
                            .frame(width: 260)
                            .onChange(of: inputValue) { newValue in
                                guard let currentKey = selectedKey else { return }
                                if newValue.isEmpty {
                                    mappings.removeValue(forKey: currentKey)
                                } else {
                                    mappings[currentKey] = newValue
                                }
                            }
                            .onSubmit {
                                guard let currentKey = selectedKey else { return }
                                mappings[currentKey] = inputValue.isEmpty ? nil : inputValue
                            }

                        Button("Clear Key") {
                            guard let currentKey = selectedKey else { return }
                            mappings.removeValue(forKey: currentKey)
                            inputValue = ""
                        }
                        .buttonStyle(.bordered)

                        Spacer()

                        if !inputValue.isEmpty {
                            HStack(spacing: 4) {
                                Text(displayLabel)
                                    .font(.system(size: 18, weight: .light))
                                    .foregroundColor(.white.opacity(0.6))
                                Image(systemName: "arrow.right")
                                    .foregroundColor(.white.opacity(0.4))
                                    .font(.system(size: 14))
                                Text(inputValue)
                                    .font(.system(size: 24, weight: .medium))
                                    .foregroundColor(.green)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.08))
                            .cornerRadius(8)
                        }
                    }
                } else {
                    Text("← Select a key above to map it")
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.4))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .frame(height: 80)

            Divider().background(Color.white.opacity(0.15))

            // Bottom bar
            HStack {
                Button("Clear All") {
                    mappings.removeAll()
                    inputValue = ""
                    selectedKey = nil
                }
                .buttonStyle(.bordered)
                .foregroundColor(.red)

                Spacer()

                Button("Cancel") {
                    if let cancel = onCancel {
                        print("Calling onCancel")
                        cancel()
                        print("onCancel completed")
                    } else {
                        print("ERROR: onCancel is nil!")
                    }
                }
                .buttonStyle(.bordered)

                Button("Save") {
                    print("Save button action - name: '\(name)'")
                    if name.trimmingCharacters(in: .whitespaces).isEmpty {
                        print("Name is empty, not saving")
                        return
                    }
                    if let save = onSave {
                        print("Calling saveDict")
                        saveDict()
                    } else {
                        print("ERROR: onSave is nil!")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
        .background(Color(NSColor(white: 0.14, alpha: 1)))
        .frame(width: 780)
    }

    private func saveDict() {
        print("saveDict() executing")
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            print("Name validation failed")
            return
        }
        var finalMappings = mappings
        if let key = selectedKey {
            if inputValue.isEmpty { finalMappings.removeValue(forKey: key) }
            else { finalMappings[key] = inputValue }
        }
        let dict = TranslationDictionary(
            id: editingDictionary?.id ?? UUID(),
            name: name,
            description: description,
            isActive: editingDictionary?.isActive ?? true,
            isBuiltIn: editingDictionary?.isBuiltIn ?? false,
            entries: finalMappings
        )
        print("Created dict with \(finalMappings.count) entries, calling onSave")
        if let save = onSave {
            save(dict)
            print("onSave completed")
        } else {
            print("ERROR: onSave is nil in saveDict!")
        }
    }
}

// MARK: - Key Cap View

struct KeyCapView: View {
    let keyDef: KeyDef
    let mapped: String?
    let isSelected: Bool

    private var isMapped: Bool { !(mapped?.isEmpty ?? true) }
    private var isSpace: Bool { keyDef.id == "space" }

    var bgColor: Color {
        if isSelected { return Color.blue.opacity(0.75) }
        if isMapped   { return Color(red: 0.18, green: 0.42, blue: 0.28) }
        return Color(white: 0.22)
    }
    var borderColor: Color {
        if isSelected { return Color.blue }
        if isMapped   { return Color(red: 0.3, green: 0.6, blue: 0.4) }
        return Color(white: 0.32)
    }

    // Standard key width
    static let baseW: CGFloat = 46
    static let keyH: CGFloat  = 46
    static let spacing: CGFloat = 4

    var keyWidth: CGFloat {
        KeyCapView.baseW * keyDef.width + KeyCapView.spacing * (keyDef.width - 1)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 7)
                .fill(bgColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(borderColor, lineWidth: isSelected ? 2 : 1)
                )

            if isSpace {
                // Space bar: show mapped char centered or label
                VStack(spacing: 0) {
                    if let m = mapped, !m.isEmpty {
                        Text(m)
                            .font(.system(size: 16))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        Text("space")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.3))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    // Shifted symbol — top left small
                    if !keyDef.shifted.isEmpty {
                        Text(keyDef.shifted)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(isSelected ? .white.opacity(0.7) : .white.opacity(0.35))
                            .frame(width: keyWidth - 8, alignment: .trailing)
                            .padding(.top, 4)
                            .padding(.horizontal, 4)
                    }

                    Spacer()

                    // Mapped char or primary key — center/bottom
                    HStack {
                        Spacer()
                        VStack(spacing: 1) {
                            if let m = mapped, !m.isEmpty {
                                Text(m)
                                    .font(.system(size: 17))
                                    .foregroundColor(.white)
                            }
                            Text(keyDef.primary)
                                .font(.system(size: isMapped ? 9 : 15, weight: isMapped ? .regular : .medium))
                                .foregroundColor(isMapped
                                    ? (isSelected ? .white.opacity(0.6) : .white.opacity(0.3))
                                    : (isSelected ? .white : .white.opacity(0.85)))
                        }
                        Spacer()
                    }
                    .padding(.bottom, 5)
                }
            }
        }
        .frame(width: keyWidth, height: KeyCapView.keyH)
        .contentShape(Rectangle())
        .scaleEffect(isSelected ? 1.06 : 1.0)
        .animation(.easeOut(duration: 0.1), value: isSelected)
        .cursor(.pointingHand)
    }
}


// Pointer cursor extension
extension View {
    func cursor(_ cursor: NSCursor) -> some View {
        self.onHover { inside in
            if inside { cursor.push() } else { NSCursor.pop() }
        }
    }
}

// MARK: - NSWindowController wrapper

class DictionaryEditorWindowController: NSWindowController {

    var onSave: ((TranslationDictionary) -> Void)?
    private var hostingView: NSHostingView<DictionaryEditorView>?

    convenience init(dictionary: TranslationDictionary?) {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 780, height: 620),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = dictionary == nil ? "New Dictionary" : "Edit Dictionary"
        window.center()
        window.isMovableByWindowBackground = true

        self.init(window: window)
        buildView(dictionary: dictionary)
    }

    private func buildView(dictionary: TranslationDictionary?) {
        print("DictionaryEditorWindowController: buildView called")
        let view = DictionaryEditorView(
            dictionary: dictionary,
            onSave: { [weak self] dict in
                print("DictionaryEditorWindowController: onSave closure called with \(dict.entries.count) entries")
                self?.onSave?(dict)
                print("DictionaryEditorWindowController: Closing window")
                self?.window?.close()
            },
            onCancel: { [weak self] in
                print("DictionaryEditorWindowController: onCancel closure called")
                self?.window?.close()
            }
        )
        print("DictionaryEditorWindowController: View created, setting up hosting")
        let hosting = NSHostingView(rootView: view)
        hosting.frame = window?.contentView?.bounds ?? .zero
        hosting.autoresizingMask = [.width, .height]
        window?.contentView = hosting
        hostingView = hosting
        print("DictionaryEditorWindowController: Hosting view configured")
    }
}
