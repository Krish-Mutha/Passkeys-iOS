# 🔐 Passkeys POC - iOS WebAuthn Demo

Complete proof-of-concept demonstrating **passwordless authentication** using **Passkeys** (WebAuthn/FIDO2) with biometric verification on iOS.

## 🎯 What This Is

A fully functional demo of modern passwordless authentication featuring:
- ✅ **Face ID / Touch ID** biometric authentication
- ✅ **SwiftUI** native iOS interface  
- ✅ **Node.js + Express** backend with WebAuthn
- ✅ **Two modes**: Quick demo (mock) or real biometrics (ngrok)
- ✅ Complete end-to-end working example

## 🚀 Quick Start

### Option 1: Mock Mode (5 minutes)
Fast demo with mock credentials - perfect for understanding the flow.

```bash
cd passkey-server && npm install && npm start
# Then run in Xcode on your iPhone
```

### Option 2: Real Face ID (15 minutes) ⭐ RECOMMENDED
Full experience with actual biometric authentication.

```bash
ngrok http 3000  # Terminal 1
NGROK_URL=https://YOUR_URL.ngrok-free.dev npm start  # Terminal 2
# Update iOS app config → Run in Xcode
```

**📖 Detailed Instructions**: See [SETUP.md](./SETUP.md)

## 📚 Documentation

| Document | Description |
|----------|-------------|
| **[SETUP.md](./SETUP.md)** | Complete setup guide with both mock and real Face ID modes |
| **[ARCHITECTURE.md](./ARCHITECTURE.md)** | System design, HLD, LLD, flow diagrams, sequence diagrams |
| **[TROUBLESHOOTING.md](./TROUBLESHOOTING.md)** | Common issues and solutions |

## 💡 What are Passkeys?

Passkeys replace passwords with public-key cryptography and biometric authentication:

- ✅ **Phishing-resistant** - Credentials are domain-specific
- ✅ **Secure** - Private keys never leave Secure Enclave
- ✅ **Easy** - No passwords to remember
- ✅ **Fast** - Sign in with Face ID/Touch ID

## 📁 Project Structure

```
PasskeysPOC/
├── PasskeysPOC/                  # iOS SwiftUI App
│   ├── PasskeyManager.swift      # ⭐ Core WebAuthn logic
│   ├── AuthViewModel.swift       # MVVM state management
│   ├── RegisterView.swift        # Registration UI
│   ├── LoginView.swift           # Login UI
│   ├── HomeView.swift            # Authenticated screen
│   └── ContentView.swift         # Navigation router
│
├── passkey-server/               # Node.js Backend
│   ├── server.js                 # ⭐ Express + WebAuthn API
│   └── package.json              # Dependencies
│
├── SETUP.md                      # 📖 Setup instructions (start here!)
├── ARCHITECTURE.md               # 🏗️ System design & diagrams
├── TROUBLESHOOTING.md            # 🔧 Common issues
└── README.md                     # This file
```

## 🔄 Authentication Flows

### Registration Flow

```mermaid
sequenceDiagram
    participant User
    participant iOS App
    participant Face ID
    participant Backend

    User->>iOS App: Enter name & email
    iOS App->>Backend: POST /register/options
    Backend-->>iOS App: Challenge + registration options
    iOS App->>Face ID: Trigger biometric prompt
    Face ID-->>iOS App: Biometric verified
    iOS App->>iOS App: Generate passkey credential
    iOS App->>Backend: POST /register/verify (attestation)
    Backend->>Backend: Verify attestation
    Backend-->>iOS App: Registration successful
    iOS App->>User: Show success message
```

**Steps:**

1. User enters **name** and **email** in `RegisterView`
2. App calls backend `/register/options` to get a challenge
3. App triggers **Face ID / Touch ID** prompt via `ASAuthorization`
4. User authenticates with biometrics
5. iOS creates a **passkey credential** tied to the device
6. App sends attestation to backend `/register/verify`
7. Backend verifies and stores the credential
8. User is registered and logged in

### Login Flow

```mermaid
sequenceDiagram
    participant User
    participant iOS App
    participant Face ID
    participant Backend

    User->>iOS App: Enter email
    iOS App->>Backend: POST /login/options
    Backend-->>iOS App: Challenge + allowed credentials
    iOS App->>Face ID: Trigger biometric prompt
    Face ID-->>iOS App: Biometric verified
    iOS App->>iOS App: Sign challenge with passkey
    iOS App->>Backend: POST /login/verify (assertion)
    Backend->>Backend: Verify assertion
    Backend-->>iOS App: Login successful
    iOS App->>User: Navigate to HomeView
```

**Steps:**

1. User enters **email** in `LoginView`
2. App calls backend `/login/options` to get a challenge
3. App triggers **Face ID / Touch ID** prompt
4. User authenticates with biometrics
5. iOS signs the challenge using the stored passkey
6. App sends assertion to backend `/login/verify`
7. Backend verifies the signature
8. User is logged in and sees `HomeView`

## 🏗️ Architecture

### iOS App Architecture (MVVM)

```
┌─────────────────────────────────────────┐
│           SwiftUI Views                 │
│  RegisterView | LoginView | HomeView    │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│          AuthViewModel                  │
│  (State Management + Validation)        │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│        PasskeyManager                   │
│  (WebAuthn + AuthenticationServices)    │
└──────────────┬──────────────────────────┘
               │
               ▼
┌─────────────────────────────────────────┐
│          Node.js Backend                │
│    (Challenge/Response Verification)    │
└─────────────────────────────────────────┘
```

### Key Components

#### 1. **PasskeyManager.swift**

The bridge between iOS and WebAuthn backend. Handles:

- **Biometric availability checks** using `LocalAuthentication`
- **Registration** with `ASAuthorizationPlatformPublicKeyCredentialProvider`
- **Login** with credential assertions
- **Network communication** with backend
- **Base64url encoding/decoding** for WebAuthn data

Key methods:
- `registerUser(email:name:)` → Registers new passkey
- `loginUser(email:)` → Authenticates with existing passkey
- `checkBiometricAvailability()` → Checks Face ID / Touch ID

#### 2. **AuthViewModel.swift**

SwiftUI view model managing:

- **Authentication state** (`currentUser`, `isAuthenticated`)
- **Loading and error states** for UI feedback
- **Input validation** (email format, empty fields)
- **Error handling** with user-friendly messages
- **Logout functionality**

#### 3. **Views**

- **ContentView.swift** - Navigation coordinator (shows WelcomeView or HomeView)
- **RegisterView.swift** - Registration form with biometric prompt
- **LoginView.swift** - Login form with biometric authentication
- **HomeView.swift** - Protected screen after successful auth

#### 4. **Backend (server.js)**

Express server with endpoints:

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/register/options` | POST | Generate registration challenge |
| `/register/verify` | POST | Verify attestation response |
| `/login/options` | POST | Generate authentication challenge |
| `/login/verify` | POST | Verify assertion response |
| `/users` | GET | Debug: List all users |
| `/users/:email` | DELETE | Debug: Delete user |
| `/health` | GET | Health check |

## 🛠️ Requirements

### iOS App

- **Xcode 15+** (with iOS 17+ SDK)
- **Swift 5.9+**
- **Physical iPhone** with Face ID or Touch ID
- **iOS 17+** on device

⚠️ **Important:** Simulator does not support biometric authentication. You must use a physical device.

### Backend

- **Node.js 18+**
- **npm** or **yarn**

### Network

- Both iPhone and Mac must be on the **same WiFi network**
- Mac firewall must allow incoming connections on port 3000

## 🚀 Quick Start

### 1. Start the Backend

```bash
# Navigate to backend folder
cd passkey-server

# Install dependencies
npm install

# Start server
npm start
```

The server will start on `http://0.0.0.0:3000`.

You should see:
```
🚀 Passkey Demo Server Running
📍 Local:   http://localhost:3000
📍 Network: http://0.0.0.0:3000
```

### 2. Find Your Mac's Local IP

```bash
# macOS
ipconfig getifaddr en0

# Example output: 192.168.1.100
```

### 3. Update iOS App Configuration

Open `PasskeyManager.swift` and update the `baseURL`:

```swift
private let baseURL = "http://192.168.1.100:3000"  // Replace with your IP
```

### 4. Run on Physical iPhone

1. Connect iPhone to Mac via USB or WiFi
2. Select your device in Xcode (top bar)
3. Press **⌘ + R** to build and run
4. Allow the app to install on your device

### 5. Test the Flow

1. **Register:**
   - Tap "Register" tab
   - Enter name and email
   - Tap "Register with Face ID"
   - Authenticate with Face ID / Touch ID
   - See success message

2. **Logout:**
   - Tap "Sign Out" on Home screen

3. **Login:**
   - Tap "Sign In" tab
   - Enter the same email
   - Tap "Sign in with Face ID"
   - Authenticate with biometrics
   - Back to Home screen!

## 📱 Screenshots & Features

### RegisterView

- Modern, intuitive registration form
- Real-time input validation
- Biometric availability status
- Info card explaining how passkeys work
- Loading states during registration

### LoginView

- Simple email-only login (no password!)
- Biometric authentication prompt
- Security benefits highlighted
- Error handling with helpful messages

### HomeView

- Welcome message with user details
- Account information card
- Passkey benefits explanation
- Secure logout with confirmation

## 🔐 Security Features

This demo implements industry-standard security practices:

### ✅ Implemented

- **WebAuthn/FIDO2** standard authentication
- **Public-key cryptography** (credentials never leave device)
- **Biometric verification** required for all operations
- **Challenge-response** protocol (prevents replay attacks)
- **Credential isolation** per relying party
- **User verification** enforced on authenticator

### ⚠️ Demo Limitations

This is a **proof-of-concept** and should NOT be used in production:

- ❌ No HTTPS (required for production WebAuthn)
- ❌ In-memory storage (no database persistence)
- ❌ No session management / JWT tokens
- ❌ No rate limiting
- ❌ Simplified error handling
- ❌ Single credential per user (production should support multiple)

## 🐛 Troubleshooting

### Face ID Prompt Doesn't Appear

**Solution:**
- Ensure you're using a **physical device** (not simulator)
- Check Face ID is enabled: Settings → Face ID & Passcode
- Grant app permission if prompted

### Network Error / Cannot Connect to Server

**Solutions:**
1. Verify Mac and iPhone are on the **same WiFi**
2. Check server is running: `curl http://localhost:3000/health`
3. Verify IP address in `PasskeyManager.swift` is correct
4. Check Mac firewall settings (allow port 3000)
5. Try Mac's IP: `ipconfig getifaddr en0`

### "User already exists" Error

**Solution:**
```bash
# Delete the user via backend
curl -X DELETE http://localhost:3000/users/john@example.com

# Or restart the server (clears in-memory storage)
```

### "Challenge not found" Error

**Solution:**
- Backend challenge expired (restart registration)
- Server was restarted between steps
- Just retry the operation

### Build Errors in Xcode

**Solutions:**
- Clean build folder: **Shift + ⌘ + K**
- Ensure iOS Deployment Target is 17.0+
- Check all files are added to the target
- Verify Swift version: Xcode → Preferences → Locations

## 📚 Key Concepts Explained

### WebAuthn

Web Authentication API (WebAuthn) is a web standard for secure authentication. It uses public-key cryptography where:

- **Private key** stays on the device (never transmitted)
- **Public key** is stored on the server
- Authentication proves possession of private key without revealing it

### Passkeys

Apple's implementation of WebAuthn credentials that sync across devices via iCloud Keychain. In this demo, we use **platform authenticators** (Face ID / Touch ID) that don't sync.

### Challenge-Response

1. Server generates random **challenge** (nonce)
2. Client signs challenge with **private key**
3. Server verifies signature with stored **public key**
4. Prevents replay attacks (each challenge is single-use)

### Base64url Encoding

WebAuthn uses base64url (not standard base64) for binary data:
- `+` → `-`
- `/` → `_`
- No padding (`=`)

See `Data` extensions in `PasskeyManager.swift`.

## 📖 Key Concepts

### WebAuthn / FIDO2
Standard for passwordless authentication using public-key cryptography. Browser/app generates a key pair: private key stays on device, public key sent to server.

### Passkeys
Apple's implementation of WebAuthn, integrated with Face ID/Touch ID and iCloud Keychain for cross-device sync.

### Secure Enclave
Hardware-isolated processor in iOS devices that stores private keys. Keys cannot be extracted, only used for signing.

### Relying Party (RP)
The server/application requesting authentication. Identified by domain name (e.g., `example.com`).

### Challenge-Response
Server sends random challenge → Client signs with private key → Server verifies signature with public key. Prevents replay attacks.

**More details**: See [ARCHITECTURE.md](./ARCHITECTURE.md)

## ⚡ Features

- ✅ **Complete WebAuthn implementation** following W3C standards
- ✅ **Real biometric authentication** (Face ID/Touch ID)
- ✅ **Secure key storage** in iOS Secure Enclave
- ✅ **Two modes**: Quick demo or production-like setup
- ✅ **Clean architecture**: MVVM pattern, separation of concerns
- ✅ **Comprehensive logging** for debugging
- ✅ **Error handling** with user-friendly messages
- ✅ **Well-documented** code and setup

## 🧪 Testing

### Test Registration
1. Run the app on your iPhone
2. Go to Register tab
3. Enter name and email
4. Tap "Register with Face ID"
5. Authenticate (Face ID shown in real mode)
6. See success message

### Test Login
1. Tap "Sign Out"
2. Go to Sign In tab
3. Enter email
4. Tap "Sign in with Face ID"
5. Authenticate with Face ID
6. Welcome back!

### Backend API Testing
```bash
# Health check
curl http://localhost:3000/health

# List users (debug)
curl http://localhost:3000/users

# Delete user (debug)
curl -X DELETE http://localhost:3000/users/user@example.com
```

## 🚀 Production Considerations

To make this production-ready, consider:

1. **Persistence**: Replace in-memory storage with PostgreSQL/MongoDB
2. **Sessions**: Add JWT-based session management
3. **HTTPS**: Deploy with proper SSL certificate (not ngrok)
4. **Security**: Add rate limiting, input validation, CSRF protection
5. **Monitoring**: Add logging service, error tracking
6. **Multi-device**: Implement device management UI
7. **Recovery**: Add account recovery mechanism

## 📚 Learn More

### Official Resources
- [Apple WebAuthn Guide](https://developer.apple.com/documentation/authenticationservices)
- [WebAuthn Specification](https://www.w3.org/TR/webauthn/)
- [SimpleWebAuthn Docs](https://simplewebauthn.dev/)
- [Passkeys.dev](https://passkeys.dev/)

### Interactive Demos
- [WebAuthn.io](https://webauthn.io/) - Test in browser
- [WebAuthn Guide](https://webauthn.guide/) - Visual explainer

## 🙏 Acknowledgments

Built with:
- **SimpleWebAuthn** - Excellent WebAuthn library
- **Apple** - AuthenticationServices framework
- **FIDO Alliance** - WebAuthn/FIDO2 standards

## 📄 License

MIT License - Free to use for learning and as a starting point for your implementations.

---

## 📞 Get Started

1. **Read**: [SETUP.md](./SETUP.md) - Complete setup guide
2. **Understand**: [ARCHITECTURE.md](./ARCHITECTURE.md) - System design
3. **Troubleshoot**: [TROUBLESHOOTING.md](./TROUBLESHOOTING.md) - Common issues

**Questions?** Check the documentation files above or review the code comments.

---

**Built with ❤️ to demonstrate modern passwordless authentication**

