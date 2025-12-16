const functions = require("firebase-functions");
const admin = require("firebase-admin");
const nodemailer = require("nodemailer");

admin.initializeApp();

// Configure Nodemailer (Use a real service or Gmail with App Password)
// ⚠️ REPLACE these with your actual email credentials
const transporter = nodemailer.createTransport({
  service: "gmail",
  auth: {
    user: "your-email@gmail.com",
    pass: "your-app-password",
  },
});

/**
 * Cloud Function to send OTP Email
 * Callable from Flutter app.
 */
exports.sendOtpEmail = functions.https.onCall(async (data, context) => {
  const email = data.email;
  const otp = data.otp;

  if (!email || !otp) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "The function must be called with 'email' and 'otp'."
    );
  }

  const mailOptions = {
    from: "Bharat Store <noreply@bharatstore.com>",
    to: email,
    subject: "Your Login Verification Code",
    html: `
      <div style="font-family: Arial, sans-serif; padding: 20px;">
        <h2>Verification Code</h2>
        <p>Your login code for Bharat Store is:</p>
        <h1 style="color: #2196F3; letter-spacing: 5px;">${otp}</h1>
        <p>This code will expire in 5 minutes.</p>
        <p>If you didn't request this, please ignore this email.</p>
      </div>
    `,
  };

  try {
    await transporter.sendMail(mailOptions);
    return { success: true };
  } catch (error) {
    console.error("Error sending email:", error);
    throw new functions.https.HttpsError("internal", "Failed to send email.");
  }
});

/**
 * Scheduled function to clean up expired OTPs (Every hour)
 */
exports.cleanupExpiredOtp = functions.pubsub
  .schedule("every 1 hours")
  .onRun(async (context) => {
    const now = admin.firestore.Timestamp.now();
    const snapshot = await admin
      .firestore()
      .collection("otp_requests")
      .where("expiresAt", "<", now)
      .get();

    const batch = admin.firestore().batch();
    snapshot.docs.forEach((doc) => {
      batch.delete(doc.ref);
    });

    await batch.commit();
    console.log(`Deleted ${snapshot.size} expired OTPs.`);
  });

/**
 * Scheduled function to clean up expired Sessions (Every 24 hours)
 */
exports.cleanupExpiredSessions = functions.pubsub
  .schedule("every 24 hours")
  .onRun(async (context) => {
    const now = admin.firestore.Timestamp.now();
    const snapshot = await admin
      .firestore()
      .collection("sessions")
      .where("expiresAt", "<", now)
      .get();

    const batch = admin.firestore().batch();
    snapshot.docs.forEach((doc) => {
      batch.delete(doc.ref);
    });

    await batch.commit();
    console.log(`Deleted ${snapshot.size} expired sessions.`);
  });
