// Extra Cloud Functions: email OTP, ad rewards, referral reward, purchase check, account cleanup.
const { onCall, HttpsError } = require('firebase-functions/v2/https');
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { defineSecret } = require('firebase-functions/params');
const functionsV1 = require('firebase-functions/v1');
const { getFirestore, FieldValue, Timestamp } = require('firebase-admin/firestore');
const { getAuth } = require('firebase-admin/auth');
const crypto = require('crypto');

const db = getFirestore();
const TZ = 'Asia/Karachi';
const day = () => new Intl.DateTimeFormat('en-CA', { timeZone: TZ }).format(new Date());

// ---- Settings you can change ----
const MAX_ADS_PER_DAY = 3; // must match AppConstants.maxRewardedAdsPerDay
const REFERRER_CREDITS = 3; // credits for the person who invited
const NEW_USER_CREDITS = 1; // extra credit for the invited person
const OTP_MINUTES = 10;
const PLAY_PACKAGE = 'com.interviewready.interview_ready';

const SMTP_USER = defineSecret('SMTP_USER'); // your Gmail address
const SMTP_PASS = defineSecret('SMTP_PASS'); // Gmail "App password"
const PLAY_KEY = defineSecret('PLAY_SERVICE_ACCOUNT'); // Google Play service account JSON

const hash = (s) => crypto.createHash('sha256').update(s).digest('hex');

// ======================= EMAIL OTP =======================
exports.sendEmailOtp = onCall({ secrets: [SMTP_USER, SMTP_PASS] }, async (req) => {
  const uid = req.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Please log in again.');
  const user = await getAuth().getUser(uid);
  if (!user.email) throw new HttpsError('failed-precondition', 'No email on this account.');

  const ref = db.collection('email_otps').doc(uid);
  const old = (await ref.get()).data();
  if (old?.sentAt && Date.now() - old.sentAt.toMillis() < 30000) {
    throw new HttpsError('resource-exhausted', 'Please wait 30 seconds before asking again.');
  }

  const code = String(crypto.randomInt(0, 1000000)).padStart(6, '0');
  await ref.set({
    codeHash: hash(code + uid),
    email: user.email,
    sentAt: Timestamp.now(),
    expiresAt: Timestamp.fromMillis(Date.now() + OTP_MINUTES * 60000),
    tries: 0,
  });

  const nodemailer = require('nodemailer');
  const transport = nodemailer.createTransport({
    service: 'gmail',
    auth: { user: SMTP_USER.value(), pass: SMTP_PASS.value() },
  });
  try {
    await transport.sendMail({
      from: `Interview Ready <${SMTP_USER.value()}>`,
      to: user.email,
      subject: 'Your Interview Ready code',
      text: `Your verification code is ${code}. It expires in ${OTP_MINUTES} minutes.`,
      html: `<p>Your verification code is</p><h2 style="letter-spacing:4px">${code}</h2>` +
        `<p>It expires in ${OTP_MINUTES} minutes. If this was not you, ignore this email.</p>`,
    });
  } catch (e) {
    console.error('Email send failed', e);
    throw new HttpsError('internal', 'Could not send the email. Please try again.');
  }
  return { ok: true };
});

exports.verifyEmailOtp = onCall(async (req) => {
  const uid = req.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Please log in again.');
  const code = String(req.data?.code ?? '').trim();
  const ref = db.collection('email_otps').doc(uid);
  const d = (await ref.get()).data();
  if (!d) throw new HttpsError('not-found', 'Please request a new code.');
  if (d.expiresAt.toMillis() < Date.now()) throw new HttpsError('deadline-exceeded', 'The code has expired. Request a new one.');
  if (d.tries >= 5) throw new HttpsError('resource-exhausted', 'Too many wrong tries. Request a new code.');
  if (hash(code + uid) !== d.codeHash) {
    await ref.update({ tries: FieldValue.increment(1) });
    throw new HttpsError('invalid-argument', 'The code is wrong. Please check and try again.');
  }
  await ref.delete();
  await db.collection('users').doc(uid).update({ emailVerified: true });
  return { ok: true };
});

// ======================= REWARDED ADS =======================
exports.claimAdReward = onCall(async (req) => {
  const uid = req.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Please log in again.');
  const kind = String(req.data?.kind ?? '');
  if (!['interview', 'bank', 'ielts'].includes(kind)) {
    throw new HttpsError('invalid-argument', 'Unknown reward.');
  }
  const ref = db.collection('ad_rewards').doc(`${uid}_${day()}`);
  const userRef = db.collection('users').doc(uid);
  await db.runTransaction(async (tx) => {
    const count = (await tx.get(ref)).data()?.count || 0;
    if (count >= MAX_ADS_PER_DAY) {
      throw new HttpsError('resource-exhausted', 'Daily ad limit reached.');
    }
    tx.set(ref, { count: count + 1, uid }, { merge: true });
    tx.update(userRef, { credits: FieldValue.increment(1) });
  });
  return { ok: true };
});

// ======================= REFERRAL REWARD =======================
exports.referralReward = onDocumentCreated('users/{uid}', async (event) => {
  const data = event.data?.data();
  const newUid = event.params.uid;
  const code = data?.referredBy;
  if (!code) return;
  const codeDoc = await db.collection('referral_codes').doc(code).get();
  const referrerUid = codeDoc.data()?.uid;
  if (!referrerUid || referrerUid === newUid) return;

  const recRef = db.collection('referrals').doc(newUid);
  await db.runTransaction(async (tx) => {
    if ((await tx.get(recRef)).exists) return; // already rewarded
    tx.set(recRef, { referrerUid, newUid, rewarded: true, deviceHash: '', timestamp: FieldValue.serverTimestamp() });
    tx.update(db.collection('users').doc(referrerUid), { credits: FieldValue.increment(REFERRER_CREDITS) });
    tx.update(db.collection('users').doc(newUid), { credits: FieldValue.increment(NEW_USER_CREDITS) });
  });
});

// ======================= PURCHASES (Google Play) =======================
const PRODUCTS = {
  premium_monthly: { type: 'subscription', days: 31, plan: 'monthly' },
  premium_yearly: { type: 'subscription', days: 366, plan: 'yearly' },
  credits_5: { type: 'credits', credits: 5 },
  credits_15: { type: 'credits', credits: 15 },
  credits_40: { type: 'credits', credits: 40 },
  cv_review_standard: { type: 'cv_review', plan: 'standard' },
  cv_review_express: { type: 'cv_review', plan: 'express' },
};

exports.verifyPurchase = onCall({ secrets: [PLAY_KEY] }, async (req) => {
  const uid = req.auth?.uid;
  if (!uid) throw new HttpsError('unauthenticated', 'Please log in again.');
  const { platform, productId, purchaseToken, transactionId, extra } = req.data || {};
  const product = PRODUCTS[productId];
  if (!product) throw new HttpsError('invalid-argument', 'Unknown product.');
  if (platform !== 'android') {
    throw new HttpsError('unimplemented', 'iOS purchases are not enabled yet.');
  }
  if (!purchaseToken) throw new HttpsError('invalid-argument', 'Missing purchase token.');

  // Ask Google Play if this purchase is real.
  const { google } = require('googleapis');
  const auth = new google.auth.GoogleAuth({
    credentials: JSON.parse(PLAY_KEY.value()),
    scopes: ['https://www.googleapis.com/auth/androidpublisher'],
  });
  const play = google.androidpublisher({ version: 'v3', auth });
  let expiry = null;
  try {
    if (product.type === 'subscription') {
      const r = await play.purchases.subscriptions.get({
        packageName: PLAY_PACKAGE, subscriptionId: productId, token: purchaseToken,
      });
      expiry = Number(r.data.expiryTimeMillis);
      if (!expiry || expiry < Date.now()) throw new Error('expired');
    } else {
      const r = await play.purchases.products.get({
        packageName: PLAY_PACKAGE, productId, token: purchaseToken,
      });
      if (r.data.purchaseState !== 0) throw new Error('not purchased');
    }
  } catch (e) {
    console.error('Play check failed', e.message);
    throw new HttpsError('permission-denied', 'We could not verify this purchase.');
  }

  // Never give the same purchase twice.
  const purchaseRef = db.collection('purchases').doc(hash(purchaseToken).slice(0, 40));
  const userRef = db.collection('users').doc(uid);
  await db.runTransaction(async (tx) => {
    const seen = await tx.get(purchaseRef);
    if (seen.exists && product.type !== 'subscription') return;
    tx.set(purchaseRef, { uid, productId, transactionId: transactionId || '', platform, timestamp: FieldValue.serverTimestamp() });
    if (product.type === 'subscription') {
      tx.update(userRef, { plan: product.plan, planExpiry: Timestamp.fromMillis(expiry) });
    } else if (product.type === 'credits') {
      tx.update(userRef, { credits: FieldValue.increment(product.credits) });
    } else {
      tx.set(db.collection('cv_reviews').doc(), {
        uid, cvUrl: String(extra?.cvUrl ?? ''), planType: product.plan, status: 'paid',
        expertNotes: '', score: 0, rating: 0, price: 0,
        createdAt: FieldValue.serverTimestamp(), completedAt: null,
      });
    }
  });
  return { ok: true, type: product.type };
});

// ======================= ACCOUNT CLEANUP =======================
exports.onAccountDeleted = functionsV1.auth.user().onDelete(async (user) => {
  const uid = user.uid;
  const bulk = db.bulkWriter();
  for (const [col, field] of [
    ['interview_sessions', 'uid'], ['ielts_sessions', 'uid'],
    ['job_applications', 'uid'], ['cv_reviews', 'uid'],
  ]) {
    const snap = await db.collection(col).where(field, '==', uid).get();
    snap.forEach((d) => bulk.delete(d.ref));
  }
  for (const col of ['interviews_profile', 'prep_plans', 'cv_data', 'email_otps', 'rate_limits']) {
    bulk.delete(db.collection(col).doc(uid));
  }
  const me = await db.collection('users').doc(uid).get();
  if (me.data()?.referralCode) bulk.delete(db.collection('referral_codes').doc(me.data().referralCode));
  bulk.delete(me.ref);
  await bulk.close();
});
