const {getMessaging} = require("firebase-admin/messaging");
const {processReminderPreferences} = require("./reminder_preferences");
const {getLocalTime, evaluateReminder} = require("./reminder_policy");
const {reserveReminder, finishReminder} = require("./reminder_delivery");

const reminderMessages = {
  mood: {
    title: "Daily Mood Reminder",
    body: "Take a moment to check in with yourself today.",
  },
  journal: {
    title: "Daily Journal Reminder",
    body: "Take a moment to reflect and write in your journal.",
  },
};

/**
 * Processes scheduled reminders for an individual user.
 * @param {Object} db Firestore instance.
 * @param {Object} userDocument User document reference.
 * @param {Date} now Scheduled execution time.
 * @return {Promise<void>}
 */
async function processUserReminders(db, userDocument, now) {
  const preferencesSnapshot = await userDocument
      .collection("preferences")
      .doc("notifications")
      .get();

  const schedule = processReminderPreferences(
      preferencesSnapshot.data(),
  );

  if (!schedule || !schedule.enabled) {
    return;
  }

  const localTime = getLocalTime(now, schedule.timeZone);

  const remindersSnapshot = await userDocument
      .collection("reminders")
      .get();

  const deliveryDocument = userDocument
      .collection("reminderDelivery")
      .doc(localTime.date);

  for (const reminderSnapshot of remindersSnapshot.docs) {
    const type = reminderSnapshot.id;
    const reminder = reminderSnapshot.data();

    if (!reminderMessages[type] || !reminder.enabled) {
      continue;
    }

    if (reminder.hour !== localTime.hour ||
            reminder.minute !== localTime.minute) {
      continue;
    }

    const decision = evaluateReminder(
        reminder, schedule, localTime, 0,
    );

    const deviceSnapshot = await userDocument
        .collection("notificationDevices")
        .doc("current")
        .get();

    const device = deviceSnapshot.data();

    if (decision.allowed && (!device || !device.token)) {
      decision.allowed = false;
      decision.reason = "No registered notification device.";
    }

    const reserved = await reserveReminder(
        db,
        deliveryDocument,
        type,
        decision,
        schedule.dailyLimit,
    );

    if (!reserved) {
      continue;
    }

    let success = false;
    let reason;

    try {
      await getMessaging().send({
        token: device.token,
        notification: reminderMessages[type],
        data: {
          type,
        },
      });

      success = true;
      reason = "Notification accepted by FCM.";
    } catch (error) {
      reason = "The notification could not be sent.";
    }

    await finishReminder(
        db, deliveryDocument, type, success, reason,
    );
  }
}

module.exports = {processUserReminders};
