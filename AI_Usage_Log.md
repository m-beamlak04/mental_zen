
# AI Usage Log – Mental Zen

**Project:** Mental Zen – Mobile Development Project 2  
**AI Tool Used:** ChatGPT

## General AI Usage Disclosure

I used ChatGPT as a learning and development assistant while working on Mental Zen. My main uses were understanding 
Firebase concepts, setting up Firebase services, getting implementation guidance and code suggestions, troubleshooting 
problems, reviewing code, and finding different ways to test the application.

Since this project involved several Firebase services that I was less familiar with, I used ChatGPT to help me understand 
how these services work individually and how they can work together in my application. I also received assistance with 
organizing requirements and documentation.

I reviewed the suggested code and explanations, tested the application myself, and made decisions about what to keep, 
change, or leave out.

## AI Usage Entries

### Entry 1 – Understanding Firebase and Flutter Concepts
**Date:** November–December 2026 / Throughout development  
**AI Tool:** ChatGPT

**Prompt Summary:** Asked for explanations of concepts that I was not so familiar with or confused about, such as Firestore streams, transactions, 
security rules, composite indexes, Cloud Functions, and Firebase Messaging.

**Output Used:** Explanations, code examples, and walkthroughs of how these concepts could be used in Mental Zen.

**Verification:** Reviewed the related code, tested the features, and checked the results in the application and 
Firebase Console.

**Learning Reflection:** This helped me understand the purpose of each Firebase service instead of just knowing how to 
implement it. For example, I learned how Firestore streams allow the interface to update when data changes and how 
security rules restrict access to user-owned data.

### Entry 2 – Implementation Guidance and Debugging
**Date:** November 25–December 9, 2026  
**AI Tool:** ChatGPT

**Prompt Summary:** Asked for help when I was stuck on implementing some features, understanding code, and resolving 
problems encountered during development.

**Output Used:** Implementation code, debugging suggestions, code reviews, and possible solutions for journal image 
uploads, draft recovery, conflicting updates, reminders, and other features.

**Verification:** Reviewed the suggested changes, ran the application, and tested the affected features before committing 
changes to GitHub. Some suggestions were simplified or left out to avoid unnecessary complexity.

**Learning Reflection:** This helped me understand how different parts of the application work together. I also learned 
how to approach problems involving both the Flutter application and Firebase rather than assuming every problem was 
caused by the interface.

### Entry 3 – Notifications and Backend Logic
**Date:** December 2026 / During Firebase integration  
**AI Tool:** ChatGPT

**Prompt Summary:** Asked for help understanding Cloud Functions, scheduled reminders, notification delivery, quiet 
hours, and frequency limits.

**Output Used:** Backend implementation code, explanations of notification scheduling, deployment commands, and 
reminder policy examples.

**Verification:** Deployed the functions, tested reminder delivery and suppression, and checked the results in Firestore 
and the application.

**Learning Reflection:** I learned the difference between functions that run when Firestore data changes and functions 
that run on a schedule. I also learned why timezones and duplicate prevention are important when implementing personal 
reminders.

### Entry 4 – Testing and Finding Possible Issues
**Date:** November–December 2026 / Throughout development and testing  
**AI Tool:** ChatGPT

**Prompt Summary:** Asked ChatGPT to suggest testing scenarios and help create automated tests for different parts of 
the application.

**Output Used:** Manual testing checklists, unit and widget test code, Cloud Functions test code, and suggestions for 
testing edge cases.

**Verification:** Ran the automated tests and manually tested the suggested scenarios in my development environment. 
I also tested the release APK separately from the debug build.

**Learning Reflection:** This helped me think beyond whether a feature worked under normal conditions. I learned to 
consider invalid inputs, account isolation, missing data, conflicting updates, and situations where reminders should 
not be delivered.

### Entry 5 – Reflection AI
**Date:** December 3–5, 2026  
**AI Tool:** ChatGPT

**Prompt Summary:** Asked for help designing, implementing, and evaluating a rule-based reflection helper using recent 
mood ratings.

**Output Used:** Mood classification rules, reflection prompt suggestions, implementation code, baseline explanations, 
and evaluation scenarios.

**Verification:** Reviewed the reflection logic and ran the evaluation using 12 predefined mood history scenarios. 
Reflection AI matched 12 out of 12 expected categories, while the fixed baseline matched 5 out of 12.

**Learning Reflection:** I learned how a rule-based approach can provide useful suggestions without requiring a trained 
AI model. I also learned why the application should provide a general prompt when there is not enough mood data instead 
of assuming a mood pattern.

Reflection AI does not use an external AI service or analyze private journal text, mood notes, or images.

## Final Reflection

Overall, ChatGPT was useful for learning, implementation guidance, debugging, testing, and reviewing my work. Since 
I was developing this project alone and working with several Firebase services, it helped me break down more complicated 
features into smaller steps.

One important thing I learned is that AI-generated code and suggestions still need to be reviewed and tested. 
Not every suggestion was necessary or suitable for my application, so I made decisions based on the project requirements 
and actual testing results.
