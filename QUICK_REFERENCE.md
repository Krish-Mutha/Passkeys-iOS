# ⚡ Quick Reference Guide

Fast reference for common tasks and configurations.

---

## 🚀 Running the Project

### Mock Mode (Local, No Real Face ID)

```bash
# Terminal: Start backend
cd /Users/krish.u/PasskeysPOC/passkey-server
npm start

# Xcode: Run on iPhone
# No code changes needed - default configuration works
```

**Configuration** (default in `PasskeyManager.swift`):
```swift
private let baseURL = "http://krish-u-mac.local:3000"
private let rpId = "krish-u-mac.local"
```

**Associated Domains** (Xcode):
```
webcredentials:krish-u-mac.local
```

---

### Real Face ID Mode (ngrok HTTPS)

```bash
# Terminal 1: Start ngrok
ngrok http 3000
# Copy HTTPS URL: https://YOUR-SUBDOMAIN.ngrok-free.dev

# Terminal 2: Start backend with ngrok URL
cd /Users/krish.u/PasskeysPOC/passkey-server
NGROK_URL=https://YOUR-SUBDOMAIN.ngrok-free.dev npm start
```

**Configuration** (update in `PasskeyManager.swift`):
```swift
private let baseURL = "https://YOUR-SUBDOMAIN.ngrok-free.dev"
private let rpId = "YOUR-SUBDOMAIN.ngrok-free.dev"
```

**Associated Domains** (Xcode):
```
webcredentials:YOUR-SUBDOMAIN.ngrok-free.dev
```

**After code changes**: Clean Build (Shift + ⌘ + K) → Run (⌘ + R)

---

## 🔧 Common Commands

### Backend

```bash
# Start server (mock mode)
npm start

# Start server with ngrok (real Face ID)
NGROK_URL=https://YOUR-URL.ngrok-free.dev npm start

# Install dependencies
npm install

# Kill process on port 3000
lsof -ti :3000 | xargs kill -9
```

### Testing Backend

```bash
# Health check
curl http://localhost:3000/health

# Health check (ngrok)
curl https://YOUR-URL.ngrok-free.dev/health

# List users
curl http://localhost:3000/users

# Delete user
curl -X DELETE http://localhost:3000/users/user@example.com

# Test AASA file
curl http://localhost:3000/.well-known/apple-app-site-association
```

### Xcode

```bash
# Open project
open /Users/krish.u/PasskeysPOC/PasskeysPOC.xcodeproj

# Clean Build: Shift + ⌘ + K
# Run: ⌘ + R
# Stop: ⌘ + .
```

### ngrok

```bash
# Start ngrok
ngrok http 3000

# View web interface
open http://127.0.0.1:4040
```

---

## 📝 Configuration Quick Copy

### For Your Current ngrok URL: `vonnie-urinogenital-courtney.ngrok-free.dev`

**Backend**:
```bash
cd /Users/krish.u/PasskeysPOC/passkey-server
NGROK_URL=https://vonnie-urinogenital-courtney.ngrok-free.dev npm start
```

**iOS** (`PasskeyManager.swift` lines 24-29):
```swift
private let baseURL = "https://vonnie-urinogenital-courtney.ngrok-free.dev"
private let rpId = "vonnie-urinogenital-courtney.ngrok-free.dev"
```

**Xcode Associated Domains**:
```
webcredentials:vonnie-urinogenital-courtney.ngrok-free.dev
```

---

## 🎯 File Locations

### iOS App Files

```
/Users/krish.u/PasskeysPOC/PasskeysPOC/

PasskeyManager.swift     ← Update baseURL and rpId here
AuthViewModel.swift      ← State management
RegisterView.swift       ← Registration UI
LoginView.swift          ← Login UI
HomeView.swift          ← Authenticated screen
ContentView.swift       ← Navigation router
Info.plist              ← Permissions
```

### Backend Files

```
/Users/krish.u/PasskeysPOC/passkey-server/

server.js               ← Express server + WebAuthn logic
package.json           ← Dependencies
```

### Documentation

```
/Users/krish.u/PasskeysPOC/

README.md              ← Project overview
SETUP.md               ← Complete setup guide ⭐
ARCHITECTURE.md        ← System design + diagrams
TROUBLESHOOTING.md     ← Common issues
QUICK_REFERENCE.md     ← This file
```

---

## 🔍 Verification Checklist

### Backend Running Correctly?

**Mock Mode**:
```
✅ Console shows: "MODE: 🛠️  DEVELOPMENT (local - mock credentials)"
✅ RP_ID: krish-u-mac.local
✅ ORIGIN: http://krish-u-mac.local:3000
```

**Real Mode**:
```
✅ Console shows: "MODE: 🚀 PRODUCTION (ngrok - REAL Face ID)"
✅ RP_ID: YOUR-SUBDOMAIN.ngrok-free.dev
✅ ORIGIN: https://YOUR-SUBDOMAIN.ngrok-free.dev
```

### iOS App Configured Correctly?

**Mock Mode**:
```swift
✅ baseURL = "http://krish-u-mac.local:3000"
✅ rpId = "krish-u-mac.local"
✅ Associated Domains: webcredentials:krish-u-mac.local
```

**Real Mode**:
```swift
✅ baseURL = "https://YOUR-SUBDOMAIN.ngrok-free.dev"  // HTTPS!
✅ rpId = "YOUR-SUBDOMAIN.ngrok-free.dev"  // No https://, no port
✅ Associated Domains: webcredentials:YOUR-SUBDOMAIN.ngrok-free.dev
```

### Face ID Working?

**Mock Mode**:
- ❌ No Face ID on registration (uses mock)
- ✅ Face ID on login (real)

**Real Mode**:
- ✅ Face ID on registration (real)
- ✅ Face ID on login (real)

**Check Xcode console for**:
```
Real Mode: "🌐 Mode: REAL Face ID (ngrok HTTPS)"
Mock Mode: "🌐 Mode: MOCK credentials (local HTTP)"
```

---

## 🐛 Quick Troubleshooting

### Port 3000 in use
```bash
lsof -ti :3000 | xargs kill -9
```

### Backend not in production mode
```bash
# Make sure NGROK_URL is set:
NGROK_URL=https://YOUR-URL.ngrok-free.dev npm start
# NOT just: npm start
```

### No Face ID prompt
```
1. Check backend shows "PRODUCTION (ngrok - REAL Face ID)"
2. Check iOS baseURL starts with "https://"
3. Check Associated Domains matches ngrok domain exactly
4. Clean build in Xcode (Shift + ⌘ + K)
5. Delete app from iPhone and reinstall
```

### ngrok URL changed
```
1. Get new URL from ngrok terminal
2. Update NGROK_URL in backend start command
3. Restart backend
4. Update baseURL + rpId in PasskeyManager.swift
5. Update Associated Domains in Xcode
6. Clean build + run
```

### Can't connect to backend
```bash
# Mock mode: Check same WiFi
ipconfig getifaddr en0  # Your Mac IP

# Real mode: Test ngrok URL
curl https://YOUR-URL.ngrok-free.dev/health
```

---

## 📊 Mode Comparison

| Aspect | Mock Mode | Real Mode |
|--------|-----------|-----------|
| **Backend Start** | `npm start` | `NGROK_URL=... npm start` |
| **baseURL** | `http://...` | `https://...` |
| **Face ID (Reg)** | ❌ No | ✅ Yes |
| **Face ID (Login)** | ✅ Yes | ✅ Yes |
| **Setup Time** | 5 min | 15 min |
| **WiFi Required** | Same WiFi | No (internet) |

---

## 🔑 Key Endpoints

### Backend API

```
POST   /register/options   → Get registration challenge
POST   /register/verify    → Verify attestation
POST   /login/options      → Get login challenge
POST   /login/verify       → Verify assertion
GET    /health             → Health check
GET    /users              → List users (debug)
DELETE /users/:email       → Delete user (debug)
GET    /.well-known/apple-app-site-association → AASA file
```

### Request Examples

**Registration Options**:
```bash
curl -X POST http://localhost:3000/register/options \
  -H "Content-Type: application/json" \
  -d '{"email":"user@example.com","name":"John Doe"}'
```

**Login Options**:
```bash
curl -X POST http://localhost:3000/login/options \
  -H "Content-Type: application/json" \
  -d '{"email":"user@example.com"}'
```

---

## 🎨 Console Log Indicators

### Backend Logs

**Successful Registration (Real)**:
```
📝 Registration options requested
🔐 Processing REAL WebAuthn credential with biometric authentication
✅ Real WebAuthn credential verified successfully!
🔑 Public key generated and stored
🎉 Biometric authentication completed
```

**Successful Registration (Mock)**:
```
📝 Registration options requested
⚠️ Detected mock credential - skipping WebAuthn verification
✅ Accepted mock credential for local development
```

**Successful Login**:
```
🔑 Login options requested
🔐 Login verification requested
✅ Login verified successfully
🎉 User logged in successfully
```

### iOS Logs (Xcode Console)

**Real Mode**:
```
🌐 Mode: REAL Face ID (ngrok HTTPS)
🔐 Using REAL Face ID authentication
📱 Face ID prompt will appear...
✅ Platform credential created successfully!
```

**Mock Mode**:
```
🌐 Mode: MOCK credentials (local HTTP)
🏠 Using local development mode (mock credentials)
⚠️ Skipping Face ID prompt - generating mock credential data
```

---

## 📱 Testing Flow

### Quick Test (Mock Mode)

```
1. Start backend: npm start
2. Run app in Xcode
3. Register: name + email → Success (no Face ID)
4. Login: email → Face ID prompt → Success
```

### Full Test (Real Mode)

```
1. Start ngrok: ngrok http 3000
2. Start backend with NGROK_URL
3. Update iOS config (baseURL, rpId, Associated Domains)
4. Clean + Run in Xcode
5. Register: name + email → Face ID prompt → Success
6. Login: email → Face ID prompt → Success
```

---

## 🎯 Current Running Configuration

Based on your current setup:

**ngrok URL**: `https://vonnie-urinogenital-courtney.ngrok-free.dev`

**To switch to Real Mode**:
1. Update `PasskeyManager.swift` lines 24-29
2. Update Associated Domains in Xcode
3. Clean Build + Run

**To switch back to Mock Mode**:
1. Revert `PasskeyManager.swift` to HTTP URLs
2. Update Associated Domains back to `krish-u-mac.local`
3. Restart backend without NGROK_URL
4. Clean Build + Run

---

## 📞 Need More Help?

- **Setup**: See [SETUP.md](./SETUP.md)
- **Architecture**: See [ARCHITECTURE.md](./ARCHITECTURE.md)
- **Issues**: See [TROUBLESHOOTING.md](./TROUBLESHOOTING.md)
- **Overview**: See [README.md](./README.md)

---

**Pro Tip**: Bookmark this page for quick reference during development! 🔖

