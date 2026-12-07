const {test} = require("node:test");
const assert = require("node:assert/strict");
const {processReminderPreferences} = require("./reminder_preferences");

const defaultPreferences = {
  enabled: true,
  quietHoursEnabled: true,
  quietStartHour: 22,
  quietStartMinute: 0,
  quietEndHour: 8,
  quietEndMinute: 0,
  dailyLimit: 2,
  timeZone: "America/New_York",
};

test("Processes valid notification preferences", () => {
  const result = processReminderPreferences(defaultPreferences);

  assert.deepEqual(result, {
    enabled: true,
    quietHoursEnabled: true,
    quietStartMinutes: 1320,
    quietEndMinutes: 480,
    dailyLimit: 2,
    timeZone: "America/New_York",
  });
});

test("Preserves disabled notifications", () => {
  const result = processReminderPreferences({
    ...defaultPreferences,
    enabled: false,
  });

  assert.equal(result.enabled, false);
});

test("Preserves disabled quiet hours", () => {
  const result = processReminderPreferences({
    ...defaultPreferences,
    quietHoursEnabled: false,
  });

  assert.equal(result.quietHoursEnabled, false);
});

test("Converts custom quiet hours correctly", () => {
  const result = processReminderPreferences({
    ...defaultPreferences,
    quietStartHour: 21,
    quietStartMinute: 30,
    quietEndHour: 7,
    quietEndMinute: 15,
  });

  assert.equal(result.quietStartMinutes, 1290);
  assert.equal(result.quietEndMinutes, 435);
});

test("Preserves a reduced daily reminder limit", () => {
  const result = processReminderPreferences({
    ...defaultPreferences,
    dailyLimit: 1,
  });

  assert.equal(result.dailyLimit, 1);
});

test("Accepts a different valid time zone", () => {
  const result = processReminderPreferences({
    ...defaultPreferences,
    timeZone: "America/Los_Angeles",
  });

  assert.equal(result.timeZone, "America/Los_Angeles");
});

test("Rejects missing time zone", () => {
  const result = processReminderPreferences({
    ...defaultPreferences,
    timeZone: null,
  });

  assert.equal(result, null);
});

test("Rejects invalid time zone", () => {
  const result = processReminderPreferences({
    ...defaultPreferences,
    timeZone: "Invalid/Timezone",
  });

  assert.equal(result, null);
});

test("Handles missing preferences", () => {
  assert.equal(processReminderPreferences(null), null);
});
