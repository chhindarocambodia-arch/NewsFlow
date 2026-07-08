const admin = require('firebase-admin');
const functions = require('firebase-functions');

admin.initializeApp();

exports.generatePasswordResetLink = functions.https.onCall(async (data, context) => {
  const email = data.email;

  if (!email || typeof email !== 'string') {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Email is required and must be a string'
    );
  }

  try {
    const link = await admin.auth().generatePasswordResetLink(email, {
      url: 'https://newsflow-907ce.firebaseapp.com/home',
      handleCodeInApp: false,
    });
    return { link };
  } catch (error) {
    console.error('Error generating reset link:', error);
    throw new functions.https.HttpsError(
      'internal',
      `Failed to generate reset link: ${error.message}`
    );
  }
});
