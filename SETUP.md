# 🚀 Setup & Running Guide

Complete guide to set up and run the Passkeys POC with both mock credentials and real Face ID authentication.

---

## 📑 Table of Contents

1. [Prerequisites](#prerequisites)
2. [Initial Setup](#initial-setup)
3. [Running with Mock Credentials (Quick Demo)](#running-with-mock-credentials-quick-demo)
4. [Running with Real Face ID (ngrok)](#running-with-real-face-id-ngrok)
5. [Troubleshooting](#troubleshooting)
6. [Quick Reference](#quick-reference)

---

## Prerequisites

### Required
- ✅ **macOS** with Xcode 15+ installed
- ✅ **Node.js** 18+ installed (`node --version`)
- ✅ **iPhone** with Face ID or Touch ID
- ✅ **USB cable** to connect iPhone to Mac

### Optional (for Real Face ID)
- ✅ **ngrok** installed (`brew install ngrok`)
- ✅ **Internet connection** (iPhone doesn't need same WiFi as Mac)

### Check Your Setup

```bash
# Check Node.js version
node --version  # Should show v18 or higher

# Check if ngrok is installed (optional)
which ngrok     # Should show path if installed

# Get your Mac's local IP (for mock mode)
ipconfig getifaddr en0  # Should show something like 10.x.x.x
```

---

## Initial Setup

### 1. Install Backend Dependencies

```bash
cd /Users/krish.u/PasskeysPOC/passkey-server
npm install
```

This installs:
- `express` - Web server framework
- `cors` - Cross-origin resource sharing
- `@simplewebauthn/server` - WebAuthn library

### 2. Verify Installation

```bash
# Test the backend starts
npm start

# You should see:
# 🚀 Passkey Demo Server Running
# 📍 Local: http://localhost:3000

# Press Ctrl+C to stop
```

### 3. Open iOS Project

```bash
# Open Xcode project
open /Users/krish.u/PasskeysPOC/PasskeysPOC.xcodeproj
```

Or double-click `PasskeysPOC.xcodeproj` in Finder.

---

## Running with Mock Credentials (Quick Demo)

**Best for**: Quick testing, understanding the flow  
**Time**: ~5 minutes  
**Face ID**: ❌ No (uses mock credentials)

### Step 1: Start Backend Server

```bash
cd /Users/krish.u/PasskeysPOC/passkey-server
npm start
```

**Verify you see**:
```
============================================================
🔐 Passkey Server Configuration
============================================================
MODE:     🛠️  DEVELOPMENT (local - mock credentials)
RP_ID:    krish-u-mac.local
ORIGIN:   http://krish-u-mac.local:3000
============================================================
```

**✅ Must say "DEVELOPMENT (local - mock credentials)"**

### Step 2: Configure iOS App (Already Set)

The default configuration in `PasskeyManager.swift` is:

```swift
private let baseURL = "http://krish-u-mac.local:3000"  // HTTP = mock mode
private let rpId = "krish-u-mac.local"
```

**No changes needed for mock mode!**

### Step 3: Configure Xcode

1. Open Xcode
2. Select **PasskeysPOC** target
3. Go to **Signing & Capabilities**
4. **Ensure Associated Domains** has:
   ```
   webcredentials:krish-u-mac.local
   ```

### Step 4: Build and Run

1. Connect iPhone via USB
2. Select your iPhone in Xcode (top toolbar)
3. Press **⌘ + R** or click Run button
4. App installs and launches on iPhone

### Step 5: Test Registration (Mock Mode)

1. On iPhone, tap **"Register"** tab
2. Enter:
   - Name: `John Doe`
   - Email: `john@example.com`
3. Tap **"Register with Face ID"**
4. **No Face ID prompt** (mock mode)
5. Registration completes automatically
6. You're taken to Home screen ✅

### Step 6: Test Login (Mock Mode)

1. Tap **"Sign Out"**
2. Go to **"Sign In"** tab
3. Enter email: `john@example.com`
4. Tap **"Sign in with Face ID"**
5. **Face ID prompt WILL appear** (login uses real biometrics even in mock mode)
6. Authenticate and login successful ✅

### What You'll See

**Backend Logs**:
```
[timestamp] 📝 Registration options requested
[timestamp] ⚠️ Detected mock credential - skipping WebAuthn verification
[timestamp] ✅ Accepted mock credential for local development
[timestamp] ✅ User registered successfully
```

**Xcode Console**:
```
🌐 Mode: MOCK credentials (local HTTP)
🏠 Using local development mode (mock credentials)
⚠️ Skipping Face ID prompt - generating mock credential data
✅ Mock credential created (no Face ID)
```

---

## Running with Real Face ID (ngrok)

**Best for**: Full experience, production-like testing  
**Time**: ~15 minutes  
**Face ID**: ✅ YES (real biometric authentication)

### Step 1: Start ngrok Tunnel

Open a **NEW terminal window**:

```bash
cd /Users/krish.u/PasskeysPOC/passkey-server
ngrok http 3000
```

**Keep this terminal open!**

You'll see output like:

```
ngrok

Session Status                online
Region                        United States (us)
Forwarding                    https://abc123xyz.ngrok-free.dev -> http://localhost:3000
```

**📝 Copy the HTTPS forwarding URL**: Example: `https://abc123xyz.ngrok-free.dev`

**Your URL will be different!** Use YOUR URL in the next steps.

### Step 2: Start Backend with ngrok URL

Open **ANOTHER terminal window**:

```bash
cd /Users/krish.u/PasskeysPOC/passkey-server

# Replace with YOUR ngrok URL!
NGROK_URL=https://abc123xyz.ngrok-free.dev npm start
```

**⚠️ Important**: Replace `abc123xyz.ngrok-free.dev` with YOUR actual ngrok domain!

**Verify you see**:
```
============================================================
🔐 Passkey Server Configuration
============================================================
MODE:     🚀 PRODUCTION (ngrok - REAL Face ID)
RP_ID:    abc123xyz.ngrok-free.dev
ORIGIN:   https://abc123xyz.ngrok-free.dev
============================================================
```

**✅ Must say "PRODUCTION (ngrok - REAL Face ID)"**

### Step 3: Update iOS App Configuration

Open `PasskeysPOC/PasskeyManager.swift` in your editor.

Find **lines 24-29** and update:

```swift
// BEFORE (for mock mode):
private let baseURL = "http://krish-u-mac.local:3000"
private let rpId = "krish-u-mac.local"

// AFTER (for real Face ID with ngrok):
private let baseURL = "https://abc123xyz.ngrok-free.dev"  // ← YOUR ngrok URL
private let rpId = "abc123xyz.ngrok-free.dev"  // ← YOUR ngrok domain (no https://, no :3000)
```

**⚠️ Critical**:
- Use `https://` (not `http://`)
- Use YOUR ngrok URL
- For `rpId`: NO `https://`, NO port number

**💾 Save the file!**

### Step 4: Update Associated Domains in Xcode

1. In Xcode, select **PasskeysPOC** target
2. Click **Signing & Capabilities** tab
3. Find **Associated Domains** section
4. **Remove old entry**:
   - Click **-** button next to `webcredentials:krish-u-mac.local`
5. **Add new entry**:
   - Click **+** button
   - Enter: `webcredentials:abc123xyz.ngrok-free.dev` (your ngrok domain)

**Example**:
```
✅ webcredentials:abc123xyz.ngrok-free.dev
```

**⚠️ Important**: NO `https://`, NO port, just the domain!

### Step 5: Clean Build

In Xcode:
1. Menu: **Product** → **Clean Build Folder**
2. Or press: **Shift + ⌘ + K**
3. Wait for cleaning to complete

### Step 6: Build and Run

1. Ensure iPhone is connected via USB
2. Select your iPhone as target (top toolbar)
3. Press **⌘ + R** or click Run button
4. App builds and installs on iPhone

### Step 7: Test Registration with REAL Face ID 🎉

1. On iPhone, open PasskeysPOC app
2. Tap **"Register"** tab
3. Enter:
   - Name: `Jane Smith`
   - Email: `jane@example.com`
4. Tap **"Register with Face ID"**

**🎉 FACE ID PROMPT APPEARS!** 📱✨

5. Look at your iPhone to authenticate
6. Face ID verifies → Registration completes
7. Success! You're taken to Home screen ✅

### Step 8: Test Login with REAL Face ID

1. Tap **"Sign Out"** button
2. Go to **"Sign In"** tab
3. Enter email: `jane@example.com`
4. Tap **"Sign in with Face ID"**

**🎉 FACE ID PROMPT APPEARS AGAIN!**

5. Authenticate with Face ID
6. Login successful! ✅

### What You'll See

**Backend Logs**:
```
[timestamp] 📝 Registration options requested { email: 'jane@example.com' }
[timestamp] 🔐 Processing REAL WebAuthn credential with biometric authentication
[timestamp] 📱 Face ID / Touch ID prompt was shown to user
[timestamp] ✅ Real WebAuthn credential verified successfully!
[timestamp] 🔑 Public key generated and stored
[timestamp] 🎉 Biometric authentication completed
[timestamp] ✅ User registered successfully
```

**Xcode Console**:
```
🌐 Mode: REAL Face ID (ngrok HTTPS)
🔐 Using REAL Face ID authentication
📱 Face ID prompt will appear...
✅ Platform credential created successfully!
🔑 Credential ID: B29DD954E2CA4...
✅ Real passkey verified by server!
```

**Key Indicators**:
- ✅ Backend shows "PRODUCTION (ngrok - REAL Face ID)"
- ✅ iOS logs show "REAL Face ID (ngrok HTTPS)"
- ✅ Face ID animation appears on iPhone
- ✅ Backend logs "Real WebAuthn credential verified"
- ✅ Backend logs "Public key generated and stored"

---

## Troubleshooting

### Issue: Port 3000 Already in Use

**Error**:
```
Error: listen EADDRINUSE: address already in use 0.0.0.0:3000
```

**Fix**:
```bash
# Kill the process using port 3000
lsof -ti :3000 | xargs kill -9

# Then restart the server
npm start
```

### Issue: No Face ID Prompt in ngrok Mode

**Check**:
1. ✅ Backend shows "PRODUCTION (ngrok - REAL Face ID)"?
2. ✅ iOS `baseURL` starts with `https://`?
3. ✅ iOS `rpId` matches ngrok domain exactly?
4. ✅ Associated Domains updated in Xcode?
5. ✅ Clean build performed?

**Fix**:
```bash
# Verify backend mode
curl https://YOUR_NGROK_URL.ngrok-free.dev/health

# Should return:
# {"status":"ok","mode":"production (ngrok)",...}
```

### Issue: "Unable to verify webcredentials association"

**This means iOS can't verify your app ↔ domain link.**

**Fix**:
1. Double-check Associated Domains entry matches ngrok URL **exactly**
2. Delete the app from iPhone completely
3. In Xcode: Clean Build Folder (Shift + ⌘ + K)
4. Rebuild and run
5. Wait 10-20 seconds for iOS to fetch AASA file

**Still not working?**
```bash
# Test if AASA file is accessible
curl https://YOUR_NGROK_URL.ngrok-free.dev/.well-known/apple-app-site-association

# Should return JSON with your app ID
```

### Issue: ngrok URL Changed

**Problem**: Free ngrok URLs change every time you restart ngrok.

**Fix**: Update everything with new URL:
1. Get new ngrok URL from terminal
2. Update `NGROK_URL` environment variable
3. Restart backend with new URL
4. Update `baseURL` and `rpId` in `PasskeyManager.swift`
5. Update Associated Domains in Xcode
6. Clean build and run

### Issue: Backend Shows "DEVELOPMENT" Instead of "PRODUCTION"

**Problem**: Backend not detecting ngrok URL.

**Fix**:
```bash
# Make sure you set NGROK_URL when starting:
NGROK_URL=https://YOUR_URL.ngrok-free.dev npm start

# NOT just:
npm start  # ❌ This uses local mode
```

### Issue: Can't Connect to Backend from iPhone

**For Mock Mode (HTTP)**:
- Ensure iPhone and Mac on same WiFi
- Check `Info.plist` has `NSLocalNetworkUsageDescription`
- Check `Info.plist` has `NSBonjourServices` with `_http._tcp`

**For ngrok Mode (HTTPS)**:
- ngrok works over internet (doesn't need same WiFi)
- Test ngrok URL in Safari on iPhone
- Make sure ngrok terminal is still running

---

## Quick Reference

### Mock Mode (HTTP - No Real Face ID)

**Backend**:
```bash
cd /Users/krish.u/PasskeysPOC/passkey-server
npm start
```

**iOS Configuration** (`PasskeyManager.swift`):
```swift
private let baseURL = "http://krish-u-mac.local:3000"
private let rpId = "krish-u-mac.local"
```

**Associated Domains**:
```
webcredentials:krish-u-mac.local
```

**Test Backend**:
```bash
curl http://localhost:3000/health
# Should show: "mode": "development (local)"
```

---

### Real Face ID Mode (ngrok HTTPS)

**Terminal 1 - Start ngrok**:
```bash
ngrok http 3000
# Copy the HTTPS URL
```

**Terminal 2 - Start backend**:
```bash
cd /Users/krish.u/PasskeysPOC/passkey-server
NGROK_URL=https://YOUR_URL.ngrok-free.dev npm start
```

**iOS Configuration** (`PasskeyManager.swift`):
```swift
private let baseURL = "https://YOUR_URL.ngrok-free.dev"
private let rpId = "YOUR_URL.ngrok-free.dev"
```

**Associated Domains**:
```
webcredentials:YOUR_URL.ngrok-free.dev
```

**Test Backend**:
```bash
curl https://YOUR_URL.ngrok-free.dev/health
# Should show: "mode": "production (ngrok)"
```

---

## Helper Scripts

### Test AASA File Accessibility

```bash
cd /Users/krish.u/PasskeysPOC
./test-aasa.sh
```

This script tests if your AASA file is accessible and shows what iOS will try to fetch.

### Interactive ngrok Setup

```bash
cd /Users/krish.u/PasskeysPOC
./QUICK_START_NGROK.sh
```

This script provides an interactive guide for setting up ngrok.

---

## Comparison: Mock vs Real

| Feature | Mock Mode | Real Mode (ngrok) |
|---------|-----------|-------------------|
| **Setup Time** | 5 minutes | 15 minutes |
| **Requirements** | Same WiFi | Internet (any network) |
| **Face ID Prompt** | ❌ Registration only<br>✅ Login | ✅ Both Registration & Login |
| **Key Generation** | ❌ Fake | ✅ Real (Secure Enclave) |
| **WebAuthn Verification** | ⚠️ Skipped | ✅ Full Verification |
| **Backend Logs** | "Mock credential" | "Real WebAuthn credential" |
| **Use Case** | Quick demo, learning | Full experience, testing |

---

## Next Steps

### After Setup

1. **Explore the code**:
   - `PasskeyManager.swift` - Core WebAuthn logic
   - `AuthViewModel.swift` - State management
   - `server.js` - Backend API

2. **Read architecture**:
   - See [ARCHITECTURE.md](./ARCHITECTURE.md) for detailed design

3. **Test different scenarios**:
   - Multiple users
   - Login after registration
   - Error handling (wrong email, etc.)

### Production Considerations

To make this production-ready:

1. **Add persistence**: Replace in-memory storage with database
2. **Add sessions**: Implement JWT token management
3. **Deploy backend**: Use proper hosting (not ngrok)
4. **Use HTTPS**: Get SSL certificate (Let's Encrypt)
5. **Add monitoring**: Logging, error tracking
6. **Security**: Rate limiting, input validation

---

## Summary

### Quick Start Commands

**Mock Mode (5 min)**:
```bash
# Terminal 1
cd /Users/krish.u/PasskeysPOC/passkey-server && npm start

# Xcode
# Open project → Run on iPhone
```

**Real Face ID (15 min)**:
```bash
# Terminal 1
ngrok http 3000

# Terminal 2
NGROK_URL=https://YOUR_URL.ngrok-free.dev npm start

# Xcode
# Update PasskeyManager.swift URLs
# Update Associated Domains
# Clean + Build + Run
```

---

**Ready to start?** Choose your mode and follow the steps above! 🚀

For detailed architecture, see [ARCHITECTURE.md](./ARCHITECTURE.md)  
For troubleshooting, see [TROUBLESHOOTING.md](./TROUBLESHOOTING.md)

