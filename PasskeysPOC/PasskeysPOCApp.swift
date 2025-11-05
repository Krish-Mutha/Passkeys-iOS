//
//  PasskeysPOCApp.swift
//  PasskeysPOC
//
//  Passkey Demo App - WebAuthn + Face ID / Touch ID authentication
//

import SwiftUI

@main
struct PasskeysPOCApp: App {
    
    // Create a single shared instance of AuthViewModel
    @StateObject private var authViewModel = AuthViewModel()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authViewModel)
        }
    }
}
