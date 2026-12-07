const test = require("node:test");
const assert = require("node:assert/strict");

const {
  getLocalTime,
  isWithinQuietHours,
  evaluateReminder,
} = require("./reminder_policy");

const schedule = {
  enabled: true,
  quietHoursEnabled: true,
  quietStartMinutes: 1320,
  quietEndMinutes: 480,
  dailyLimit: 2,
  timeZone: "America/New_York",
};

const reminder = {
  enabled: true,
  hour: 20,
  minute: 0,
};

const localTime = {
  date: "2026-12-07",
  hour: 20,
  minute: 0,
};

test("Converts UTC to New York local time", () => {
  const now = new Date("2026-12-08T01:00:00Z");

  assert.deepEqual(
      getLocalTime(now, "America/New_York"),
      localTime,
  );
});

test("Converts UTC to Los Angeles local time", () => {
  const now = new Date("2026-12-08T01:00:00Z");

  assert.deepEqual(
      getLocalTime(now, "America/Los_Angeles"),
      {date: "2026-12-07", hour: 17, minute: 0},
  );
});

test("Handles local midnight correctly", () => {
  const now = new Date("2026-12-08T05:00:00Z");

  assert.deepEqual(
      getLocalTime(now, "America/New_York"),
      {date: "2026-12-08", hour: 0, minute: 0},
  );
});

test("Handles daylight saving time", () => {
  const now = new Date("2026-07-08T00:00:00Z");

  assert.deepEqual(
      getLocalTime(now, "America/New_York"),
      {date: "2026-07-07", hour: 20, minute: 0},
  );
});

test("Allows a valid scheduled reminder", () => {
  const result = evaluateReminder(
      reminder, schedule, localTime, 0,
  );

  assert.equal(result.allowed, true);
});

test("Suppresses disabled notifications", () => {
  const result = evaluateReminder(
      reminder,
      {...schedule, enabled: false},
      localTime,
      0,
  );

  assert.equal(result.allowed, false);
  assert.equal(result.reason, "Notifications are disabled.");
});

test("Suppresses an individually disabled reminder", () => {
  const result = evaluateReminder(
      {...reminder, enabled: false},
      schedule,
      localTime,
      0,
  );

  assert.equal(result.allowed, false);
  assert.equal(result.reason, "This reminder is disabled.");
});

test("Suppresses a reminder at the wrong time", () => {
  const result = evaluateReminder(
      reminder,
      schedule,
      {...localTime, minute: 1},
      0,
  );

  assert.equal(result.allowed, false);
});

test("Detects overnight quiet hours before midnight", () => {
  assert.equal(
      isWithinQuietHours(schedule, {hour: 23, minute: 0}),
      true,
  );
});

test("Detects overnight quiet hours after midnight", () => {
  assert.equal(
      isWithinQuietHours(schedule, {hour: 3, minute: 0}),
      true,
  );
});

test("Quiet hours include the starting time", () => {
  assert.equal(
      isWithinQuietHours(schedule, {hour: 22, minute: 0}),
      true,
  );
});

test("Quiet hours exclude the ending time", () => {
  assert.equal(
      isWithinQuietHours(schedule, {hour: 8, minute: 0}),
      false,
  );
});

test("Supports same-day quiet hours", () => {
  const customSchedule = {
    ...schedule,
    quietStartMinutes: 780,
    quietEndMinutes: 900,
  };

  assert.equal(
      isWithinQuietHours(
          customSchedule, {hour: 14, minute: 0},
      ),
      true,
  );

  assert.equal(
      isWithinQuietHours(
          customSchedule, {hour: 16, minute: 0},
      ),
      false,
  );
});

test("Allows reminders when quiet hours are disabled", () => {
  assert.equal(
      isWithinQuietHours(
          {...schedule, quietHoursEnabled: false},
          {hour: 23, minute: 0},
      ),
      false,
  );
});

test("Suppresses a scheduled reminder during quiet hours", () => {
  const result = evaluateReminder(
      {...reminder, hour: 23},
      schedule,
      {...localTime, hour: 23},
      0,
  );

  assert.equal(result.allowed, false);
  assert.equal(
      result.reason,
      "The reminder falls within quiet hours.",
  );
});

test("Allows reminders below the daily limit", () => {
  const result = evaluateReminder(
      reminder, schedule, localTime, 1,
  );

  assert.equal(result.allowed, true);
});

test("Suppresses reminders when the daily limit is reached", () => {
  const result = evaluateReminder(
      reminder, schedule, localTime, 2,
  );

  assert.equal(result.allowed, false);
  assert.equal(
      result.reason,
      "The daily reminder limit has been reached.",
  );
});

test("Enforces a reduced daily limit", () => {
  const result = evaluateReminder(
      reminder,
      {...schedule, dailyLimit: 1},
      localTime,
      1,
  );

  assert.equal(result.allowed, false);
});
