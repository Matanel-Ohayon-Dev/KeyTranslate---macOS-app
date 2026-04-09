//
//  AppDelegate2.swift
//  KeyTranslate
//
//  Created by Matanel Ohayon on 16/02/2026.
//

import Foundation
import Cocoa
import ApplicationServices

class AppDelegateold2: NSObject, NSApplicationDelegate {

    var monitor: Any?

    // Simple mapping for testing, add more letters as needed
    let mapping: [Character: Character] = [
        "a": "ש",
        "b": "נ",
        "c": "ב",
        "d": "ג",
        "e": "ק",
        "f": "כ",
        "g": "ע",
        "h": "י",
        "i": "ן",
        "j": "ח",
        "k": "ל",
        "l": "ך",
        "m": "צ",
        "n": "מ",
        "o": "ם",
        "p": "פ",
        "q": "/",
        "r": "ר",
        "s": "ד",
        "t": "א",
        "u": "ו",
        "v": "ה",
        "w": "'",
        "x": "ס",
        "y": "ט",
        "z": "ז"
    ]

    func applicationDidFinishLaunching(_ notification: Notification) {

        print("[KeyTranslate] App did finish launching")

        requestAccessibility()

        monitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
            self.handle(event: event)
        }

        print("[KeyTranslate] Event monitor installed")
    }

    func requestAccessibility() {
        print("[KeyTranslate] Requesting accessibility permission...")

        let options = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ]

        let trusted = AXIsProcessTrustedWithOptions(options as CFDictionary)

        print("[KeyTranslate] Accessibility trusted:", trusted)
        
        let optionss = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let trustedd = AXIsProcessTrustedWithOptions(optionss as CFDictionary)
        print("AX Trusted:", trustedd)

    }

    func handle(event: NSEvent) {

        print("[KeyTranslate] Key event detected:", event.charactersIgnoringModifiers ?? "nil")

        if event.modifierFlags.contains(.control)
            && event.modifierFlags.contains(.shift)
            && event.charactersIgnoringModifiers == "T" {

            print("[KeyTranslate] HOTKEY CTRL+SHIFT+T pressed")
            
            printFocusedApp()

            if let text = getSelectedText() {
                print("[KeyTranslate] Selected text:", text)

                let newText = translate(text)
                print("[KeyTranslate] Translated text:", newText)

                replaceSelectedText(with: newText)
                print("[KeyTranslate] Text replaced successfully")
            } else {
                print("[KeyTranslate] No selected text found ")
            }
        }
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

        let error = AXUIElementCopyAttributeValue(
            system,
            kAXFocusedUIElementAttribute as CFString,
            &element
        )

        if error != .success {
            print("[KeyTranslate] ERROR: Cannot get focused element, AX error code:", error.rawValue)
            return nil
        }

        guard let el = element else {
            print("[KeyTranslate] ERROR: Focused element is nil")
            return nil
        }

        var selectedText: CFTypeRef?

        let error2 = AXUIElementCopyAttributeValue(
            el as! AXUIElement,
            kAXSelectedTextAttribute as CFString,
            &selectedText
        )

        if error2 != .success {
            print("[KeyTranslate] ERROR: Cannot get selected text, AX error code:", error2.rawValue)
            return nil
        }

        guard let text = selectedText as? String else {
            print("[KeyTranslate] ERROR: Selected text is nil")
            return nil
        }

        return text
    }

    func replaceSelectedText(with newText: String) {

        let system = AXUIElementCreateSystemWide()
        var element: CFTypeRef?

        let error = AXUIElementCopyAttributeValue(
            system,
            kAXFocusedUIElementAttribute as CFString,
            &element
        )

        if error != .success {
            print("[KeyTranslate] ERROR: Cannot get focused element for replacement, AX error code:", error.rawValue)
            return
        }

        guard let el = element else {
            print("[KeyTranslate] ERROR: Focused element is nil for replacement")
            return
        }

        let result = AXUIElementSetAttributeValue(
            el as! AXUIElement,
            kAXSelectedTextAttribute as CFString,
            newText as CFTypeRef
        )

        if result != .success {
            print("[KeyTranslate] ERROR: Failed to replace text, AX error code:", result.rawValue)
        }
    }
    
    
    
    func printFocusedApp() {
        let system = AXUIElementCreateSystemWide()
        var app: CFTypeRef?
        let _ = AXUIElementCopyAttributeValue(system, kAXFocusedApplicationAttribute as CFString, &app)
        if let a = app {
            print("[KeyTranslate] Focused app:", a)
        } else {
            print("[KeyTranslate] No focused app found")
        }
    }

    

}
