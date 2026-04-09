# KeyTranslate

<div align="center">

![KeyTranslate Icon](https://img.shields.io/badge/macOS-000000?style=for-the-badge&logo=apple&logoColor=white)
![Swift](https://img.shields.io/badge/Swift-FA7343?style=for-the-badge&logo=swift&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)

**A powerful macOS menu bar utility for instant text translation and keyboard layout switching**

[Features](#features) • [Installation](#installation) • [Usage](#usage) • [AI Translation](#ai-translation) • [Screenshots](#screenshots) • [Contributing](#contributing)

</div>

---

## 🌟 Features

### Core Translation
- ⚡ **Instant Dictionary Translation** - Select text, press hotkey, get translation
- 🔄 **Bidirectional Support** - Auto-detects language direction
- 🌐 **Multiple Languages** - Hebrew, Arabic, Russian, Greek, Spanish, French, German, and more
- 📚 **Custom Dictionaries** - Create your own translation mappings
- ⌨️ **Visual Keyboard Editor** - Map keys with an interactive keyboard interface

### AI-Powered Translation
- 🤖 **Cloud AI** - Context-aware translation using Anthropic Claude API
- 🖥️ **Local AI** - Offline translation using embedded Python server (fully private)
- 🧠 **Smart Detection** - Automatically detects source language
- 💬 **Context Understanding** - Handles idioms, slang, and natural language

### Advanced Features
- 📋 **Clipboard History** - Track last 100 clipboard items with search
- ⭐ **Pin Favorites** - Quick access to frequently used items
- 🔍 **Smart Search** - Find anything in your clipboard history
- 🎨 **Multiple Replacement Modes** - Auto, Accessibility API, or Clipboard-based
- ⚙️ **Fully Customizable Hotkeys** - Set shortcuts for all actions
- 🚀 **Launch at Login** - Start automatically with macOS

### User Experience
- 🎯 **Menu Bar Integration** - Always accessible, never intrusive
- 📊 **Activity Log** - Monitor all translation activity
- 🔔 **Visual Feedback** - Notifications and status indicators
- 🌙 **Dark Mode** - Beautiful dark UI throughout
- 📱 **SwiftUI Interface** - Modern, native macOS design

---

## 📸 Screenshots

### Main Window
<img src="docs/screenshots/main-window.png" width="400" alt="Main Window">

### Dictionary Manager
<img src="docs/screenshots/dictionary-manager.png" width="600" alt="Dictionary Manager">

### Visual Keyboard Editor
<img src="docs/screenshots/keyboard-editor.png" width="700" alt="Keyboard Editor">

### AI Translation Settings
<img src="docs/screenshots/ai-settings.png" width="400" alt="AI Settings">

### Clipboard History
<img src="docs/screenshots/clipboard-history.png" width="500" alt="Clipboard History">

---

## 🚀 Installation

### Requirements
- macOS 12.0 (Monterey) or later
- Xcode 14.0+ (for building from source)
- Python 3.8+ (optional, for Local AI translation)

### Build from Source

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/KeyTranslate.git
   cd KeyTranslate
   ```

2. **Open in Xcode**
   ```bash
   open KeyTranslate.xcodeproj
   ```

3. **Add Python Server (Optional - for Local AI)**
   - Drag `local_translation_server.py` into Xcode
   - Check "Copy items if needed"
   - Add to app target

4. **Build and Run**
   - Select your target Mac
   - Press `Cmd+R` to build and run

### Grant Accessibility Permissions

KeyTranslate needs accessibility permissions to replace text:

1. Open **System Settings** → **Privacy & Security** → **Accessibility**
2. Click the **+** button
3. Add **KeyTranslate**
4. Enable the checkbox

---

## 💡 Usage

### Quick Start

1. **Enable KeyTranslate** - Toggle on/off from menu bar or main window
2. **Select text** in any application
3. **Press hotkey** (default: `Ctrl+Shift+T`)
4. **Text translates** instantly in place

### Dictionary Translation

**Create Custom Dictionaries:**

1. Click **"Manage Dictionaries"** in main window
2. Click **"+ New"** button
3. Use the visual keyboard to map keys
4. Click any key → Type target character
5. Save your dictionary

**Activate Multiple Dictionaries:**

- Click checkbox next to dictionary name
- All active dictionaries apply simultaneously
- Built-in Hebrew dictionary cannot be deleted

**Import/Export:**

- **Export**: Share dictionaries as `.ktdict` files
- **Import**: Load dictionaries from others

### AI Translation

**Cloud AI (Anthropic Claude):**

1. Open **"AI Translation Settings"**
2. Enter your Anthropic API key
3. Click **"Test Cloud"** to verify
4. Select text → Press `Cmd+Shift+T`

**Local AI (Offline):**

1. Install dependencies:
   ```bash
   pip3 install torch==2.2.2 transformers==4.38.0 sentencepiece flask --break-system-packages
   ```

2. Open **"AI Translation Settings"**
3. Check **"Use Local AI Server"**
4. Click **"▶ Start Server"**
5. Wait for models to download (first time: ~2GB)
6. Select text → Press `Cmd+Shift+T`

**Supported Languages (Local AI):**
- English ↔ Hebrew
- English ↔ Arabic
- English ↔ Russian
- English ↔ Spanish, French, German

### Clipboard History

**Access History:**
- Press `Cmd+Shift+V` (customizable)
- Or click **"Clipboard History"** in main window

**Features:**
- Search through history
- Pin favorites (⭐)
- Preview images and files
- Click to paste
- Shows type icons and timestamps

### Hotkey Management

**Change Any Hotkey:**

1. Click **"Manage Hotkeys"** in main window
2. Click the button for the hotkey you want to change
3. Press your desired key combination
4. Hotkey saves instantly

**Available Hotkeys:**
- **Dictionary Translation** (default: `Ctrl+Shift+T`)
- **AI Translation** (default: `Cmd+Shift+T`)
- **Clipboard History** (default: `Cmd+Shift+V`)

---

## 🤖 AI Translation

### Cloud AI (Anthropic Claude)

**Pros:**
- ✅ Best quality - understands context, idioms, slang
- ✅ Supports all languages
- ✅ No local setup required

**Cons:**
- ❌ Requires internet connection
- ❌ Costs money (pay per request)
- ❌ Data sent to Anthropic servers

**Get API Key:**
1. Visit [console.anthropic.com](https://console.anthropic.com)
2. Sign up / Log in
3. Generate API key
4. Paste into KeyTranslate settings

### Local AI (Embedded Python Server)

**Pros:**
- ✅ 100% offline and private
- ✅ Free (no API costs)
- ✅ Fast after initial model download

**Cons:**
- ❌ Requires Python and ~2GB disk space
- ❌ First download takes 5-10 minutes
- ❌ Limited to specific language pairs
- ❌ Lower quality than Cloud AI

**How It Works:**

1. KeyTranslate starts Python Flask server on `localhost:5000`
2. Server uses Helsinki-NLP OPUS-MT models
3. Models cached in `~/.cache/huggingface/`
4. Translation happens entirely on your Mac

**Performance:**
- First translation: 1-3 seconds (model loading)
- Subsequent: 0.2-0.5 seconds
- Memory: ~500MB RAM
- CPU usage: Low

---

## 🛠️ Configuration

### Replacement Modes

**Auto (Recommended):**
- Tries Accessibility API first
- Falls back to clipboard if needed
- Works in most apps

**Accessibility API Only:**
- Faster, more reliable
- May fail in some apps (e.g., web browsers)

**Clipboard Only:**
- Always works
- Slightly slower
- Uses clipboard temporarily

### File Locations

- **Dictionaries**: `~/Library/Application Support/KeyTranslate/dictionaries.bin`
- **Clipboard History**: `~/Library/Application Support/KeyTranslate/clipboard_history.plist`
- **Logs**: Console output (visible in Activity Log window)
- **AI Models**: `~/.cache/huggingface/` (Local AI only)

---

## 🏗️ Architecture

### Tech Stack

**macOS App:**
- Swift 5.9
- SwiftUI + AppKit (hybrid)
- Accessibility APIs
- Carbon Event Tap for global hotkeys

**Local AI Server:**
- Python 3.8+
- Flask REST API
- PyTorch 2.2.2
- Hugging Face Transformers

### Key Components

```
KeyTranslate/
├── AppDelegate.swift           # Main app logic, event handling
├── ContentView.swift           # SwiftUI main window
├── DictionaryManager.swift     # Dictionary system
├── ClipboardManager.swift      # Clipboard history
├── AITranslator.swift          # Cloud AI client
├── LocalAITranslator.swift     # Local AI client
├── LocalAIServerManager.swift  # Python server manager
├── HotkeyManagerViewController.swift  # Hotkey configuration
├── local_translation_server.py # Embedded AI server
└── Resources/
    └── local_translation_server.py
```

---

## 🤝 Contributing

Contributions are welcome! Here's how you can help:

### Bug Reports

Open an issue with:
- macOS version
- Steps to reproduce
- Expected vs actual behavior
- Logs from Activity Log window

### Feature Requests

Open an issue describing:
- What you want to achieve
- Why it would be useful
- How you envision it working

### Pull Requests

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Setup

```bash
# Clone your fork
git clone https://github.com/yourusername/KeyTranslate.git

# Create a branch
git checkout -b feature/my-feature

# Make changes and test

# Submit PR
```

---

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgments

- **Helsinki-NLP** - OPUS-MT translation models
- **Anthropic** - Claude API for cloud translation
- **Hugging Face** - Transformers library

---

## 📧 Support

- **Issues**: [GitHub Issues](https://github.com/yourusername/KeyTranslate/issues)
- **Discussions**: [GitHub Discussions](https://github.com/yourusername/KeyTranslate/discussions)
- **Email**: your.email@example.com

---

## 🗺️ Roadmap

- [ ] App Store release
- [ ] Custom keyboard layouts
- [ ] Translation history with search
- [ ] Batch translation
- [ ] Text expansion snippets
- [ ] iCloud sync for dictionaries
- [ ] Siri Shortcuts integration
- [ ] Browser extension for Safari

---

<div align="center">

**Made with ❤️ for the macOS community**

[⬆ Back to Top](#keytranslate)

</div>
