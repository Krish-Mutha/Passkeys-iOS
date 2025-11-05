# 🏗️ Architecture & Design

Complete architectural overview of the Passkeys POC, including High-Level Design (HLD), Low-Level Design (LLD), and flow diagrams.

---

## 📑 Table of Contents

1. [System Overview](#system-overview)
2. [High-Level Design (HLD)](#high-level-design-hld)
3. [Low-Level Design (LLD)](#low-level-design-lld)
4. [Flow Diagrams](#flow-diagrams)
5. [Sequence Diagrams](#sequence-diagrams)
6. [Component Details](#component-details)
7. [Data Flow](#data-flow)
8. [Security Architecture](#security-architecture)

---

## System Overview

### Purpose
Demonstrate passwordless authentication using Passkeys (WebAuthn/FIDO2) with biometric verification on iOS devices.

### Technology Stack

```
┌─────────────────────────────────────────────────────────┐
│                     CLIENT (iOS)                        │
│  - Swift 5.9+                                          │
│  - SwiftUI (UI Framework)                             │
│  - AuthenticationServices (Passkey API)               │
│  - LocalAuthentication (Biometrics)                   │
└─────────────────────────────────────────────────────────┘
                           ▼ HTTP/HTTPS
┌─────────────────────────────────────────────────────────┐
│                   SERVER (Node.js)                      │
│  - Node.js 18+                                         │
│  - Express (REST API)                                  │
│  - @simplewebauthn/server (WebAuthn)                  │
│  - In-memory storage (Demo)                           │
└─────────────────────────────────────────────────────────┘
                           ▼ (Optional)
┌─────────────────────────────────────────────────────────┐
│                    TUNNEL (ngrok)                       │
│  - HTTPS proxy for local development                   │
│  - Enables real biometric authentication               │
└─────────────────────────────────────────────────────────┘
```

---

## High-Level Design (HLD)

### System Architecture

```
┌──────────────────────────────────────────────────────────────────┐
│                         iOS Application                          │
│  ┌────────────────┐  ┌─────────────────┐  ┌─────────────────┐  │
│  │  Presentation  │  │   Business      │  │   Data/Network  │  │
│  │     Layer      │  │     Logic       │  │      Layer      │  │
│  │                │  │                 │  │                 │  │
│  │  - SwiftUI     │→ │ - AuthViewModel │→ │ - PasskeyMgr   │  │
│  │    Views       │  │ - State Mgmt    │  │ - URLSession   │  │
│  │  - Animations  │  │ - Validation    │  │ - ASAuth*      │  │
│  └────────────────┘  └─────────────────┘  └─────────────────┘  │
└────────────────────────────────────────────┬─────────────────────┘
                                            │
                                            │ REST API
                                            │ (JSON over HTTP/S)
                                            ▼
┌──────────────────────────────────────────────────────────────────┐
│                        Backend Server                            │
│  ┌────────────────┐  ┌─────────────────┐  ┌─────────────────┐  │
│  │   API Layer    │  │  Business Logic │  │   Data Layer    │  │
│  │                │  │                 │  │                 │  │
│  │  - Express     │→ │ - WebAuthn      │→ │ - In-Memory     │  │
│  │    Routes      │  │   Verification  │  │   Store (Map)   │  │
│  │  - CORS        │  │ - Challenge Mgmt│  │ - User Model    │  │
│  │  - Middleware  │  │ - Crypto Ops    │  │ - Credential    │  │
│  └────────────────┘  └─────────────────┘  └─────────────────┘  │
└──────────────────────────────────────────────────────────────────┘
```

### Component Interaction

```
┌─────────────┐         ┌──────────────┐         ┌─────────────┐
│             │         │              │         │             │
│  iOS Views  │ ◄─────► │ AuthViewModel│ ◄─────► │ PasskeyMgr  │
│  (SwiftUI)  │         │   (MVVM)     │         │  (Manager)  │
│             │         │              │         │             │
└─────────────┘         └──────────────┘         └──────┬──────┘
                                                         │
                        ┌────────────────────────────────┘
                        │
                        ▼
            ┌───────────────────────┐
            │ AuthenticationServices│
            │  - ASAuthorization*   │
            │  - Platform Provider  │
            └───────────┬───────────┘
                        │
                        ▼
            ┌───────────────────────┐
            │  Secure Enclave       │
            │  - Private Key        │
            │  - Biometric Auth     │
            └───────────────────────┘
```

---

## Low-Level Design (LLD)

### iOS App Architecture

#### 1. PasskeyManager (Core Logic)

```
┌─────────────────────────────────────────────────────────┐
│                    PasskeyManager                       │
├─────────────────────────────────────────────────────────┤
│ Properties:                                             │
│  - baseURL: String                                      │
│  - rpId: String                                         │
│  - isLoading: Bool @Published                          │
│  - errorMessage: String? @Published                    │
├─────────────────────────────────────────────────────────┤
│ Registration Methods:                                   │
│  + registerUser(email, name) → User                    │
│  - fetchRegistrationOptions() → RegistrationOptions    │
│  - registerWithRealPasskey() → User                    │
│  - registerWithMockCredential() → User                 │
│  - verifyRegistration() → User                         │
├─────────────────────────────────────────────────────────┤
│ Login Methods:                                          │
│  + loginUser(email) → User                             │
│  - fetchLoginOptions() → AuthenticationOptions         │
│  - createAssertion() → ASAuthorization*                │
│  - verifyAssertion() → User                            │
├─────────────────────────────────────────────────────────┤
│ Helper Methods:                                         │
│  + checkBiometricAvailability() → (Bool, Type, Error?) │
│  + biometricTypeName() → String                        │
│  - decodeASAuthorizationError() → (String, String)     │
├─────────────────────────────────────────────────────────┤
│ Delegates:                                              │
│  - AuthorizationDelegate (Registration)                │
│  - AssertionDelegate (Login)                           │
└─────────────────────────────────────────────────────────┘
```

#### 2. AuthViewModel (State Management)

```
┌─────────────────────────────────────────────────────────┐
│                    AuthViewModel                        │
├─────────────────────────────────────────────────────────┤
│ Properties:                                             │
│  - passkeyManager: PasskeyManager                      │
│  - isAuthenticated: Bool @Published                    │
│  - currentUser: User? @Published                       │
│  - registrationState: RegistrationState @Published     │
│  - loginState: LoginState @Published                   │
├─────────────────────────────────────────────────────────┤
│ Methods:                                                │
│  + register(name, email)                               │
│  + login(email)                                        │
│  + logout()                                            │
│  + checkBiometrics() → (Bool, String)                  │
├─────────────────────────────────────────────────────────┤
│ States:                                                 │
│  - RegistrationState: idle, loading, success, error    │
│  - LoginState: idle, loading, success, error           │
└─────────────────────────────────────────────────────────┘
```

#### 3. View Layer

```
┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│              │    │              │    │              │
│ ContentView  │───►│ RegisterView │    │  LoginView   │
│  (Router)    │    │              │    │              │
│              │    └──────────────┘    └──────────────┘
└──────┬───────┘            │                   │
       │                    └───────┬───────────┘
       │                            │
       ▼                            ▼
┌──────────────┐          ┌──────────────────┐
│              │          │                  │
│  HomeView    │          │  AuthViewModel   │
│              │          │  @StateObject    │
└──────────────┘          └──────────────────┘
```

### Backend Architecture

#### 1. Server Structure

```
┌─────────────────────────────────────────────────────────┐
│                       server.js                         │
├─────────────────────────────────────────────────────────┤
│ Configuration:                                          │
│  - NGROK_URL (env)                                     │
│  - RP_NAME, RP_ID, ORIGIN                              │
│  - Auto-detect production vs development               │
├─────────────────────────────────────────────────────────┤
│ Data Structures:                                        │
│  - users: Map<email, User>                             │
│  - challenges: Map<challenge, ChallengeData>           │
├─────────────────────────────────────────────────────────┤
│ Endpoints:                                              │
│  POST /register/options  → Generate registration       │
│  POST /register/verify   → Verify attestation          │
│  POST /login/options     → Generate authentication     │
│  POST /login/verify      → Verify assertion            │
│  GET  /health            → Health check                │
│  GET  /users             → List users (debug)          │
│  DELETE /users/:email    → Delete user (debug)         │
│  GET  /.well-known/...   → AASA file                   │
└─────────────────────────────────────────────────────────┘
```

#### 2. Data Models

```javascript
// User Model
{
  id: String,              // Base64URL encoded user ID
  email: String,           // User email (unique key)
  name: String,            // Display name
  passkeys: [              // Array of registered passkeys
    {
      credentialID: String,        // Base64URL
      credentialPublicKey: String, // Base64URL
      counter: Number,             // Signature counter
      createdAt: String            // ISO timestamp
    }
  ],
  registered: Boolean      // Full registration complete?
}

// Challenge Data
{
  email: String,
  name: String?,
  userId: String?,
  type: 'register' | 'login',
  timestamp: Number
}
```

---

## Flow Diagrams

### Overall System Flow

```
┌─────────┐
│  Start  │
└────┬────┘
     │
     ▼
┌─────────────────┐
│ User Opens App  │
└────┬────────────┘
     │
     ▼
┌─────────────────────┐
│ Check Auth State    │
└────┬────────────────┘
     │
     ├─ Authenticated ──────────────────┐
     │                                   ▼
     │                          ┌────────────────┐
     │                          │   Home View    │
     │                          └────────────────┘
     │
     └─ Not Authenticated ───────────────┐
                                         ▼
                                ┌─────────────────┐
                                │  Welcome View   │
                                │  (Tab View)     │
                                └────┬────────────┘
                                     │
                    ┌────────────────┴────────────────┐
                    │                                 │
                    ▼                                 ▼
            ┌───────────────┐               ┌───────────────┐
            │ Register Tab  │               │  Login Tab    │
            └───────────────┘               └───────────────┘
```

### Registration Flow (Detailed)

```
┌──────────────────────────────────────────────────────────────────┐
│                      REGISTRATION FLOW                           │
└──────────────────────────────────────────────────────────────────┘

iOS App                Backend                    Secure Enclave
   │                      │                              │
   │ 1. Enter name/email  │                              │
   ├─────────────────────►│                              │
   │ POST /register/options                              │
   │                      │                              │
   │                      │ 2. Generate challenge        │
   │                      │    Generate user ID          │
   │                      │    Create options            │
   │                      │                              │
   │ 3. Return options    │                              │
   │◄─────────────────────┤                              │
   │ {challenge, user, rp}│                              │
   │                      │                              │
   │ 4. Detect mode       │                              │
   │    HTTPS? → Real     │                              │
   │    HTTP? → Mock      │                              │
   │                      │                              │
   ├─ REAL FACE ID PATH ─┴──────────────────────────────┤
   │                                                     │
   │ 5. Create ASAuthorization request                  │
   │    with challenge + userID                         │
   │                                                     │
   │ 6. Trigger Face ID                                 │
   ├────────────────────────────────────────────────────►│
   │                                           7. Verify │
   │                                              User   │
   │                                                     │
   │ 8. Generate key pair                               │
   │    Sign attestation                                │
   │    (Private key stays in enclave)                  │
   │◄────────────────────────────────────────────────────┤
   │ Credential + Signature                             │
   │                                                     │
   │ 9. POST /register/verify                           │
   ├─────────────────────►│                             │
   │ {attestation, clientData}                          │
   │                      │                             │
   │                      │ 10. Verify attestation      │
   │                      │     Verify signature        │
   │                      │     Extract public key      │
   │                      │     Store credential        │
   │                      │                             │
   │ 11. Return success   │                             │
   │◄─────────────────────┤                             │
   │ {verified: true, user}                             │
   │                      │                             │
   │ 12. Navigate to Home │                             │
   │                      │                             │
   ▼                      ▼                             ▼

┌──────────────────────────────────────────────────────────────────┐
│                    MOCK CREDENTIAL PATH                          │
└──────────────────────────────────────────────────────────────────┘

   │ 5. Generate mock data                              │
   │    - Random credential ID                          │
   │    - Fake clientDataJSON                           │
   │    - Fake attestationObject                        │
   │                                                     │
   │ 6. POST /register/verify (mock)                    │
   ├─────────────────────►│                             │
   │                      │                             │
   │                      │ 7. Detect mock (small size) │
   │                      │    Skip full verification   │
   │                      │    Accept for development   │
   │                      │                             │
   │ 8. Return success    │                             │
   │◄─────────────────────┤                             │
```

### Login Flow (Detailed)

```
┌──────────────────────────────────────────────────────────────────┐
│                         LOGIN FLOW                               │
└──────────────────────────────────────────────────────────────────┘

iOS App                Backend                    Secure Enclave
   │                      │                              │
   │ 1. Enter email       │                              │
   ├─────────────────────►│                              │
   │ POST /login/options  │                              │
   │                      │                              │
   │                      │ 2. Find user                 │
   │                      │    Get stored credentials    │
   │                      │    Generate challenge        │
   │                      │                              │
   │ 3. Return options    │                              │
   │◄─────────────────────┤                              │
   │ {challenge, allowCredentials}                       │
   │                      │                              │
   │ 4. Create assertion request                         │
   │    with challenge                                   │
   │                      │                              │
   │ 5. Trigger Face ID   │                              │
   ├────────────────────────────────────────────────────►│
   │                                           6. Verify │
   │                                              User   │
   │                                                     │
   │ 7. Sign challenge with private key                 │
   │    (Private key never leaves enclave)              │
   │◄────────────────────────────────────────────────────┤
   │ Assertion + Signature                              │
   │                                                     │
   │ 8. POST /login/verify                              │
   ├─────────────────────►│                             │
   │ {assertion, signature}                             │
   │                      │                             │
   │                      │ 9. Get stored public key    │
   │                      │    Verify signature         │
   │                      │    Validate challenge       │
   │                      │    Check counter            │
   │                      │                             │
   │ 10. Return success   │                             │
   │◄─────────────────────┤                             │
   │ {verified: true, user}                             │
   │                      │                             │
   │ 11. Navigate to Home │                             │
   │                      │                             │
   ▼                      ▼                             ▼
```

---

## Sequence Diagrams

### Registration Sequence (Real Face ID)

```
User    RegisterView    AuthViewModel    PasskeyManager    Backend    SecureEnclave
 │           │               │                 │              │             │
 │ Enter     │               │                 │              │             │
 │ details   │               │                 │              │             │
 ├──────────►│               │                 │              │             │
 │           │ Tap Register  │                 │              │             │
 │           ├──────────────►│                 │              │             │
 │           │               │ register()      │              │             │
 │           │               ├────────────────►│              │             │
 │           │               │                 │ POST options │             │
 │           │               │                 ├─────────────►│             │
 │           │               │                 │              │ Generate    │
 │           │               │                 │              │ challenge   │
 │           │               │                 │◄─────────────┤             │
 │           │               │                 │ options      │             │
 │           │               │                 │              │             │
 │           │               │                 │ ASAuthorization            │
 │           │               │                 ├──────────────────────────►│
 │           │               │                 │              │  Face ID   │
 │           │ Face ID prompt│                 │              │  Verify    │
 │◄──────────┴───────────────┴─────────────────┴──────────────┴────────────┤
 │                                                                   │
 │ Look at iPhone                                                    │
 ├──────────────────────────────────────────────────────────────────►│
 │                                                            │
 │                                                  Generate  │
 │                                                  key pair  │
 │                                                  Sign data │
 │◄──────────────────────────────────────────────────────────┤
 │           │               │                 │ Credential   │             │
 │           │               │                 │◄─────────────┴─────────────┤
 │           │               │                 │              │             │
 │           │               │                 │ POST verify  │             │
 │           │               │                 ├─────────────►│             │
 │           │               │                 │              │ Verify      │
 │           │               │                 │              │ Store key   │
 │           │               │                 │◄─────────────┤             │
 │           │               │                 │ success      │             │
 │           │               │◄────────────────┤              │             │
 │           │               │ User            │              │             │
 │           │◄──────────────┤                 │              │             │
 │           │ Success       │                 │              │             │
 │◄──────────┤               │                 │              │             │
 │ Navigate  │               │                 │              │             │
 │ to Home   │               │                 │              │             │
```

### Login Sequence

```
User    LoginView    AuthViewModel    PasskeyManager    Backend    SecureEnclave
 │         │              │                 │              │             │
 │ Enter   │              │                 │              │             │
 │ email   │              │                 │              │             │
 ├────────►│              │                 │              │             │
 │         │ Tap Login    │                 │              │             │
 │         ├─────────────►│                 │              │             │
 │         │              │ login()         │              │             │
 │         │              ├────────────────►│              │             │
 │         │              │                 │ POST options │             │
 │         │              │                 ├─────────────►│             │
 │         │              │                 │              │ Find user   │
 │         │              │                 │              │ Get creds   │
 │         │              │                 │◄─────────────┤             │
 │         │              │                 │ challenge    │             │
 │         │              │                 │              │             │
 │         │              │                 │ ASAuthorization            │
 │         │              │                 ├──────────────────────────►│
 │         │ Face ID      │                 │              │  Face ID   │
 │◄────────┴──────────────┴─────────────────┴──────────────┴────────────┤
 │                                                                  │
 │ Authenticate                                                     │
 ├─────────────────────────────────────────────────────────────────►│
 │                                                           │
 │                                                  Sign     │
 │                                                  challenge│
 │◄──────────────────────────────────────────────────────────┤
 │         │              │                 │ Assertion    │             │
 │         │              │                 │◄─────────────┴─────────────┤
 │         │              │                 │              │             │
 │         │              │                 │ POST verify  │             │
 │         │              │                 ├─────────────►│             │
 │         │              │                 │              │ Verify sig  │
 │         │              │                 │◄─────────────┤             │
 │         │              │                 │ success      │             │
 │         │              │◄────────────────┤              │             │
 │         │              │ User            │              │             │
 │         │◄─────────────┤                 │              │             │
 │         │ Success      │                 │              │             │
 │◄────────┤              │                 │              │             │
 │ Navigate│              │                 │              │             │
 │ to Home │              │                 │              │             │
```

---

## Component Details

### 1. iOS Components

#### PasskeyManager Responsibilities
- **Network Communication**: HTTP/HTTPS requests to backend
- **WebAuthn Bridge**: Convert backend challenges to iOS API calls
- **Credential Management**: Handle ASAuthorization requests/responses
- **Mode Detection**: Automatic HTTPS (real) vs HTTP (mock) detection
- **Error Handling**: Translate system errors to user-friendly messages

#### AuthViewModel Responsibilities
- **State Management**: Track authentication state across the app
- **UI Logic**: Handle loading states, errors, success messages
- **Navigation**: Trigger navigation based on auth state
- **Validation**: Input validation before calling manager

#### Views Responsibilities
- **RegisterView**: Registration form, input validation, trigger registration
- **LoginView**: Login form, trigger authentication
- **HomeView**: Display authenticated user info, logout
- **ContentView**: Navigation coordinator, route based on auth state

### 2. Backend Components

#### Express Middleware
- **CORS**: Allow cross-origin requests from iOS app
- **JSON Parser**: Parse JSON request bodies
- **Error Handler**: Catch and format errors

#### WebAuthn Logic
- **Challenge Generation**: Cryptographically secure random challenges
- **Attestation Verification**: Verify registration credentials
- **Assertion Verification**: Verify authentication signatures
- **Public Key Storage**: Store and retrieve user public keys
- **Counter Management**: Prevent replay attacks

#### Data Management
- **User Storage**: In-memory Map (email → User)
- **Challenge Storage**: Temporary storage for verification
- **Credential Storage**: Public keys and metadata

---

## Data Flow

### Registration Data Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                    REGISTRATION DATA FLOW                       │
└─────────────────────────────────────────────────────────────────┘

1. OPTIONS REQUEST
   iOS → Backend
   ────────────────────────────────────────────────────
   {
     "email": "user@example.com",
     "name": "John Doe"
   }

2. OPTIONS RESPONSE
   Backend → iOS
   ────────────────────────────────────────────────────
   {
     "challenge": "ZXhhbXBsZS1jaGFsbGVuZ2U",
     "rp": {
       "name": "Passkey Demo",
       "id": "example.ngrok.io"
     },
     "user": {
       "id": "dXNlci1pZA",
       "name": "user@example.com",
       "displayName": "John Doe"
     },
     "pubKeyCredParams": [
       {"alg": -7, "type": "public-key"},
       {"alg": -257, "type": "public-key"}
     ],
     "timeout": 60000,
     "attestation": "none",
     "authenticatorSelection": {
       "authenticatorAttachment": "platform",
       "residentKey": "preferred",
       "userVerification": "preferred"
     }
   }

3. CREDENTIAL CREATION (iOS Secure Enclave)
   - Generate key pair (P-256 or RSA)
   - Private key stored in Secure Enclave
   - Create attestation object
   - Sign with private key

4. ATTESTATION REQUEST
   iOS → Backend
   ────────────────────────────────────────────────────
   {
     "email": "user@example.com",
     "attestationResponse": {
       "id": "Y3JlZGVudGlhbC1pZA",
       "rawId": "Y3JlZGVudGlhbC1pZA",
       "type": "public-key",
       "response": {
         "clientDataJSON": "eyJ0eXBlIjoid2ViYXV0aG4uY3JlYXRlIi...",
         "attestationObject": "o2NmbXRkbm9uZWdhdHRTdG10oGhhdXRo..."
       }
     }
   }

5. VERIFICATION & STORAGE
   Backend Processing:
   ────────────────────────────────────────────────────
   - Decode base64url data
   - Parse CBOR attestation object
   - Verify authenticator data
   - Extract public key (COSE format)
   - Validate challenge match
   - Store: {credentialID, publicKey, counter}

6. SUCCESS RESPONSE
   Backend → iOS
   ────────────────────────────────────────────────────
   {
     "verified": true,
     "user": {
       "id": "dXNlci1pZA",
       "email": "user@example.com",
       "name": "John Doe"
     }
   }
```

### Login Data Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                      LOGIN DATA FLOW                            │
└─────────────────────────────────────────────────────────────────┘

1. OPTIONS REQUEST
   iOS → Backend
   ────────────────────────────────────────────────────
   {
     "email": "user@example.com"
   }

2. OPTIONS RESPONSE
   Backend → iOS
   ────────────────────────────────────────────────────
   {
     "challenge": "bmV3LWNoYWxsZW5nZQ",
     "rpId": "example.ngrok.io",
     "timeout": 60000,
     "userVerification": "preferred",
     "allowCredentials": [
       {
         "id": "Y3JlZGVudGlhbC1pZA",
         "type": "public-key",
         "transports": ["internal"]
       }
     ]
   }

3. ASSERTION CREATION (iOS Secure Enclave)
   - Load private key from Secure Enclave
   - Sign challenge with private key
   - Create assertion

4. ASSERTION REQUEST
   iOS → Backend
   ────────────────────────────────────────────────────
   {
     "email": "user@example.com",
     "assertionResponse": {
       "id": "Y3JlZGVudGlhbC1pZA",
       "rawId": "Y3JlZGVudGlhbC1pZA",
       "type": "public-key",
       "response": {
         "clientDataJSON": "eyJ0eXBlIjoid2ViYXV0aG4uZ2V0Ii...",
         "authenticatorData": "SZYN5YgOjGh0NBcPZHZgW4...",
         "signature": "MEYCIQDaG7k8Y6P...",
         "userHandle": "dXNlci1pZA"
       }
     }
   }

5. VERIFICATION
   Backend Processing:
   ────────────────────────────────────────────────────
   - Load stored public key
   - Verify signature using public key
   - Validate challenge match
   - Check signature counter (prevent replay)
   - Update counter

6. SUCCESS RESPONSE
   Backend → iOS
   ────────────────────────────────────────────────────
   {
     "verified": true,
     "user": {
       "id": "dXNlci1pZA",
       "email": "user@example.com",
       "name": "John Doe"
     }
   }
```

---

## Security Architecture

### Cryptographic Operations

```
┌─────────────────────────────────────────────────────────────────┐
│                   CRYPTOGRAPHIC FLOW                            │
└─────────────────────────────────────────────────────────────────┘

REGISTRATION:
─────────────
1. Backend generates random challenge (32 bytes)
2. iOS Secure Enclave generates key pair:
   - Algorithm: ECDSA with P-256 curve (or RSA-2048)
   - Private Key: Stored in Secure Enclave (never exported)
   - Public Key: Exported and sent to backend

3. iOS creates attestation:
   - Hash challenge → SHA-256
   - Sign hash with private key → ECDSA signature
   - Package: {publicKey, signature, challenge}

4. Backend verification:
   - Extract public key from attestation
   - Verify signature matches public key
   - Store public key for future authentications


LOGIN:
──────
1. Backend generates new random challenge
2. iOS loads private key from Secure Enclave
3. iOS signs challenge:
   - Hash challenge → SHA-256
   - Sign hash with private key → ECDSA signature

4. Backend verification:
   - Load stored public key
   - Verify signature using public key
   - Signature valid = authentication successful
```

### Security Guarantees

```
┌─────────────────────────────────────────────────────────────────┐
│                     SECURITY PROPERTIES                         │
└─────────────────────────────────────────────────────────────────┘

1. PRIVATE KEY SECURITY
   ✅ Never leaves Secure Enclave
   ✅ Cannot be extracted or exported
   ✅ Protected by biometric authentication
   ✅ Hardware-backed key storage

2. PHISHING RESISTANCE
   ✅ Origin binding (domain-specific)
   ✅ Challenge-response (prevents replay)
   ✅ Public key cryptography

3. BIOMETRIC AUTHENTICATION
   ✅ Local verification (not sent to server)
   ✅ Hardware-backed (Face ID / Touch ID)
   ✅ Required for key access

4. REPLAY ATTACK PREVENTION
   ✅ Single-use challenges
   ✅ Signature counter validation
   ✅ Timestamp validation

5. MAN-IN-THE-MIDDLE PROTECTION
   ✅ HTTPS (ngrok mode)
   ✅ Origin validation
   ✅ Certificate pinning (optional enhancement)
```

### Associated Domains Security

```
┌─────────────────────────────────────────────────────────────────┐
│              ASSOCIATED DOMAINS (iOS Security)                  │
└─────────────────────────────────────────────────────────────────┘

Purpose: Verify app ↔ domain relationship

Flow:
─────
1. App declares: webcredentials:example.ngrok.io
2. iOS fetches: https://example.ngrok.io/.well-known/apple-app-site-association
3. Verifies app ID matches: 4JX55MZ9G5.com.PasskeysPOC.test
4. If match: Allow WebAuthn for this domain
5. If no match: Block (security error)

Security Benefits:
──────────────────
✅ Prevents unauthorized apps from using credentials
✅ Ensures domain ownership
✅ Protects against app spoofing

Requirements:
─────────────
- HTTPS with valid certificate
- Proper AASA file at /.well-known/
- Correct app ID in AASA file
- Associated Domains capability in Xcode
```

---

## Performance Considerations

### iOS App Performance

```
Operation                    Time          Notes
──────────────────────────────────────────────────────────────
Face ID prompt              1-2s          User interaction time
Key generation (register)   0.1-0.5s      Hardware accelerated
Signature creation (login)  0.05-0.1s     Hardware accelerated
Network request             0.1-2s        Depends on connection
Total registration          3-5s          Mostly user interaction
Total login                 2-4s          Mostly user interaction
```

### Backend Performance

```
Operation                    Time          Notes
──────────────────────────────────────────────────────────────
Generate challenge          0.01ms        Crypto.randomBytes
Generate options            0.1-1ms       SimpleWebAuthn
Verify attestation          10-50ms       CBOR parsing + crypto
Verify assertion            5-20ms        Signature verification
Database lookup (memory)    0.01ms        Map.get()
Total request handling      20-100ms      Very fast
```

### Scalability Notes

- Current: In-memory storage (single instance)
- Production: Add Redis/PostgreSQL for persistence
- Production: Add session management with JWT
- Production: Add rate limiting
- Production: Add request queuing for high load

---

## Error Handling

### Error Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                       ERROR HANDLING                            │
└─────────────────────────────────────────────────────────────────┘

iOS PasskeyManager
──────────────────
1. Catch all errors in async functions
2. Decode system errors (ASAuthorizationError)
3. Create user-friendly messages
4. Publish to @Published errorMessage
5. Views display alert

Backend
───────
1. Try-catch around all operations
2. Log errors with timestamp
3. Return appropriate HTTP status code
4. Include error message in JSON response

Error Types:
────────────
- Network errors (connection failed)
- Validation errors (invalid email)
- Authorization errors (Face ID failed)
- Verification errors (signature invalid)
- System errors (biometric unavailable)
```

---

## Future Enhancements

### Potential Improvements

1. **Persistence**
   - Add database (PostgreSQL/MongoDB)
   - Store users permanently
   - Session management with JWT

2. **Multi-device Support**
   - iCloud Keychain sync
   - Register multiple devices
   - Device management UI

3. **Advanced Features**
   - Account recovery
   - Passkey export/import
   - Conditional UI (autofill)

4. **Security Enhancements**
   - Certificate pinning
   - Request signing
   - Rate limiting
   - Audit logging

5. **UX Improvements**
   - Loading animations
   - Better error messages
   - Onboarding tutorial
   - Success celebrations

---

## Conclusion

This architecture provides:
- ✅ Clean separation of concerns
- ✅ Scalable design
- ✅ Security by design
- ✅ Testable components
- ✅ Production-ready patterns

The system demonstrates modern passwordless authentication using industry-standard WebAuthn protocol with iOS-native biometric authentication.

---

**For implementation details, see [SETUP.md](./SETUP.md)**

