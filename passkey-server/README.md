# Passkey Demo Server

A lightweight Node.js + Express server that implements WebAuthn endpoints for passkey registration and authentication.

## 🎯 Purpose

This server provides a mock backend for the iOS Passkey Demo app, handling:
- **Registration**: Creating new user accounts with passkeys
- **Authentication**: Verifying user login with passkeys
- **Challenge Management**: Generating and validating WebAuthn challenges

## 🚀 Quick Start

### Prerequisites

- Node.js 18+ installed
- npm or yarn

### Installation

```bash
cd passkey-server
npm install
```

### Run Server

```bash
npm start
```

The server will start on `http://0.0.0.0:3000`

## 📡 API Endpoints

### 1. Registration Flow

#### POST `/register/options`
Generate registration challenge for a new user.

**Request Body:**
```json
{
  "email": "user@example.com",
  "name": "John Doe"
}
```

**Response:**
```json
{
  "challenge": "...",
  "rp": { "name": "Passkey Demo App", "id": "localhost" },
  "user": {
    "id": "...",
    "name": "user@example.com",
    "displayName": "John Doe"
  },
  "pubKeyCredParams": [...],
  "authenticatorSelection": {
    "authenticatorAttachment": "platform",
    "requireResidentKey": true,
    "userVerification": "required"
  }
}
```

#### POST `/register/verify`
Verify the registration attestation from the client.

**Request Body:**
```json
{
  "email": "user@example.com",
  "name": "John Doe",
  "response": {
    "id": "...",
    "rawId": "...",
    "response": {
      "attestationObject": "...",
      "clientDataJSON": "..."
    },
    "type": "public-key"
  }
}
```

**Response:**
```json
{
  "verified": true,
  "message": "Registration successful",
  "user": {
    "email": "user@example.com",
    "name": "John Doe"
  }
}
```

### 2. Login Flow

#### POST `/login/options`
Generate authentication challenge for existing user.

**Request Body:**
```json
{
  "email": "user@example.com"
}
```

**Response:**
```json
{
  "challenge": "...",
  "rpId": "localhost",
  "allowCredentials": [
    {
      "id": "...",
      "type": "public-key",
      "transports": ["internal"]
    }
  ],
  "userVerification": "required"
}
```

#### POST `/login/verify`
Verify the authentication assertion from the client.

**Request Body:**
```json
{
  "email": "user@example.com",
  "response": {
    "id": "...",
    "rawId": "...",
    "response": {
      "authenticatorData": "...",
      "clientDataJSON": "...",
      "signature": "..."
    },
    "type": "public-key"
  }
}
```

**Response:**
```json
{
  "verified": true,
  "message": "Login successful",
  "user": {
    "email": "user@example.com",
    "name": "John Doe",
    "lastLoginAt": "2025-11-04T12:00:00.000Z"
  }
}
```

### 3. Debug Endpoints

#### GET `/users`
List all registered users.

**Response:**
```json
{
  "count": 1,
  "users": [
    {
      "email": "user@example.com",
      "name": "John Doe",
      "registeredAt": "2025-11-04T11:00:00.000Z",
      "lastLoginAt": "2025-11-04T12:00:00.000Z",
      "credentialCount": 1
    }
  ]
}
```

#### DELETE `/users/:email`
Delete a user (for testing).

**Response:**
```json
{
  "success": true,
  "email": "user@example.com"
}
```

#### GET `/health`
Health check endpoint.

**Response:**
```json
{
  "status": "ok",
  "timestamp": "2025-11-04T12:00:00.000Z",
  "users": 1
}
```

## 🔧 Configuration

Key configuration values in `server.js`:

```javascript
const PORT = 3000;
const RP_NAME = 'Passkey Demo App';
const RP_ID = 'localhost';
const ORIGIN = 'http://localhost:3000';
```

## 📝 Data Storage

This server uses **in-memory storage** for demo purposes:
- `users` Map: Stores user data and credentials
- `challenges` Map: Stores temporary challenges for verification

**Note**: All data is lost when the server restarts. For production, use a database.

## 🔐 Security Notes

This is a **demonstration server** and should NOT be used in production:

- ✅ Uses industry-standard `@simplewebauthn/server` library
- ✅ Implements proper WebAuthn challenge/response flow
- ✅ Requires user verification (biometrics)
- ❌ No HTTPS (required for production WebAuthn)
- ❌ In-memory storage (no persistence)
- ❌ No rate limiting
- ❌ No session management
- ❌ Simplified error handling

## 🐛 Debugging

The server logs all operations with timestamps:

```
[2025-11-04T12:00:00.000Z] 📝 Registration options requested
{
  "email": "user@example.com",
  "name": "John Doe"
}
```

Log emoji guide:
- 📝 Registration request
- 🔐 Registration verification
- 🔑 Login request
- 🔓 Login verification
- ✅ Success
- ❌ Error
- 📊 Debug endpoint
- 🗑️ Delete operation

## 🌐 Network Setup

### For iOS Physical Device Testing

1. **Find your Mac's local IP:**
   ```bash
   ipconfig getifaddr en0
   # Example output: 192.168.1.100
   ```

2. **Ensure both devices are on the same WiFi network**

3. **Update the iOS app's `baseURL`:**
   ```swift
   private let baseURL = "http://192.168.1.100:3000"
   ```

4. **Start the server:**
   ```bash
   npm start
   ```

5. **Test the connection:**
   ```bash
   curl http://192.168.1.100:3000/health
   ```

## 📦 Dependencies

- **express**: Web server framework
- **cors**: Enable cross-origin requests from iOS app
- **@simplewebauthn/server**: WebAuthn/FIDO2 server library

## 🎓 Learning Resources

- [WebAuthn Guide](https://webauthn.guide/)
- [SimpleWebAuthn Documentation](https://simplewebauthn.dev/)
- [Apple AuthenticationServices](https://developer.apple.com/documentation/authenticationservices)
- [FIDO Alliance](https://fidoalliance.org/)

## 📄 License

MIT

