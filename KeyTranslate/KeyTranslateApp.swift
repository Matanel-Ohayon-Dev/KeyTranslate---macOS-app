//
//  KeyTranslateApp.swift
//  KeyTranslate
//
//  Created by Matanel Ohayon on 16/02/2026.
//

import SwiftUI

@main
struct KeyTranslateApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self)
    var appDelegate
    
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        WindowGroup(id: "main") {
            ContentView()
                .onDisappear {
                    // Hide from dock when window closes
                    NSApp.setActivationPolicy(.accessory)
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .commands {
            // Remove default "New Window" menu item
            CommandGroup(replacing: .newItem) { }
        }
    }
}




