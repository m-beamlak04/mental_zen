const {setGlobalOptions} = require("firebase-functions/v2");
const {onDocumentWritten} = require("firebase-functions/v2/firestore");
const {onSchedule} = require("firebase-functions/v2/scheduler");
const {initializeApp} = require("firebase-admin/app");
const {getFirestore, FieldValue} = require("firebase-admin/firestore");
const {calculateMoodSummary} = require("./mood_summary");
const {processReminderPreferences} = require("./reminder_preferences");
const {processUserReminders} = require("./reminder_scheduler");

initializeApp();

setGlobalOptions({maxInstances: 3});

const db = getFirestore();

exports.updateMoodSummary = onDocumentWritten(
    "users/{uid}/moods/{date}",
    async (event) => {
      const uid = event.params.uid;

      const userDocument = db.collection("users").doc(uid);

      const today = new Date();
      const startDate = new Date(today);

      startDate.setUTCDate(startDate.getUTCDate() - 6);

      const todayKey = today.toISOString().slice(0, 10);
      const startKey = startDate.toISOString().slice(0, 10);

      const moodsQuery = userDocument.collection("moods")
          .where("date", ">=", startKey)
          .where("date", "<=", todayKey);

      const summaryDocument = userDocument
          .collection("moodSummaries")
          .doc("last7Days");

      await db.runTransaction(async (transaction) => {
        const snapshot = await transaction.get(moodsQuery);

        if (snapshot.empty) {
          transaction.delete(summaryDocument);
          return;
        }

        const moods = snapshot.docs.map((doc) => doc.data());

        const summary = calculateMoodSummary(moods);

        transaction.set(summaryDocument, {
          ...summary,
          startDate: startKey,
          endDate: todayKey,
          updatedAt: FieldValue.serverTimestamp(),
        });
      });
    },
);

exports.updateReminderSchedule = onDocumentWritten(
    "users/{uid}/preferences/notifications",
    async (event) => {
      const uid = event.params.uid;

      const userDocument = db.collection("users").doc(uid);

      const preferencesDocument = userDocument
          .collection("preferences")
          .doc("notifications");

      const scheduleDocument = userDocument
          .collection("reminderSchedules")
          .doc("current");

      await db.runTransaction(async (transaction) => {
        const snapshot = await transaction.get(preferencesDocument);

        if (!snapshot.exists) {
          transaction.delete(scheduleDocument);
          return;
        }

        const schedule = processReminderPreferences(snapshot.data());

        if (!schedule) {
          transaction.delete(scheduleDocument);
          return;
        }

        transaction.set(scheduleDocument, {
          ...schedule,
          updatedAt: FieldValue.serverTimestamp(),
        });
      });
    },
);

exports.sendScheduledReminders = onSchedule(
    {
      schedule: "every 1 minutes",
      timeZone: "UTC",
      maxInstances: 1,
      concurrency: 1,
    },
    async (event) => {
      const now = new Date(event.scheduleTime);

      const schedules = await db
          .collectionGroup("reminderSchedules")
          .get();

      for (const document of schedules.docs) {
        if (document.id !== "current" ||
                !document.data().enabled) {
          continue;
        }

        const userDocument = document.ref.parent.parent;

        try {
          await processUserReminders(
              db, userDocument, now,
          );
        } catch (error) {
          console.error(
              "Reminder processing failed:",
              error.code || error.name,
          );
        }
      }
    },
);
