//
//  AppDelegate.swift
//  KeyTranslate
//
//  Created by Matanel Ohayon on 16/02/2026.
//

import Foundation
import Cocoa
import ApplicationServices

class AppDelegateold3: NSObject, NSApplicationDelegate {

    let mapping: [Character: Character] = [
        "a": "ש", "b": "נ", "c": "ב", "d": "ג", "e": "ק",
        "f": "כ", "g": "ע", "h": "י", "i": "ן", "j": "ח",
        "k": "ל", "l": "ך", "m": "צ", "n": "מ", "o": "ם",
        "p": "פ", "q": "/", "r": "ר", "s": "ד", "t": "א",
        "u": "ו", "v": "ה", "w": "'", "x": "ס", "y": "ט", "z": "ז"
    ]

    var eventTap: CFMachPort?

    func applicationDidFinishLaunching(_ notification: Notification) {
        print("[KeyTranslate] App started")

        requestAccessibility()
        setupEventTap()
    }

    func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let trusted = AXIsProcessTrustedWithOptions(options as CFDictionary)
        print("[KeyTranslate] Accessibility trusted:", trusted)
    }

    // MARK: - CGEventTap

    func setupEventTap() {

        let mask = CGEventMask(1 << CGEventType.keyDown.rawValue)

        // Pass 'self' as refcon
        let refcon = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        eventTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { (proxy, type, event, refcon) -> Unmanaged<CGEvent>? in

                guard type == .keyDown else { return Unmanaged.passUnretained(event) }

                // Recover 'self' from refcon
                let delegate = Unmanaged<AppDelegateold3>.fromOpaque(refcon!).takeUnretainedValue()
                delegate.handleCGEvent(event)

                return Unmanaged.passUnretained(event)
            },
            userInfo: refcon
        )

        if let tap = eventTap {
            let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
            CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
            CGEvent.tapEnable(tap: tap, enable: true)
            print("[KeyTranslate] EventTap installed ")
        } else {
            print("[KeyTranslate] ERROR: Failed to create event tap ")
        }
    }


    // MARK: - Accessibility Text

    func translateSelectedText() {

        guard let text = getSelectedText() else {
            print("[KeyTranslate] No selected text found")
            return
        }

        print("[KeyTranslate] Selected:", text)

        let newText = translate(text)
        print("[KeyTranslate] Translated:", newText)

        replaceSelectedText(with: newText)
        print("[KeyTranslate] Text replaced")
    }

    func translate(_ text: String) -> String {
        var result = ""
        for c in text {
            if let mapped = mapping[c] {
                result.append(mapped)
            } else {
                result.append(c)
            }
        }
        return result
    }

    func getSelectedText() -> String? {
        let system = AXUIElementCreateSystemWide()
        var element: CFTypeRef?
        guard AXUIElementCopyAttributeValue(system, kAXFocusedUIElementAttribute as CFString, &element) == .success else {
            print("[KeyTranslate] ERROR: Cannot get focused element")
            return nil
        }
        guard let el = element else { return nil }

        var text: CFTypeRef?
        guard AXUIElementCopyAttributeValue(el as! AXUIElement, kAXSelectedTextAttribute as CFString, &text) == .success else {
            print("[KeyTranslate] ERROR: Cannot get selected text")
            return nil
        }

        return text as? String
    }

    func replaceSelectedText(with newText: String) {
        let system = AXUIElementCreateSystemWide()
        var element: CFTypeRef?
        guard AXUIElementCopyAttributeValue(system, kAXFocusedUIElementAttribute as CFString, &element) == .success else {
            print("[KeyTranslate] ERROR: Cannot get focused element for replacement")
            return
        }
        guard let el = element else { return }

        let result = AXUIElementSetAttributeValue(el as! AXUIElement, kAXSelectedTextAttribute as CFString, newText as CFTypeRef)
        if result != .success {
            print("[KeyTranslate] ERROR: Failed to replace text, AX code:", result.rawValue)
        }
    }

    
    func handleCGEvent(_ event: CGEvent) {

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let flags = event.flags

        // ctrl + shift + T
        if flags.contains(.maskControl) &&
           flags.contains(.maskShift) &&
           keyCode == 17 { // T key
            print("[KeyTranslate] HOTKEY CTRL+SHIFT+T pressed")
            DispatchQueue.main.async {
                self.translateSelectedText()
            }
        }
    }

    
    
}
