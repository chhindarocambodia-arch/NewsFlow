const express = require('express');
const cors = require('cors');
const admin = require('firebase-admin');
const fs = require('fs');
const path = require('path');

const app = express();
app.use(cors());
app.use(express.json());

const PORT = process.env.PORT || 3001;

// Initialize Firebase Admin SDK
if (process.env.SERVICE_ACCOUNT_JSON) {
  admin.initializeApp({
    credential: admin.credential.cert(JSON.parse(process.env.SERVICE_ACCOUNT_JSON)),
  });
} else {
  const keyPath = process.env.GOOGLE_APPLICATION_CREDENTIALS
    || path.join(__dirname, 'service-account.json');
  if (fs.existsSync(keyPath)) {
    admin.initializeApp({
      credential: admin.credential.cert(require(keyPath)),
    });
  } else {
    console.error('No service account key found. Set SERVICE_ACCOUNT_JSON env var or place service-account.json in server/');
    process.exit(1);
  }
}

const db = admin.firestore();

app.post('/send', async (req, res) => {
  const { title, body, targetUid } = req.body;

  try {
    const snapshot = await db.collection('users').get();
    const tokens = [];

    for (const doc of snapshot.docs) {
      if (targetUid && doc.id !== targetUid) continue;
      const data = doc.data();
      if (data.fcmToken) tokens.push(data.fcmToken);
    }

    if (tokens.length === 0) {
      return res.status(404).json({ error: 'No FCM tokens found. Users must sign in to register tokens.' });
    }

    const message = {
      notification: { title: title || 'NewsFlow', body: body || 'Check out the latest news!' },
      tokens,
    };

    const response = await admin.messaging().sendEachForMulticast(message);
    res.json({
      success: response.successCount,
      failure: response.failureCount,
      tokens: tokens.length,
      errors: response.responses.filter(r => r.error).map(r => r.error?.message),
    });
  } catch (err) {
    console.error('Send error:', err);
    res.status(500).json({ error: err.message });
  }
});

app.get('/tokens', async (req, res) => {
  try {
    const snapshot = await db.collection('users').get();
    const list = [];
    for (const doc of snapshot.docs) {
      const data = doc.data();
      if (data.fcmToken) {
        list.push({ uid: doc.id, token: data.fcmToken.substring(0, 20) + '...' });
      }
    }
    res.json({ tokens: list, count: list.length });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Keep old password reset endpoint for backward compat
app.post('/generate-reset-link', async (req, res) => {
  const { email } = req.body;
  if (!email || typeof email !== 'string') {
    return res.status(400).json({ error: 'Email is required' });
  }
  try {
    const link = await admin.auth().generatePasswordResetLink(email, {
      url: 'https://newsflow-907ce.firebaseapp.com/home',
      handleCodeInApp: false,
    });
    res.json({ link });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.get('/health', (req, res) => {
  res.json({ status: 'ok' });
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`NewsFlow server running on port ${PORT}`);
  console.log(`POST /send   - Send push notification to all users`);
  console.log(`GET  /tokens - List registered FCM tokens`);
});
