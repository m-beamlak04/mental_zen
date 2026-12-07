const {FieldValue} = require("firebase-admin/firestore");

/**
 * Reserves a reminder attempt or records its suppression.
 * @param {Object} db Firestore instance.
 * @param {Object} document Daily delivery document.
 * @param {string} type Reminder type.
 * @param {Object} decision Reminder policy decision.
 * @param {number} dailyLimit Maximum daily reminders.
 * @return {Promise<boolean>} Whether sending is permitted.
 */
async function reserveReminder(
    db, document, type, decision, dailyLimit,
) {
  return db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(document);
    const data = snapshot.data() || {};

    if (data[type]) {
      return false;
    }

    const sentCount = data.sentCount || 0;
    const pendingCount = data.pendingCount || 0;

    let allowed = decision.allowed;
    let reason = decision.reason;

    if (allowed && sentCount + pendingCount >= dailyLimit) {
      allowed = false;
      reason = "The daily reminder limit has been reached.";
    }

    transaction.set(document, {
      sentCount,
      pendingCount: pendingCount + (allowed ? 1 : 0),
      [type]: {
        status: allowed ? "pending" : "suppressed",
        reason,
        updatedAt: FieldValue.serverTimestamp(),
      },
      updatedAt: FieldValue.serverTimestamp(),
    }, {merge: true});

    return allowed;
  });
}

/**
 * Records the result of a reserved notification attempt.
 * @param {Object} db Firestore instance.
 * @param {Object} document Daily delivery document.
 * @param {string} type Reminder type.
 * @param {boolean} success Whether FCM accepted the message.
 * @param {string} reason Outcome explanation.
 * @return {Promise<void>}
 */
async function finishReminder(
    db, document, type, success, reason,
) {
  await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(document);
    const data = snapshot.data() || {};

    if (!data[type] || data[type].status !== "pending") {
      return;
    }

    transaction.set(document, {
      sentCount: (data.sentCount || 0) + (success ? 1 : 0),
      pendingCount: Math.max(0, (data.pendingCount || 0) - 1),
      [type]: {
        status: success ? "sent" : "failed",
        reason,
        updatedAt: FieldValue.serverTimestamp(),
      },
      updatedAt: FieldValue.serverTimestamp(),
    }, {merge: true});
  });
}

module.exports = {
  reserveReminder,
  finishReminder,
};
