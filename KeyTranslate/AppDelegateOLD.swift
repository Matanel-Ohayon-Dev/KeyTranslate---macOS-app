//
//  AppDelegate.swift
//  KeyTranslate
//
//  Created by Matanel Ohayon on 16/02/2026.
//

import Foundation

import Cocoa
import ApplicationServices

class AppDelegateOLD: NSObject, NSApplicationDelegate {

    var globalMonitor: Any?
    var localMonitor: Any?
    
    let mapping: [Character: Character] = [

        "a": "ש","b": "נ","c": "ב","d": "ג","e": "ק",
        "f": "כ","g": "ע","h": "י","i": "ן","j": "ח",
        "k": "ל","l": "ך","m": "צ","n": "מ","o": "ם",
        "p": "פ","q": "/","r": "ר","s": "ד","t": "א",
        "u": "ו","v": "ה","w": "'","x": "ס","y": "ט",
        "z": "ז" ]

   

    func applicationDidFinishLaunching(_ notification: Notification) {
        
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]

        let trusted = AXIsProcessTrustedWithOptions(options as CFDictionary)

        print("Accessibility trusted:", trusted)


            // Global monitor
            globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) {
                self.handle(event: $0)
            }

            // Local monitor (IMPORTANT)
            localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) {
                self.handle(event: $0)
                return $0
            }
        
        let optionss = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]

        if !AXIsProcessTrustedWithOptions(optionss as CFDictionary) {

            print("Accessibility permission required")

        }


            print("App started")

        }
    
    func handle(event: NSEvent) {

            print("Key: \(event.charactersIgnoringModifiers ?? "")")

            if event.modifierFlags.contains(.control){
            print("ctrl detected")
            }
        
            if event.modifierFlags.contains(.shift){
                print("shift detected")
            }
            
            if event.modifierFlags.contains(.control)
            && event.modifierFlags.contains(.shift)
            && event.charactersIgnoringModifiers == "T"
            {

                print("HOTKEY DETECTED")
                self.translateSelectedText()

            }

        }

    


    func translateSelectedText() {
        

        print("got here!")
        guard let text = getSelectedText() else {
            print("ERROR")
            return }
        
        print("selected text=",text)

        let translated = translate(text)

        replaceSelectedText(with: translated)

    }


    func translate(_ text: String) -> String {

        var result = ""

        for char in text {

            if let mapped = mapping[char] {
                result.append(mapped)
            }
            else {
                result.append(char)
            }

        }

        return result

    }


    func getSelectedText() -> String? {

        let systemWide = AXUIElementCreateSystemWide()

        var focused: AnyObject?

        AXUIElementCopyAttributeValue(
            systemWide,
            kAXFocusedUIElementAttribute as CFString,
            &focused
        )

        guard let element = focused else { 
            print("ERROR: focused element is nil")
            return nil }

        var selectedText: AnyObject?

        AXUIElementCopyAttributeValue(
            element as! AXUIElement,
            kAXSelectedTextAttribute as CFString,
            &selectedText
        )

        print("selected text = ",selectedText)
        return selectedText as? String

    }


    func replaceSelectedText(with newText: String) {

        let systemWide = AXUIElementCreateSystemWide()

        var focused: AnyObject?

        AXUIElementCopyAttributeValue(
            systemWide,
            kAXFocusedUIElementAttribute as CFString,
            &focused
        )

        guard let element = focused else { return }

        AXUIElementSetAttributeValue(
            element as! AXUIElement,
            kAXSelectedTextAttribute as CFString,
            newText as CFTypeRef
        )

    }

}
