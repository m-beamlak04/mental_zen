/**
 * Calculates the average rating and trend from recent mood entries.
 * @param {Array<Object>} moods The mood entries to summarize.
 * @return {Object} The calculated mood summary.
 */
function calculateMoodSummary(moods) {
  const validMoods = moods
      .filter((mood) => Number.isInteger(mood.rating) &&
            mood.rating >= 1 && mood.rating <= 5)
      .sort((a, b) => a.date.localeCompare(b.date));

  const entryCount = validMoods.length;

  let averageRating = null;
  let trend = "insufficientData";

  if (entryCount > 0) {
    const total = validMoods.reduce(
        (sum, mood) => sum + mood.rating, 0);

    averageRating = total / entryCount;
  }

  if (entryCount >= 3) {
    const midpoint = Math.floor(entryCount / 2);

    const earlierMoods = validMoods.slice(0, midpoint);
    const laterMoods = validMoods.slice(midpoint);

    const earlierAverage = earlierMoods.reduce(
        (sum, mood) => sum + mood.rating, 0) /
            earlierMoods.length;

    const laterAverage = laterMoods.reduce(
        (sum, mood) => sum + mood.rating, 0) /
            laterMoods.length;

    const difference = laterAverage - earlierAverage;

    if (difference >= 0.5) {
      trend = "improving";
    } else if (difference <= -0.5) {
      trend = "declining";
    } else {
      trend = "stable";
    }
  }

  return {
    period: "Last 7 days",
    averageRating,
    entryCount,
    trend,
  };
}

module.exports = {calculateMoodSummary};
