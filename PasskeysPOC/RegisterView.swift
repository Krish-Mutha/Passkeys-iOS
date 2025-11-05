//
//  RegisterView.swift
//  PasskeysPOC
//
//  Registration screen for creating a new passkey account
//

import SwiftUI

struct RegisterView: View {
    
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var name = ""
    @State private var email = ""
    @FocusState private var focusedField: Field?
    
    enum Field: Hashable {
        case name, email
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 30) {
                    
                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "faceid")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)
                        
                        Text("Create Your Passkey")
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Text("Register with \(authViewModel.biometricType) for secure, passwordless authentication")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding(.top, 40)
                    
                    // Form
                    VStack(spacing: 20) {
                        
                        // Name Field
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Full Name", systemImage: "person.fill")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            TextField("John Doe", text: $name)
                                .textContentType(.name)
                                .autocapitalization(.words)
                                .focused($focusedField, equals: .name)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                        }
                        
                        // Email Field
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Email Address", systemImage: "envelope.fill")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            TextField("john@example.com", text: $email)
                                .textContentType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.emailAddress)
                                .focused($focusedField, equals: .email)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal)
                    
                    // Register Button
                    Button(action: {
                        focusedField = nil
                        Task {
                            await authViewModel.register(email: email, name: name)
                        }
                    }) {
                        HStack {
                            if authViewModel.isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Image(systemName: "faceid")
                                Text("Register with \(authViewModel.biometricType)")
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(isFormValid ? Color.blue : Color.gray)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                        .font(.headline)
                    }
                    .disabled(!isFormValid || authViewModel.isLoading)
                    .padding(.horizontal)
                    .padding(.top, 10)
                    
                    // Info Card
                    VStack(alignment: .leading, spacing: 12) {
                        Label("How it works", systemImage: "info.circle.fill")
                            .font(.headline)
                            .foregroundColor(.blue)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            InfoRow(icon: "1.circle.fill", text: "Enter your details")
                            InfoRow(icon: "2.circle.fill", text: "Authenticate with \(authViewModel.biometricType)")
                            InfoRow(icon: "3.circle.fill", text: "Your passkey is securely stored")
                            InfoRow(icon: "checkmark.circle.fill", text: "Sign in instantly next time!")
                        }
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                    .padding(.horizontal)
                    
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
            .navigationTitle("Register")
            .navigationBarTitleDisplayMode(.inline)
            .alert(authViewModel.alertTitle, isPresented: $authViewModel.showAlert) {
                Button("OK", role: .cancel) {
                    // Clear fields on successful registration
                    if authViewModel.isAuthenticated {
                        name = ""
                        email = ""
                    }
                }
            } message: {
                Text(authViewModel.alertMessage)
            }
        }
    }
    
    private var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        !email.trimmingCharacters(in: .whitespaces).isEmpty
    }
}

struct InfoRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundColor(.blue)
                .frame(width: 20)
            Text(text)
                .font(.subheadline)
                .foregroundColor(.primary)
        }
    }
}

#Preview {
    RegisterView()
        .environmentObject(AuthViewModel())
}

