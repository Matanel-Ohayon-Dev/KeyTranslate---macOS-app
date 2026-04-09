# Changelog

All notable changes to KeyTranslate will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Initial release of KeyTranslate
- Dictionary-based translation system with visual keyboard editor
- Multi-dictionary support with activation toggles
- AI-powered translation (Cloud and Local)
- Embedded Python server for offline AI translation
- Clipboard history manager (last 100 items)
- Search and pin favorites in clipboard
- Comprehensive hotkey management system
- Three replacement modes (Auto, AX Only, Clipboard)
- Activity log window
- Launch at login support
- Import/export dictionaries (.ktdict format)
- Built-in Hebrew dictionary
- Support for multiple languages (Hebrew, Arabic, Russian, Spanish, French, German)
- Dark mode UI
- Menu bar integration with status indicators

### Features

#### Dictionary Translation
- Visual keyboard editor for mapping keys
- Support for all printable keyboard keys (47 total)
- Multi-character mappings
- Bidirectional translation with auto-detection
- Real-time preview in keyboard editor

#### AI Translation
- Cloud AI using Anthropic Claude API
- Local AI using Helsinki-NLP OPUS-MT models
- Auto language detection
- Context-aware translation
- Embedded Python server management

#### Clipboard Manager
- Track last 100 clipboard items
- Support for text, images, and files
- Search functionality
- Pin favorites
- Visual feedback (row flash, status bar, notifications)
- Persistence for text items
- Relative timestamps and type icons

#### User Experience
- Customizable hotkeys for all actions
- Three replacement methods
- Activity logging
- Visual feedback system
- Accessibility-based text replacement
- Safari compatibility
- Toggle enable/disable from menu bar

## [1.0.0] - 2025-XX-XX

### Initial Release
- First stable release of KeyTranslate

---

## Version History

- **Unreleased** - Current development version
- **1.0.0** - Initial release

[Unreleased]: https://github.com/yourusername/KeyTranslate/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/yourusername/KeyTranslate/releases/tag/v1.0.0
