# Troubleshooting: Associated Domains Error

## Current Issue

**Error**: `Unable to verify webcredentials association of 4JX55MZ9G5.com.PasskeysPOC.test with domain krish-u-mac.local`

This means iOS cannot verify that your app is associated with the domain.

## What's Happening

When you try to create a passkey, iOS does the following:

1. **Checks Associated Domains** in your app's entitlements
2. **Attempts to fetch** `https://krish-u-mac.local/.well-known/apple-app-site-association`
3. **Verifies** the app ID matches what's in the file
4. **If verification fails** → Shows the error you're seeing

## Why It's Failing

### Issue 1: HTTP vs HTTPS
- iOS expects **HTTPS** for Associated Domains
- Your server is running on **HTTP** (http://krish-u-mac.local:3000)
- iOS will try to fetch via HTTPS and fail

### Issue 2: .local Domain Limitations
- `.local` domains use mDNS/Bonjour (local network only)
- iOS Associated Domains verification expects public DNS
- May not work reliably with `.local` domains

### Issue 3: Port Number
- Associated Domains typically don't include port numbers
- Your server runs on port 3000
- iOS will try to fetch from port 443 (HTTPS) or 80 (HTTP)

## Current Configuration

**App Bundle ID**: `com.PasskeysPOC.test`  
**Team ID**: `4JX55MZ9G5`  
**Domain**: `krish-u-mac.local`  
**Server**: `http://krish-u-mac.local:3000`  

**Associated Domains Entry**: `webcredentials:krish-u-mac.local`

## Diagnostic Commands

### Test if iOS can reach your AASA file

From iPhone Safari, try to visit:
```
http://krish-u-mac.local:3000/.well-known/apple-app-site-association
```

From Mac Terminal:
```bash
# Test if AASA is being served
curl http://krish-u-mac.local:3000/.well-known/apple-app-site-association

# Check if iOS can reach it (it will try HTTPS first)
curl https://krish-u-mac.local/.well-known/apple-app-site-association
```

### Check Associated Domains in Xcode

1. Select **PasskeysPOC** target
2. Go to **Signing & Capabilities** tab
3. Look for **Associated Domains** section
4. Should show: `webcredentials:krish-u-mac.local`

### View AASA File Content

The file should contain:
```json
{
  "webcredentials": {
    "apps": ["4JX55MZ9G5.com.PasskeysPOC.test"]
  }
}
```

## Solutions (In Order of Recommendation)

### Solution 1: Enable "Associated Domains Development" (Easiest)

**This is specifically designed for local development!**

1. Enable **Developer Mode** on iPhone:
   - Settings → Privacy & Security → Developer Mode → ON
   - iPhone will restart
   - Confirm "Turn On Developer Mode"

2. Enable **Associated Domains Development**:
   - Settings → Developer → "Associated Domains Development" → ON
   - This allows testing without strict domain verification

3. **Restart iPhone** after enabling

4. **Rebuild app** in Xcode:
   - Clean: Shift + ⌘ + K
   - Run: ⌘ + R

**This should make it work even with .local domains over HTTP!**

### Solution 2: Use Mock Credentials (Current Working Approach)

Since mock credentials are working, you can continue using them for the POC:
- Shows the complete flow
- Demonstrates the UI/UX
- Backend still validates requests
- Good for demos and development

**Limitation**: No real biometric authentication or key generation

### Solution 3: Set Up Local HTTPS (More Complex)

Use a tool like `ngrok` or `localtunnel` to create an HTTPS tunnel:

```bash
# Install ngrok
brew install ngrok

# Start tunnel
ngrok http 3000

# You'll get: https://abc123.ngrok.io
```

Then update your app to use the ngrok URL instead of `krish-u-mac.local`

### Solution 4: Use IP Address with Self-Signed Certificate (Complex)

1. Generate self-signed SSL certificate for your IP
2. Configure Express to use HTTPS
3. Install certificate on iPhone
4. Update Associated Domains to use IP address

## Current Recommendation

**Try Solution 1 first** - Enable "Associated Domains Development" on your iPhone. This is specifically designed for this exact scenario and should allow Face ID to work with your local .local domain.

If that doesn't work, **continue with mock credentials** for your POC, as they demonstrate the flow without the infrastructure complexity.

## Verification Checklist

- [ ] Developer Mode enabled on iPhone?
- [ ] Associated Domains Development enabled on iPhone?
- [ ] iPhone restarted after enabling both?
- [ ] Associated Domains added in Xcode (webcredentials:krish-u-mac.local)?
- [ ] App rebuilt after changes?
- [ ] Can access AASA file from iPhone Safari?
- [ ] Mac and iPhone on same WiFi?
- [ ] Server running on port 3000?

## Backend Logs to Watch

When you try to register, check if you see:
```
📱 AASA Request received from: [should show iOS user agent]
📱 Request URL: /.well-known/apple-app-site-association
✅ Served apple-app-site-association file
```

If you DON'T see these logs, iOS is not reaching your server to fetch the AASA file.

## iOS Console Logs to Watch

Look for these in Xcode console:
- Any messages about "webcredentials"
- Any messages about "Associated Domains"
- Network errors
- Certificate errors

## Important Notes

1. **iOS caches Associated Domains** - After changes, you may need to:
   - Delete the app
   - Restart iPhone
   - Reinstall the app

2. **HTTPS is strongly preferred** - Apple designed Associated Domains for production environments with proper HTTPS

3. **`.local` domains are tricky** - They work great for network discovery but Associated Domains expects real DNS

4. **Mock credentials are fine for POC** - They demonstrate the concept without infrastructure complexity

