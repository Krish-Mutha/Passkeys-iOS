//
//  LoginView.swift
//  PasskeysPOC
//
//  Login screen for authenticating with an existing passkey
//

import SwiftUI

struct LoginView: View {
    
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var email = ""
    @FocusState private var emailFieldFocused: Bool
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 30) {
                    
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.green)
                        
                        Text("Welcome Back!")
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Text("Sign in securely with \(authViewModel.biometricType)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding(.top, 60)
                    
                    // Email Field
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Email Address", systemImage: "envelope.fill")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        TextField("john@example.com", text: $email)
                            .textContentType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.emailAddress)
                            .focused($emailFieldFocused)
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(10)
                    }
                    .padding(.horizontal)
                    .padding(.top, 20)
                    
                    // Sign In Button
                    Button(action: {
                        emailFieldFocused = false
                        Task {
                            await authViewModel.login(email: email)
                        }
                    }) {
                        HStack {
                            if authViewModel.isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Image(systemName: authViewModel.biometricType == "Face ID" ? "faceid" : "touchid")
                                Text("Sign in with \(authViewModel.biometricType)")
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(isFormValid ? Color.green : Color.gray)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                        .font(.headline)
                    }
                    .disabled(!isFormValid || authViewModel.isLoading)
                    .padding(.horizontal)
                    .padding(.top, 10)
                    
                    // Security Info
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Secure Sign In", systemImage: "checkmark.shield.fill")
                            .font(.headline)
                            .foregroundColor(.green)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            SecurityRow(icon: "lock.fill", text: "No passwords to remember")
                            SecurityRow(icon: "faceid", text: "Biometric authentication")
                            SecurityRow(icon: "checkmark.seal.fill", text: "Phishing resistant")
                            SecurityRow(icon: "bolt.shield.fill", text: "Industry standard (WebAuthn)")
                        }
                    }
                    .padding()
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    .padding(.top, 20)
                    
                    // Biometric Status
                    if !authViewModel.biometricsAvailable.0 {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text(authViewModel.biometricsAvailable.1 ?? "Biometrics not available")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(8)
                        .padding(.horizontal)
                    }
                    
                    Spacer()
                }
            }
            .navigationTitle("Sign In")
            .navigationBarTitleDisplayMode(.inline)
            .alert(authViewModel.alertTitle, isPresented: $authViewModel.showAlert) {
                Button("OK", role: .cancel) {
                    // Clear email on successful login
                    if authViewModel.isAuthenticated {
                        email = ""
                    }
                }
            } message: {
                Text(authViewModel.alertMessage)
            }
        }
    }
    
    private var isFormValid: Bool {
        !email.trimmingCharacters(in: .whitespaces).isEmpty
    }
}

struct SecurityRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(.green)
                .frame(width: 20)
            Text(text)
                .font(.subheadline)
                .foregroundColor(.primary)
        }
    }
}

#Preview {
    LoginView()
        .environmentObject(AuthViewModel())
}

