//
//  ContentView.swift
//  PasskeysPOC
//
//  Main navigation coordinator for the Passkey Demo app
//

import SwiftUI

struct ContentView: View {
    
    @EnvironmentObject var authViewModel: AuthViewModel
    
    var body: some View {
        Group {
            if authViewModel.isAuthenticated {
                // User is authenticated - show home screen
                HomeView()
                    .transition(.opacity)
            } else {
                // User is not authenticated - show welcome screen with login/register options
                WelcomeView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: authViewModel.isAuthenticated)
    }
}

/// Welcome screen with tabs for Register and Login
struct WelcomeView: View {
    
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            RegisterView()
                .tabItem {
                    Label("Register", systemImage: "person.badge.plus")
                }
                .tag(0)
            
            LoginView()
                .tabItem {
                    Label("Sign In", systemImage: "lock.shield")
                }
                .tag(1)
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AuthViewModel())
}
