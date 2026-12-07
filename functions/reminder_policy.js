/**
 * Gets the user's local date and time.
 * @param {Date} now Current date and time.
 * @param {string} timeZone User's time zone.
 * @return {Object} Local date, hour and minute.
 */
function getLocalTime(now, timeZone) {
  const formatter = new Intl.DateTimeFormat("en-GB", {
    timeZone,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
  });

  const parts = Object.fromEntries(
      formatter.formatToParts(now)
          .map((part) => [part.type, part.value]),
  );

  return {
    date: `${parts.year}-${parts.month}-${parts.day}`,
    hour: Number(parts.hour),
    minute: Number(parts.minute),
  };
}

/**
 * Checks whether the current time falls within quiet hours.
 * @param {Object} schedule Processed notification preferences.
 * @param {Object} localTime User's local time.
 * @return {boolean} Whether quiet hours are active.
 */
function isWithinQuietHours(schedule, localTime) {
  if (!schedule.quietHoursEnabled) {
    return false;
  }

  const current = localTime.hour * 60 + localTime.minute;
  const start = schedule.quietStartMinutes;
  const end = schedule.quietEndMinutes;

  if (start === end) {
    return true;
  }

  if (start < end) {
    return current >= start && current < end;
  }

  return current >= start || current < end;
}

/**
 * Evaluates whether a reminder should be sent.
 * @param {Object} reminder Individual reminder settings.
 * @param {Object} schedule Processed notification preferences.
 * @param {Object} localTime User's local time.
 * @param {number} sentToday Daily reminder count.
 * @return {Object} Reminder decision and explanation.
 */
function evaluateReminder(reminder, schedule, localTime, sentToday) {
  if (!schedule.enabled) {
    return {
      allowed: false,
      reason: "Notifications are disabled.",
    };
  }

  if (!reminder.enabled) {
    return {
      allowed: false,
      reason: "This reminder is disabled.",
    };
  }

  if (localTime.hour !== reminder.hour ||
        localTime.minute !== reminder.minute) {
    return {
      allowed: false,
      reason: "It is not the scheduled reminder time.",
    };
  }

  if (isWithinQuietHours(schedule, localTime)) {
    return {
      allowed: false,
      reason: "The reminder falls within quiet hours.",
    };
  }

  if (sentToday >= schedule.dailyLimit) {
    return {
      allowed: false,
      reason: "The daily reminder limit has been reached.",
    };
  }

  return {
    allowed: true,
    reason: "All reminder conditions have been met.",
  };
}

module.exports = {
  getLocalTime,
  isWithinQuietHours,
  evaluateReminder,
};
