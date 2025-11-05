//
//  HomeView.swift
//  PasskeysPOC
//
//  Home screen shown after successful authentication
//

import SwiftUI

struct HomeView: View {
    
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var showLogoutConfirmation = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 30) {
                    
                    // Welcome Header
                    VStack(spacing: 16) {
                        Circle()
                            .fill(
                                LinearGradient(
                                    gradient: Gradient(colors: [.blue, .purple]),
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 100, height: 100)
                            .overlay(
                                Image(systemName: "person.fill")
                                    .font(.system(size: 50))
                                    .foregroundColor(.white)
                            )
                        
                        VStack(spacing: 8) {
                            Text("Welcome back,")
                                .font(.title2)
                                .foregroundColor(.secondary)
                            
                            Text(authViewModel.currentUser?.name ?? "User")
                                .font(.system(size: 32, weight: .bold))
                                .foregroundColor(.primary)
                        }
                        
                        if let email = authViewModel.currentUser?.email {
                            Text(email)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.top, 40)
                    
                    // Success Card
                    VStack(spacing: 16) {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 40))
                                .foregroundColor(.green)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Authentication Successful")
                                    .font(.headline)
                                
                                Text("You're signed in with your passkey")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                        }
                    }
                    .padding()
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    
                    // User Info Card
                    VStack(alignment: .leading, spacing: 16) {
                        Label("Account Details", systemImage: "person.text.rectangle.fill")
                            .font(.headline)
                            .foregroundColor(.blue)
                        
                        Divider()
                        
                        if let user = authViewModel.currentUser {
                            DetailRow(title: "Name", value: user.name, icon: "person.fill")
                            DetailRow(title: "Email", value: user.email, icon: "envelope.fill")
                            
                            if let lastLogin = user.lastLoginAt {
                                DetailRow(
                                    title: "Last Login",
                                    value: formatDate(lastLogin),
                                    icon: "clock.fill"
                                )
                            }
                            
                            DetailRow(
                                title: "Auth Method",
                                value: "\(authViewModel.biometricType) + Passkey",
                                icon: "faceid"
                            )
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(12)
                    .shadow(color: Color.black.opacity(0.1), radius: 5, x: 0, y: 2)
                    .padding(.horizontal)
                    
                    // Passkey Benefits
                    VStack(alignment: .leading, spacing: 16) {
                        Label("Why Passkeys?", systemImage: "key.fill")
                            .font(.headline)
                            .foregroundColor(.purple)
                        
                        Divider()
                        
                        BenefitRow(
                            icon: "lock.shield.fill",
                            title: "More Secure",
                            description: "Passkeys use public-key cryptography and can't be phished"
                        )
                        
                        BenefitRow(
                            icon: "bolt.fill",
                            title: "Faster",
                            description: "Sign in with just your biometrics - no typing needed"
                        )
                        
                        BenefitRow(
                            icon: "brain.head.profile",
                            title: "Easier",
                            description: "Nothing to remember - your device handles everything"
                        )
                    }
                    .padding()
                    .background(Color.purple.opacity(0.1))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    
                    // Logout Button
                    Button(action: {
                        showLogoutConfirmation = true
                    }) {
                        HStack {
                            Image(systemName: "rectangle.portrait.and.arrow.right")
                            Text("Sign Out")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.red.opacity(0.1))
                        .foregroundColor(.red)
                        .cornerRadius(12)
                        .font(.headline)
                    }
                    .padding(.horizontal)
                    .padding(.top, 10)
                    .confirmationDialog(
                        "Are you sure you want to sign out?",
                        isPresented: $showLogoutConfirmation,
                        titleVisibility: .visible
                    ) {
                        Button("Sign Out", role: .destructive) {
                            authViewModel.logout()
                        }
                        Button("Cancel", role: .cancel) {}
                    }
                    
                    Spacer()
                }
            }
            .navigationTitle("Home")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    private func formatDate(_ dateString: String) -> String {
        let isoFormatter = ISO8601DateFormatter()
        guard let date = isoFormatter.date(from: dateString) else {
            return dateString
        }
        
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct DetailRow: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.body)
            }
            
            Spacer()
        }
    }
}

struct BenefitRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.purple)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
    }
}

#Preview {
    HomeView()
        .environmentObject({
            let vm = AuthViewModel()
            vm.currentUser = PasskeyManager.User(
                email: "john@example.com",
                name: "John Doe",
                lastLoginAt: "2025-11-04T12:00:00.000Z"
            )
            return vm
        }())
}

