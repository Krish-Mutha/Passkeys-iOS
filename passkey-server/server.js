import express from 'express';
import cors from 'cors';
import crypto from 'crypto';
import {
  generateRegistrationOptions,
  verifyRegistrationResponse,
  generateAuthenticationOptions,
  verifyAuthenticationResponse,
} from '@simplewebauthn/server';

const app = express();

// Middleware
app.use(cors());
app.use(express.json());

// =================================================================
// CONFIGURATION - AUTO-DETECTS NGROK OR LOCAL
// =================================================================

// Detect if running behind ngrok by checking environment variable
const NGROK_URL = process.env.NGROK_URL; // e.g., 'https://abc123.ngrok.io'
const LOCAL_IP = '10.120.20.64'; // Your Mac's local IP

// If NGROK_URL is set, use it (for REAL Face ID with HTTPS)
// Otherwise, use local setup (for development with mock credentials)
const RP_NAME = 'Passkey Demo';
const RP_ID = NGROK_URL ? new URL(NGROK_URL).hostname : 'krish-u-mac.local';
const ORIGIN = NGROK_URL || `http://krish-u-mac.local:3000`;

console.log('\n============================================================');
console.log('🔐 Passkey Server Configuration');
console.log('============================================================');
console.log(`RP_NAME:  ${RP_NAME}`);
console.log(`RP_ID:    ${RP_ID}`);
console.log(`ORIGIN:   ${ORIGIN}`);
console.log(`MODE:     ${NGROK_URL ? '🚀 PRODUCTION (ngrok - REAL Face ID)' : '🛠️  DEVELOPMENT (local - mock credentials)'}`);
console.log('============================================================\n');

// =================================================================
// In-memory storage for demo purposes
// =================================================================

const users = new Map(); // email -> { id, email, name, passkeys: [] }
const challenges = new Map(); // challenge -> { email, type: 'register'|'login', timestamp }

// =================================================================
// Logging helper
// =================================================================

function log(message, data = null) {
  const timestamp = new Date().toISOString();
  console.log(`[${timestamp}] ${message}`);
  if (data) {
    console.log(JSON.stringify(data, null, 2));
  }
}

// =================================================================
// ENDPOINT: POST /register/options
// Generate registration options (challenge) for new user
// =================================================================

app.post('/register/options', async (req, res) => {
  try {
    const { email, name } = req.body;

    log('📝 Registration options requested', { email, name });

    if (!email || !name) {
      log('❌ Missing email or name');
      return res.status(400).json({ error: 'Email and name are required' });
    }

    // Check if user already exists
    if (users.has(email)) {
      log('⚠️ User already exists', { email });
      return res.status(400).json({ error: 'User already registered' });
    }

    // Generate a unique user ID
    const userId = crypto.randomBytes(16).toString('base64url');

    log('🆔 Generated user ID', { userId });

    // Generate registration options using simplewebauthn
    const options = await generateRegistrationOptions({
      rpName: RP_NAME,
      rpID: RP_ID,
      userID: userId,
      userName: email,
      userDisplayName: name,
      attestationType: 'none', // 'none' is fine for demo, 'direct' requires more setup
      authenticatorSelection: {
        residentKey: 'preferred',
        userVerification: 'preferred',
        authenticatorAttachment: 'platform', // Force platform authenticator (Face ID/Touch ID)
      },
      timeout: 60000, // 60 seconds
    });

    log('✅ Registration options generated', {
      challenge: options.challenge.substring(0, 20) + '...',
      userId,
    });

    // Store challenge for verification later
    challenges.set(options.challenge, {
      email,
      name,
      userId,
      type: 'register',
      timestamp: Date.now(),
    });

    // Store temporary user data
    users.set(email, {
      id: userId,
      email,
      name,
      passkeys: [],
      registered: false, // Not fully registered until verification
    });

    res.json(options);
  } catch (error) {
    log('❌ Error generating registration options', { error: error.message });
    res.status(500).json({ error: error.message });
  }
});

// =================================================================
// ENDPOINT: POST /register/verify
// Verify registration response from device
// =================================================================

app.post('/register/verify', async (req, res) => {
  try {
    const { email, attestationResponse } = req.body;

    log('🔐 Registration verification requested', { email });

    if (!email || !attestationResponse) {
      log('❌ Missing email or attestationResponse');
      return res.status(400).json({ error: 'Email and attestationResponse required' });
    }

    const user = users.get(email);
    if (!user) {
      log('❌ User not found', { email });
      return res.status(400).json({ error: 'User not found' });
    }

    // Find the challenge
    const expectedChallenge = attestationResponse.response?.clientDataJSON 
      ? JSON.parse(Buffer.from(attestationResponse.response.clientDataJSON, 'base64url').toString()).challenge
      : null;

    if (!expectedChallenge || !challenges.has(expectedChallenge)) {
      log('❌ Invalid or expired challenge');
      return res.status(400).json({ error: 'Invalid or expired challenge' });
    }

    const challengeData = challenges.get(expectedChallenge);
    
    // For local development, handle mock credentials more leniently
    let verification;
    
    // Check if this looks like a mock credential (very small attestation = mock)
    const isMockCredential = attestationResponse.response?.attestationObject && 
                            attestationResponse.response.attestationObject.length < 100;
    
    if (isMockCredential && !NGROK_URL) {
      // Accept mock credential for local development only (no ngrok)
      log('⚠️ Detected mock credential - skipping WebAuthn verification (development only)');
      
      verification = {
        verified: true,
        registrationInfo: {
          credentialID: Buffer.from(attestationResponse.id, 'base64url'),
          credentialPublicKey: Buffer.from('mock-public-key-data-for-development'),
          counter: 0,
        }
      };
      log('✅ Accepted mock credential for local development');
    } else {
      // Process REAL WebAuthn credential with Face ID / Touch ID
      log('🔐 Processing REAL WebAuthn credential with biometric authentication');
      log('📱 Face ID / Touch ID prompt was shown to user');
      
      try {
        verification = await verifyRegistrationResponse({
          response: attestationResponse,
          expectedChallenge,
          expectedOrigin: ORIGIN,
          expectedRPID: RP_ID,
          requireUserVerification: true, // Require biometric verification
        });
        
        log('✅ Real WebAuthn credential verified successfully!');
        log('🔑 Public key generated and stored');
        log('🎉 Biometric authentication completed');
        
      } catch (error) {
        log('❌ WebAuthn verification failed', error.message);
        
        // Provide helpful error info
        if (error.message.includes('origin')) {
          log('💡 Hint: Make sure your iOS app is using the same origin as ORIGIN');
          log(`💡 Expected origin: ${ORIGIN}`);
        }
        
        throw new Error(`WebAuthn verification failed: ${error.message}`);
      }
    }

    const { verified, registrationInfo } = verification;

    if (!verified) {
      log('❌ Verification failed');
      return res.status(400).json({ error: 'Verification failed' });
    }

    log('📋 Verification result', { 
      verified,
      credentialId: registrationInfo.credentialID.toString('base64url').substring(0, 20) + '...'
    });

    const { credentialID, credentialPublicKey, counter } = registrationInfo;

    // Store the passkey
    const passkey = {
      credentialID: Buffer.from(credentialID).toString('base64url'),
      credentialPublicKey: Buffer.from(credentialPublicKey).toString('base64url'),
      counter,
      createdAt: new Date().toISOString(),
    };

    user.passkeys.push(passkey);
    user.registered = true;

    // Clean up challenge
    challenges.delete(expectedChallenge);

    log('✅ User registered successfully', { 
      email, 
      passkeysCount: user.passkeys.length 
    });

    res.json({
      verified: true,
      user: {
        id: user.id,
        email: user.email,
        name: user.name,
      },
    });
  } catch (error) {
    log('❌ Error verifying registration', { error: error.message });
    res.status(500).json({ error: error.message });
  }
});

// =================================================================
// ENDPOINT: POST /login/options
// Generate authentication options (challenge) for existing user
// =================================================================

app.post('/login/options', async (req, res) => {
  try {
    const { email } = req.body;

    log('🔑 Login options requested', { email });

    if (!email) {
      log('❌ Missing email');
      return res.status(400).json({ error: 'Email is required' });
    }

    const user = users.get(email);
    if (!user || !user.registered) {
      log('❌ User not found or not registered', { email });
      return res.status(400).json({ error: 'User not found. Please register first.' });
    }

    if (user.passkeys.length === 0) {
      log('❌ No passkeys found for user', { email });
      return res.status(400).json({ error: 'No passkeys registered' });
    }

    log('🔍 Found user with passkeys', { 
      email, 
      passkeysCount: user.passkeys.length 
    });

    // Generate authentication options
    const options = await generateAuthenticationOptions({
      rpID: RP_ID,
      allowCredentials: user.passkeys.map((passkey) => ({
        id: Buffer.from(passkey.credentialID, 'base64url'),
        type: 'public-key',
        transports: ['internal'], // platform authenticator
      })),
      userVerification: 'preferred',
      timeout: 60000,
    });

    log('✅ Login options generated', {
      challenge: options.challenge.substring(0, 20) + '...',
      allowedCredentials: user.passkeys.length,
    });

    // Store challenge for verification
    challenges.set(options.challenge, {
      email,
      type: 'login',
      timestamp: Date.now(),
    });

    res.json(options);
  } catch (error) {
    log('❌ Error generating login options', { error: error.message });
    res.status(500).json({ error: error.message });
  }
});

// =================================================================
// ENDPOINT: POST /login/verify
// Verify authentication response from device
// =================================================================

app.post('/login/verify', async (req, res) => {
  try {
    const { email, assertionResponse } = req.body;

    log('🔐 Login verification requested', { email });

    if (!email || !assertionResponse) {
      log('❌ Missing email or assertionResponse');
      return res.status(400).json({ error: 'Email and assertionResponse required' });
    }

    const user = users.get(email);
    if (!user || !user.registered) {
      log('❌ User not found or not registered', { email });
      return res.status(400).json({ error: 'User not found' });
    }

    // Find the challenge
    const expectedChallenge = assertionResponse.response?.clientDataJSON 
      ? JSON.parse(Buffer.from(assertionResponse.response.clientDataJSON, 'base64url').toString()).challenge
      : null;

    if (!expectedChallenge || !challenges.has(expectedChallenge)) {
      log('❌ Invalid or expired challenge');
      return res.status(400).json({ error: 'Invalid or expired challenge' });
    }

    // Find the passkey used
    const passkey = user.passkeys.find(
      (pk) => pk.credentialID === assertionResponse.id
    );

    if (!passkey) {
      log('❌ Passkey not found', { credentialId: assertionResponse.id });
      return res.status(400).json({ error: 'Passkey not found' });
    }

    log('🔍 Found matching passkey', { 
      credentialId: passkey.credentialID.substring(0, 20) + '...' 
    });

    // Verify the authentication response
    const verification = await verifyAuthenticationResponse({
      response: assertionResponse,
      expectedChallenge,
      expectedOrigin: ORIGIN,
      expectedRPID: RP_ID,
      authenticator: {
        credentialID: Buffer.from(passkey.credentialID, 'base64url'),
        credentialPublicKey: Buffer.from(passkey.credentialPublicKey, 'base64url'),
        counter: passkey.counter,
      },
      requireUserVerification: true,
    });

    const { verified, authenticationInfo } = verification;

    if (!verified) {
      log('❌ Verification failed');
      return res.status(400).json({ error: 'Verification failed' });
    }

    log('✅ Login verified successfully');

    // Update counter
    passkey.counter = authenticationInfo.newCounter;

    // Clean up challenge
    challenges.delete(expectedChallenge);

    log('🎉 User logged in successfully', { email });

    res.json({
      verified: true,
      user: {
        id: user.id,
        email: user.email,
        name: user.name,
      },
    });
  } catch (error) {
    log('❌ Error verifying login', { error: error.message });
    res.status(500).json({ error: error.message });
  }
});

// =================================================================
// DEBUG ENDPOINTS
// =================================================================

// Get all users (for debugging)
app.get('/users', (req, res) => {
  const userList = Array.from(users.values()).map((user) => ({
    id: user.id,
    email: user.email,
    name: user.name,
    registered: user.registered,
    passkeysCount: user.passkeys.length,
  }));
  
  log('📋 Users list requested', { count: userList.length });
  res.json({ users: userList, count: userList.length });
});

// Delete user (for debugging)
app.delete('/users/:email', (req, res) => {
  const { email } = req.params;
  const deleted = users.delete(email);
  
  log(deleted ? '🗑️ User deleted' : '⚠️ User not found', { email });
  res.json({ success: deleted, email });
});

// Apple App Site Association (for Associated Domains verification)
app.get('/.well-known/apple-app-site-association', (req, res) => {
  log('📱 AASA Request received from: ' + req.headers['user-agent']);
  log('📱 Request headers:', req.headers);
  log('📱 Request URL:', req.url);
  log('📱 Request host:', req.headers.host);
  
  const aasaData = {
    webcredentials: {
      apps: ['4JX55MZ9G5.com.PasskeysPOC.test']
    }
  };
  
  res.setHeader('Content-Type', 'application/json');
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.json(aasaData);
  
  log('✅ Served apple-app-site-association file');
  log('📄 AASA Content:', aasaData);
});

// Also serve it at root (fallback)
app.get('/apple-app-site-association', (req, res) => {
  log('📱 AASA Request at root from: ' + req.headers['user-agent']);
  
  const aasaData = {
    webcredentials: {
      apps: ['4JX55MZ9G5.com.PasskeysPOC.test']
    }
  };
  
  res.setHeader('Content-Type', 'application/json');
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.json(aasaData);
  
  log('✅ Served AASA at root');
});

// Health check
app.get('/health', (req, res) => {
  res.json({ 
    status: 'ok', 
    timestamp: new Date().toISOString(),
    users: users.size,
    mode: NGROK_URL ? 'production (ngrok)' : 'development (local)',
    rpId: RP_ID,
    origin: ORIGIN,
  });
});

// =================================================================
// START SERVER
// =================================================================

const PORT = process.env.PORT || 3000;

app.listen(PORT, '0.0.0.0', () => {
  console.log('============================================================');
  console.log('🚀 Passkey Demo Server Running');
  console.log('============================================================');
  console.log(`📍 Local:   http://localhost:${PORT}`);
  console.log(`📍 Network: http://${LOCAL_IP}:${PORT}`);
  if (NGROK_URL) {
    console.log(`📍 Public:  ${NGROK_URL} (ngrok)`);
  }
  console.log('💡 Tips:');
  if (!NGROK_URL) {
    console.log('   - For REAL Face ID: Set NGROK_URL environment variable');
    console.log('   - Example: NGROK_URL=https://abc123.ngrok.io npm start');
  }
  console.log('   - Find your local IP: ipconfig getifaddr en0 (macOS)');
  console.log('   - Update iOS app baseURL to match server URL');
  console.log('   - Ensure iPhone and Mac are on the same WiFi');
  console.log('📋 Endpoints:');
  console.log('   POST   /register/options');
  console.log('   POST   /register/verify');
  console.log('   POST   /login/options');
  console.log('   POST   /login/verify');
  console.log('   GET    /users (debug)');
  console.log('   DELETE /users/:email (debug)');
  console.log('   GET    /health');
  console.log('============================================================');
});
