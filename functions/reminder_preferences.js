/**
 * Processes notification preferences for backend scheduling.
 * @param {Object} preferences User notification preferences.
 * @return {Object|null} Processed scheduling preferences.
 */
function processReminderPreferences(preferences) {
  if (!preferences || !preferences.timeZone) {
    return null;
  }

  try {
    new Intl.DateTimeFormat("en-US", {
      timeZone: preferences.timeZone,
    });
  } catch (error) {
    return null;
  }

  const quietStartMinutes =
        preferences.quietStartHour * 60 +
        preferences.quietStartMinute;

  const quietEndMinutes =
        preferences.quietEndHour * 60 +
        preferences.quietEndMinute;

  return {
    enabled: preferences.enabled,
    quietHoursEnabled: preferences.quietHoursEnabled,
    quietStartMinutes,
    quietEndMinutes,
    dailyLimit: preferences.dailyLimit,
    timeZone: preferences.timeZone,
  };
}

module.exports = {processReminderPreferences};
