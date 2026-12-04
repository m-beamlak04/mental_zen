# Reflection AI Evaluation

**Date:** December 4, 2026

## Approach

For Mental Zen, I implemented a simple rule-based AI feature that suggests journal prompts based on the user's mood 
ratings from the past seven days.

The feature compares the average of the earlier and later mood ratings to determine whether the user's mood ratings 
are improving, declining, or remaining stable. Based on the result, it provides a reflection prompt along with a short 
explanation of why it was selected. If there are fewer than three mood entries or the data is invalid or unavailable, 
the app provides a general reflection prompt instead of assuming a mood pattern.

## Non-AI Baseline

For my baseline, I used a fixed reflection prompt:

"How was your day?"

Unlike the AI approach, the baseline does not consider the user's mood history and provides the same prompt regardless 
of their mood ratings. The goal of the comparison is to determine whether using recent mood ratings allows the app to 
provide more relevant reflection prompts.

## Evaluation Metric

I used Prompt Category Accuracy (%) to measure how often the selected prompt category matches the expected category for 
each test case.

The four possible categories are improving, declining, stable, and general.

## Evaluation Results

I used 12 fixed test cases with synthetic mood data to compare the AI approach against the baseline.

- Rule-based Reflection AI: 12/12 correct (100%)
- Fixed non-AI baseline: 5/12 correct (41.67%)
- Improvement: 58.33 percentage points

The AI approach correctly identified the expected category in all 12 cases. The baseline was correct in five cases 
where a general reflection prompt was the expected result.

## Additional Testing

I also tested how the feature handles different situations, including:

- Missing mood entries.
- Invalid ratings and dates.
- Duplicate mood entries.
- Mood entries provided out of order.
- Changes to private mood notes.
- General fallback behavior.

All 18 automated tests passed.

## Privacy and Safety

The Reflection AI feature only uses mood ratings and dates when selecting a prompt. It does not analyze private mood 
notes, journal text, or images. No external AI service is used. The app also explains how the prompt was selected and 
informs users that the suggestion is intended for personal reflection, not medical advice or diagnosis.

## Limitations

Although the AI approach achieved 100% accuracy in my test cases, this does not mean that every user will find the 
suggested prompts helpful. The evaluation uses synthetic mood data to check whether the implemented rules work as expected.

Missing mood entries may also affect the identified pattern. If there is not enough valid information, the app provides 
the general reflection prompt instead.

The automated retrieval failure test checks the fallback response but does not simulate an actual Firebase network 
failure.

## Running the Tests

The tests can be reproduced by running the following command from the project root:

`flutter test test/reflection_service_test.dart`

Result: All 18 tests passed.