//
//  PasskeyManager.swift
//  PasskeysPOC
//
//  WebAuthn + AuthenticationServices bridge for Passkey registration and login
//

import Foundation
import AuthenticationServices
import LocalAuthentication
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Manages all passkey operations including registration and authentication
/// Communicates with the Node.js backend for WebAuthn challenge/response flows
@MainActor
class PasskeyManager: NSObject, ObservableObject {
    
    // MARK: - Configuration
    
    /// Backend server URL
    /// - For REAL Face ID (ngrok): Set to your ngrok URL (e.g., "https://abc123.ngrok.io")
    /// - For local development (mock): Use local URL (e.g., "http://krish-u-mac.local:3000")
    private let baseURL = "https://vonnie-urinogenital-courtney.ngrok-free.dev"
    
    /// The Relying Party identifier (must match backend RP_ID)
    /// - For ngrok: Use the ngrok domain (e.g., "abc123.ngrok.io")
    /// - For local: Use the local domain (e.g., "krish-u-mac.local")
    private let rpId = "vonnie-urinogenital-courtney.ngrok-free.dev"
    
    /// Auto-detect if using HTTPS (ngrok) = real Face ID, HTTP (local) = mock credentials
    private var useRealPasskeys: Bool {
        return baseURL.hasPrefix("https://")
    }
    
    // MARK: - Published State
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var lastRegisteredUser: User?
    @Published var lastLoggedInUser: User?
    
    // MARK: - Models
    
    struct User: Codable {
        let email: String
        let name: String
        var lastLoginAt: String?
    }
    
    struct RegistrationOptions: Codable {
        let challenge: String
        let rp: RelyingParty
        let user: UserInfo
        let pubKeyCredParams: [PubKeyCredParam]
        let timeout: Int?
        let attestation: String?
        let authenticatorSelection: AuthenticatorSelection?
        
        struct RelyingParty: Codable {
            let name: String
            let id: String
        }
        
        struct UserInfo: Codable {
            let id: String
            let name: String
            let displayName: String
        }
        
        struct PubKeyCredParam: Codable {
            let alg: Int
            let type: String
        }
        
        struct AuthenticatorSelection: Codable {
            let authenticatorAttachment: String?
            let requireResidentKey: Bool?
            let residentKey: String?
            let userVerification: String?
        }
    }
    
    struct AuthenticationOptions: Codable {
        let challenge: String
        let timeout: Int?
        let rpId: String?
        let allowCredentials: [AllowedCredential]?
        let userVerification: String?
        
        struct AllowedCredential: Codable {
            let id: String
            let type: String
            let transports: [String]?
        }
    }
    
    struct VerificationResponse: Codable {
        let verified: Bool
        let message: String?
        let user: User?
        let error: String?
    }
    
    struct MockCredentialData {
        let credentialID: Data
        let clientDataJSON: Data
        let attestationObject: Data
    }
    
    // MARK: - Biometric Availability Check
    
    /// Check if biometric authentication is available on this device
    func checkBiometricAvailability() -> (available: Bool, biometricType: LABiometryType, error: String?) {
        let context = LAContext()
        var error: NSError?
        
        let canEvaluate = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
        
        if canEvaluate {
            return (true, context.biometryType, nil)
        } else {
            let errorMsg = error?.localizedDescription ?? "Biometric authentication not available"
            return (false, .none, errorMsg)
        }
    }
    
    /// Get a user-friendly name for the biometric type
    func biometricTypeName() -> String {
        let biometricType = checkBiometricAvailability().biometricType
        switch biometricType {
        case .faceID:
            return "Face ID"
        case .touchID:
            return "Touch ID"
        case .opticID:
            return "Optic ID"
        case .none:
            return "Biometrics"
        @unknown default:
            return "Biometrics"
        }
    }
    
    // MARK: - Registration Flow
    
    /// Register a new user with a passkey
    /// - Parameters:
    ///   - email: User's email address
    ///   - name: User's display name
    /// - Returns: The registered user on success
    func registerUser(email: String, name: String) async throws -> User {
        print("🔐 Starting registration for: \(email)")
        print("🌐 Mode: \(useRealPasskeys ? "REAL Face ID (ngrok HTTPS)" : "MOCK credentials (local HTTP)")")
        
        // Step 1: Check biometric availability
        let biometricCheck = checkBiometricAvailability()
        guard biometricCheck.available else {
            throw PasskeyError.biometricNotAvailable(biometricCheck.error ?? "Unknown error")
        }
        
        isLoading = true
        errorMessage = nil
        
        defer { isLoading = false }
        
        do {
            // Step 2: Request registration options from backend
            print("📡 Fetching registration options from server...")
            let options = try await fetchRegistrationOptions(email: email, name: name)
            print("✅ Received registration options with challenge")
            
            // Step 3: Create credential (real or mock based on configuration)
            let user: User
            
            if useRealPasskeys {
                // REAL Face ID authentication
                print("🔐 Using REAL Face ID authentication")
                print("📱 Face ID prompt will appear...")
                user = try await registerWithRealPasskey(email: email, name: name, options: options)
                print("✅ Real passkey created with Face ID!")
            } else {
                // MOCK credentials for local development
                print("🏠 Using local development mode (mock credentials)")
                print("⚠️ Skipping Face ID prompt - generating mock credential data")
                user = try await registerWithMockCredential(email: email, name: name, options: options)
                print("✅ Mock credential created (no Face ID)")
            }
            
            print("✅ Registration verified! User created: \(user.name)")
            lastRegisteredUser = user
            return user
            
        } catch {
            let errorMsg = "Registration fail: \(error.localizedDescription)"
            print("❌ \(errorMsg)")
            errorMessage = errorMsg
            throw error
        }
    }
    
    // MARK: - Real Passkey Registration (ngrok with HTTPS)
    
    /// Register with REAL Face ID using ASAuthorization
    private func registerWithRealPasskey(email: String, name: String, options: RegistrationOptions) async throws -> User {
        print("🔐 Creating REAL platform credential with Face ID...")
        
        // Convert challenge from base64url to Data
        guard let challengeData = Data(base64URLEncoded: options.challenge) else {
            throw PasskeyError.invalidChallenge
        }
        
        // Convert user ID from base64url to Data
        guard let userIDData = Data(base64URLEncoded: options.user.id) else {
            throw PasskeyError.invalidUserId
        }
        
        // Create the platform credential provider
        let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: rpId)
        
        // Create registration request
        let registrationRequest = provider.createCredentialRegistrationRequest(
            challenge: challengeData,
            name: email,
            userID: userIDData
        )
        
        // Set user verification preference
        registrationRequest.userVerificationPreference = .preferred
        
        print("✅ Registration request created")
        print("📱 Triggering Face ID prompt...")
        
        // Create authorization controller
        let authController = ASAuthorizationController(authorizationRequests: [registrationRequest])
        
        // Use continuation to await the authorization result
        return try await withCheckedThrowingContinuation { continuation in
            let delegate = AuthorizationDelegate(continuation: continuation, email: email, name: name, manager: self)
            authController.delegate = delegate
            
            #if canImport(UIKit)
            if let presentationAnchor = presentationAnchor() {
                authController.presentationContextProvider = delegate
                delegate.presentationAnchor = presentationAnchor
            }
            #endif
            
            // Store delegate to prevent deallocation
            self.authDelegate = delegate
            
            authController.performRequests()
        }
    }
    
    /// Authorization delegate storage
    private var authDelegate: AuthorizationDelegate?
    
    /// Delegation helper for ASAuthorization callbacks
    private class AuthorizationDelegate: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
        let continuation: CheckedContinuation<User, Error>
        let email: String
        let name: String
        let manager: PasskeyManager
        var presentationAnchor: ASPresentationAnchor?
        
        init(continuation: CheckedContinuation<User, Error>, email: String, name: String, manager: PasskeyManager) {
            self.continuation = continuation
            self.email = email
            self.name = name
            self.manager = manager
        }
        
        func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
            return presentationAnchor ?? ASPresentationAnchor()
        }
        
        func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
            Task { @MainActor in
                do {
                    guard let credential = authorization.credential as? ASAuthorizationPlatformPublicKeyCredentialRegistration else {
                        print("❌ Failed to cast credential to registration type")
                        continuation.resume(throwing: PasskeyError.invalidCredential)
                        return
                    }
                    
                    print("✅ Platform credential created successfully!")
                    print("🔑 Credential ID: \(credential.credentialID.base64URLEncodedString().prefix(20))...")
                    
                    // Send attestation to backend for verification
                    let user = try await manager.verifyRegistration(
                        email: email,
                        name: name,
                        credential: credential
                    )
                    
                    continuation.resume(returning: user)
                    
                } catch {
                    print("❌ Error processing credential: \(error)")
                    continuation.resume(throwing: error)
                }
            }
        }
        
        func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
            print("❌ Authorization failed with error: \(error)")
            
            let (logMsg, userMsg) = manager.decodeASAuthorizationError(error)
            print("❌ \(logMsg)")
            
            continuation.resume(throwing: PasskeyError.authorizationFailed(userMsg))
        }
    }
    
    /// Verify the real passkey registration with the backend
    private func verifyRegistration(email: String, name: String, credential: ASAuthorizationPlatformPublicKeyCredentialRegistration) async throws -> User {
        print("📡 Verifying real passkey registration with server...")
        
        let url = URL(string: "\(baseURL)/register/verify")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Prepare attestation response in WebAuthn format
        let attestationResponse: [String: Any] = [
            "id": credential.credentialID.base64URLEncodedString(),
            "rawId": credential.credentialID.base64URLEncodedString(),
            "type": "public-key",
            "response": [
                "attestationObject": credential.rawAttestationObject?.base64URLEncodedString() ?? "",
                "clientDataJSON": credential.rawClientDataJSON.base64URLEncodedString()
            ]
        ]
        
        let body: [String: Any] = [
            "email": email,
            "attestationResponse": attestationResponse
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw PasskeyError.networkError("Invalid response")
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorText = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw PasskeyError.serverError("Server returned \(httpResponse.statusCode): \(errorText)")
        }
        
        let verificationResponse = try JSONDecoder().decode(VerificationResponse.self, from: data)
        
        guard verificationResponse.verified, let user = verificationResponse.user else {
            throw PasskeyError.verificationFailed
        }
        
        print("✅ Real passkey verified by server!")
        return user
    }
    
    // MARK: - Mock Credential Registration (local HTTP)
    
    /// Register with MOCK credentials for local development
    private func registerWithMockCredential(email: String, name: String, options: RegistrationOptions) async throws -> User {
        print("🔧 Creating mock credential data for local development")
        
        let mockData = createMockCredentialData(options: options)
        
        print("📡 Sending mock attestation to server for verification...")
        let user = try await verifyRegistrationWithMockData(
            email: email,
            name: name,
            mockData: mockData,
            challenge: options.challenge
        )
        
        return user
    }
    
    /// Create mock credential data for local development
    private func createMockCredentialData(options: RegistrationOptions) -> MockCredentialData {
        print("🔧 Creating mock credential data")
        
        // Generate a mock credential ID
        let credentialID = Data(UUID().uuidString.utf8)
        
        // Create mock client data JSON
        let clientData: [String: Any] = [
            "type": "webauthn.create",
            "challenge": options.challenge,
            "origin": baseURL,
            "crossOrigin": false
        ]
        
        let clientDataJSON = (try? JSONSerialization.data(withJSONObject: clientData)) ?? Data()
        
        // Create minimal mock attestation object
        let attestationObject: [String: Any] = [
            "fmt": "none",
            "attStmt": [:],
            "authData": Data([0x01, 0x02, 0x03, 0x04]).base64EncodedString()
        ]
        
        let attestationData = (try? JSONSerialization.data(withJSONObject: attestationObject)) ?? Data()
        
        print("✅ Mock credential data created")
        print("⚠️ WARNING: Mock credentials are not secure - development only!")
        
        return MockCredentialData(
            credentialID: credentialID,
            clientDataJSON: clientDataJSON,
            attestationObject: attestationData
        )
    }
    
    /// Verify the registration with mock credential data (local development)
    private func verifyRegistrationWithMockData(email: String, name: String, mockData: MockCredentialData, challenge: String) async throws -> User {
        let url = URL(string: "\(baseURL)/register/verify")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Prepare attestation response with mock data
        let attestationResponse: [String: Any] = [
            "id": mockData.credentialID.base64URLEncodedString(),
            "rawId": mockData.credentialID.base64URLEncodedString(),
            "type": "public-key",
            "response": [
                "attestationObject": mockData.attestationObject.base64URLEncodedString(),
                "clientDataJSON": mockData.clientDataJSON.base64URLEncodedString()
            ]
        ]
        
        let body: [String: Any] = [
            "email": email,
            "attestationResponse": attestationResponse
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw PasskeyError.networkError("Invalid response")
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorText = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw PasskeyError.serverError("Server returned \(httpResponse.statusCode): \(errorText)")
        }
        
        let verificationResponse = try JSONDecoder().decode(VerificationResponse.self, from: data)
        
        guard verificationResponse.verified, let user = verificationResponse.user else {
            throw PasskeyError.verificationFailed
        }
        
        return user
    }
    
    // MARK: - Helper Methods
    
    private func decodeASAuthorizationError(_ error: Error) -> (log: String, userMessage: String) {
        let ns = error as NSError
        var details = "domain=\(ns.domain), code=\(ns.code)"
        if !ns.userInfo.isEmpty {
            details += ", userInfo=\(ns.userInfo)"
        }
        
        var userMsg = ns.localizedDescription
        
        if ns.domain == ASAuthorizationErrorDomain as String {
            if let code = ASAuthorizationError.Code(rawValue: ns.code) {
                switch code {
                case .canceled:
                    userMsg = "Authentication was cancelled. Please try again."
                case .failed:
                    if ns.localizedFailureReason?.contains("webcredentials") == true ||
                       ns.localizedDescription.contains("webcredentials") {
                        userMsg = "Couldn't verify your app ↔︎ domain link (Associated Domains). Make sure Associated Domains Development is enabled in Settings → Developer and that the AASA is reachable."
                    } else {
                        userMsg = "Authentication failed. Please try again."
                    }
                case .invalidResponse:
                    userMsg = "Invalid response from the system."
                case .notHandled:
                    userMsg = "The request wasn't handled."
                case .notInteractive:
                    userMsg = "Authentication requires user interaction."
                @unknown default:
                    break
                }
            }
        }
        
        return ("ASAuthorizationError(\(details))", userMsg)
    }
    
    #if canImport(UIKit)
    /// Get the presentation anchor (window) for iOS
    private func presentationAnchor() -> ASPresentationAnchor? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            print("⚠️ Unable to get presentation anchor - might affect Face ID prompt display")
            return nil
        }
        return window
    }
    #endif
    
    /// Fetch registration options from the backend
    private func fetchRegistrationOptions(email: String, name: String) async throws -> RegistrationOptions {
        let url = URL(string: "\(baseURL)/register/options")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = ["email": email, "name": name]
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw PasskeyError.networkError("Invalid response")
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorText = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw PasskeyError.serverError("Server returned \(httpResponse.statusCode): \(errorText)")
        }
        
        return try JSONDecoder().decode(RegistrationOptions.self, from: data)
    }
    
    // MARK: - Login Flow
    
    /// Login an existing user with their passkey
    /// - Parameter email: User's email address
    /// - Returns: The logged-in user on success
    func loginUser(email: String) async throws -> User {
        print("🔑 Starting login for: \(email)")
        
        isLoading = true
        errorMessage = nil
        
        defer { isLoading = false }
        
        do {
            // Step 1: Request login options from backend
            print("📡 Fetching login options from server...")
            let options = try await fetchLoginOptions(email: email)
            print("✅ Received login options with challenge")
            
            // Step 2: Create authorization request
            print("🔐 Creating assertion request...")
            let assertion = try await createAssertion(options: options)
            print("✅ Assertion created with \(biometricTypeName())")
            
            // Step 3: Verify assertion with backend
            print("📡 Verifying assertion with server...")
            let user = try await verifyAssertion(email: email, assertion: assertion)
            print("✅ Login verified! Welcome back, \(user.name)")
            
            lastLoggedInUser = user
            return user
            
        } catch {
            let errorMsg = "Login fail: \(error.localizedDescription)"
            print("❌ \(errorMsg)")
            errorMessage = errorMsg
            throw error
        }
    }
    
    /// Fetch login options from the backend
    private func fetchLoginOptions(email: String) async throws -> AuthenticationOptions {
        let url = URL(string: "\(baseURL)/login/options")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body = ["email": email]
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw PasskeyError.networkError("Invalid response")
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorText = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw PasskeyError.serverError("Server returned \(httpResponse.statusCode): \(errorText)")
        }
        
        return try JSONDecoder().decode(AuthenticationOptions.self, from: data)
    }
    
    /// Create an assertion using the platform authenticator
    private func createAssertion(options: AuthenticationOptions) async throws -> ASAuthorizationPlatformPublicKeyCredentialAssertion {
        guard let challengeData = Data(base64URLEncoded: options.challenge) else {
            throw PasskeyError.invalidChallenge
        }
        
        let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: rpId)
        let assertionRequest = provider.createCredentialAssertionRequest(challenge: challengeData)
        assertionRequest.userVerificationPreference = .preferred
        
        print("📱 Triggering \(biometricTypeName()) prompt...")
        
        let authController = ASAuthorizationController(authorizationRequests: [assertionRequest])
        
        return try await withCheckedThrowingContinuation { continuation in
            let delegate = AssertionDelegate(continuation: continuation)
            authController.delegate = delegate
            
            #if canImport(UIKit)
            if let presentationAnchor = presentationAnchor() {
                authController.presentationContextProvider = delegate
                delegate.presentationAnchor = presentationAnchor
            }
            #endif
            
            self.assertionDelegate = delegate
            authController.performRequests()
        }
    }
    
    /// Assertion delegate storage
    private var assertionDelegate: AssertionDelegate?
    
    /// Delegation helper for login assertion
    private class AssertionDelegate: NSObject, ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding {
        let continuation: CheckedContinuation<ASAuthorizationPlatformPublicKeyCredentialAssertion, Error>
        var presentationAnchor: ASPresentationAnchor?
        
        init(continuation: CheckedContinuation<ASAuthorizationPlatformPublicKeyCredentialAssertion, Error>) {
            self.continuation = continuation
        }
        
        func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
            return presentationAnchor ?? ASPresentationAnchor()
        }
        
        func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
            guard let assertion = authorization.credential as? ASAuthorizationPlatformPublicKeyCredentialAssertion else {
                continuation.resume(throwing: PasskeyError.invalidCredential)
                return
            }
            continuation.resume(returning: assertion)
        }
        
        func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
            continuation.resume(throwing: error)
        }
    }
    
    /// Verify the assertion with the backend
    private func verifyAssertion(email: String, assertion: ASAuthorizationPlatformPublicKeyCredentialAssertion) async throws -> User {
        let url = URL(string: "\(baseURL)/login/verify")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let assertionResponse: [String: Any] = [
            "id": assertion.credentialID.base64URLEncodedString(),
            "rawId": assertion.credentialID.base64URLEncodedString(),
            "type": "public-key",
            "response": [
                "authenticatorData": assertion.rawAuthenticatorData.base64URLEncodedString(),
                "clientDataJSON": assertion.rawClientDataJSON.base64URLEncodedString(),
                "signature": assertion.signature.base64URLEncodedString(),
                "userHandle": assertion.userID.base64URLEncodedString()
            ]
        ]
        
        let body: [String: Any] = [
            "email": email,
            "assertionResponse": assertionResponse
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw PasskeyError.networkError("Invalid response")
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorText = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw PasskeyError.serverError("Server returned \(httpResponse.statusCode): \(errorText)")
        }
        
        let verificationResponse = try JSONDecoder().decode(VerificationResponse.self, from: data)
        
        guard verificationResponse.verified, let user = verificationResponse.user else {
            throw PasskeyError.verificationFailed
        }
        
        return user
    }
}

// MARK: - Error Types

enum PasskeyError: LocalizedError {
    case biometricNotAvailable(String)
    case invalidChallenge
    case invalidUserId
    case invalidCredential
    case networkError(String)
    case serverError(String)
    case verificationFailed
    case authorizationFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .biometricNotAvailable(let message):
            return "Biometric authentication not available: \(message)"
        case .invalidChallenge:
            return "Invalid challenge from server"
        case .invalidUserId:
            return "Invalid user ID from server"
        case .invalidCredential:
            return "Invalid credential received"
        case .networkError(let message):
            return "Network error: \(message)"
        case .serverError(let message):
            return "Server error: \(message)"
        case .verificationFailed:
            return "Verification failed"
        case .authorizationFailed(let message):
            return message
        }
    }
}

// MARK: - Data Extensions

extension Data {
    /// Initialize Data from a base64url-encoded string
    init?(base64URLEncoded string: String) {
        var base64 = string
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        
        // Add padding if needed
        let remainder = base64.count % 4
        if remainder > 0 {
            base64 += String(repeating: "=", count: 4 - remainder)
        }
        
        guard let data = Data(base64Encoded: base64) else {
            return nil
        }
        self = data
    }
    
    /// Convert Data to base64url-encoded string
    func base64URLEncodedString() -> String {
        return self.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
