//
//  AuthViewModel.swift
//  PasskeysPOC
//
//  Manages authentication state and coordinates with PasskeyManager
//

import Foundation
import SwiftUI

/// View model that manages authentication state across the app
@MainActor
class AuthViewModel: ObservableObject {
    
    // MARK: - Published Properties
    
    /// Current authenticated user (nil if not logged in)
    @Published var currentUser: PasskeyManager.User?
    
    /// Loading state for UI feedback
    @Published var isLoading = false
    
    /// Error message to display to the user
    @Published var errorMessage: String?
    
    /// Success message to display to the user
    @Published var successMessage: String?
    
    /// Whether to show the alert
    @Published var showAlert = false
    
    /// Alert title
    @Published var alertTitle = ""
    
    /// Alert message
    @Published var alertMessage = ""
    
    // MARK: - Dependencies
    
    private let passkeyManager = PasskeyManager()
    
    // MARK: - Computed Properties
    
    /// Whether the user is authenticated
    var isAuthenticated: Bool {
        currentUser != nil
    }
    
    /// Biometric type available (Face ID, Touch ID, etc.)
    var biometricType: String {
        passkeyManager.biometricTypeName()
    }
    
    /// Check if biometrics are available
    var biometricsAvailable: (Bool, String?) {
        let check = passkeyManager.checkBiometricAvailability()
        return (check.available, check.error)
    }
    
    // MARK: - Registration
    
    /// Register a new user with passkey
    /// - Parameters:
    ///   - email: User's email address
    ///   - name: User's display name
    func register(email: String, name: String) async {
        // Validate inputs
        guard !email.isEmpty, !name.isEmpty else {
            showError(title: "Invalid Input", message: "Please enter both email and name")
            return
        }
        
        guard isValidEmail(email) else {
            showError(title: "Invalid Email", message: "Please enter a valid email address")
            return
        }
        
        // Check biometric availability
        let (available, error) = biometricsAvailable
        guard available else {
            showError(
                title: "\(biometricType) Not Available",
                message: error ?? "Please enable \(biometricType) in Settings"
            )
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            // Attempt registration
            let user = try await passkeyManager.registerUser(email: email, name: name)
            
            // Success!
            currentUser = user
            isLoading = false
            
            showSuccess(
                title: "Registration Successful! 🎉",
                message: "Welcome, \(user.name)! Your passkey has been created and you can now use \(biometricType) to sign in."
            )
            
            print("✅ User registered successfully: \(user.email)")
            
        } catch {
            isLoading = false
            handleError(error, context: "Registration")
        }
    }
    
    // MARK: - Login
    
    /// Login an existing user with passkey
    /// - Parameter email: User's email address
    func login(email: String) async {
        // Validate input
        guard !email.isEmpty else {
            showError(title: "Invalid Input", message: "Please enter your email address")
            return
        }
        
        guard isValidEmail(email) else {
            showError(title: "Invalid Email", message: "Please enter a valid email address")
            return
        }
        
        // Check biometric availability
        let (available, error) = biometricsAvailable
        guard available else {
            showError(
                title: "\(biometricType) Not Available",
                message: error ?? "Please enable \(biometricType) in Settings"
            )
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            // Attempt login
            let user = try await passkeyManager.loginUser(email: email)
            
            // Success!
            currentUser = user
            isLoading = false
            
            print("✅ User logged in successfully: \(user.email)")
            
        } catch {
            isLoading = false
            handleError(error, context: "Login")
        }
    }
    
    // MARK: - Logout
    
    /// Logout the current user
    func logout() {
        print("👋 User logged out: \(currentUser?.email ?? "unknown")")
        currentUser = nil
        errorMessage = nil
        successMessage = nil
    }
    
    // MARK: - Error Handling
    
    /// Handle errors with user-friendly messages
    private func handleError(_ error: Error, context: String) {
        let message: String
        
        // Check for specific error types
        if let passkeyError = error as? PasskeyError {
            message = passkeyError.localizedDescription
        } else if error.localizedDescription.contains("cancelled") || error.localizedDescription.contains("canceled") {
            message = "Authentication was cancelled. Please try again."
        } else if error.localizedDescription.contains("network") || error.localizedDescription.contains("connection") {
            message = "Network error. Please check that:\n• Your iPhone and Mac are on the same WiFi\n• The backend server is running\n• The baseURL in PasskeyManager is correct"
        } else {
            message = error.localizedDescription
        }
        
        showError(title: "\(context) Failed", message: message)
        print("❌ \(context) error: \(error)")
    }
    
    /// Show error alert
    private func showError(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
        errorMessage = message
    }
    
    /// Show success alert
    private func showSuccess(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
        successMessage = message
    }
    
    // MARK: - Validation
    
    /// Validate email format
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
}

