const {test} = require("node:test");
const assert = require("node:assert/strict");
const {calculateMoodSummary} = require("./mood_summary");

/**
 * Creates sample mood entries for testing.
 * @param {Array<number>} ratings The mood ratings.
 * @return {Array<Object>} The sample mood entries.
 */
function createMoods(ratings) {
  return ratings.map((rating, index) => ({
    date: `2026-12-0${index + 1}`,
    rating,
  }));
}

test("Detects improving mood trend", () => {
  const result = calculateMoodSummary(
      createMoods([2, 3, 4, 4, 5]));

  assert.equal(result.trend, "improving");
  assert.equal(result.averageRating, 3.6);
  assert.equal(result.entryCount, 5);
});

test("Detects declining mood trend", () => {
  const result = calculateMoodSummary(
      createMoods([5, 4, 4, 3, 2]));

  assert.equal(result.trend, "declining");
  assert.equal(result.averageRating, 3.6);
});

test("Detects stable mood trend", () => {
  const result = calculateMoodSummary(
      createMoods([3, 3, 3, 3, 3]));

  assert.equal(result.trend, "stable");
  assert.equal(result.averageRating, 3);
});

test("Handles insufficient mood entries", () => {
  const result = calculateMoodSummary(
      createMoods([3, 4]));

  assert.equal(result.trend, "insufficientData");
  assert.equal(result.averageRating, 3.5);
});

test("Handles empty mood entries", () => {
  const result = calculateMoodSummary([]);

  assert.equal(result.entryCount, 0);
  assert.equal(result.averageRating, null);
  assert.equal(result.trend, "insufficientData");
});

test("Ignores invalid mood ratings", () => {
  const result = calculateMoodSummary(
      createMoods([0, 3, 6, 4]));

  assert.equal(result.entryCount, 2);
  assert.equal(result.averageRating, 3.5);
});

test("Sorts mood entries before calculating trend", () => {
  const moods = createMoods([2, 3, 4, 5]).reverse();
  const result = calculateMoodSummary(moods);

  assert.equal(result.trend, "improving");
});

test("Recognizes exact improving threshold", () => {
  const result = calculateMoodSummary(
      createMoods([3, 3, 3, 4]));

  assert.equal(result.trend, "improving");
});

test("Recognizes exact declining threshold", () => {
  const result = calculateMoodSummary(
      createMoods([4, 3, 3, 3]));

  assert.equal(result.trend, "declining");
});
