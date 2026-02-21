# Testing Guide

## Unit Tests Included
- `Tests/AuthViewModelTests.swift`
- `Tests/TasksViewModelTests.swift`
- `Tests/MedsReminderSchedulerTests.swift`
- `Tests/MockServices.swift`

## What Is Covered
- Auth validation and success callback behavior.
- Task filtering behavior (`due soon`) and reminder scheduling on create.
- Medication creation/logging flows with reminder scheduling integration.

## Run Tests
After generating the Xcode project:

```bash
cd FamilyOS
xcodegen generate
xcodebuild test -scheme FamilyOS -destination 'platform=iOS Simulator,name=iPhone 16'
```

Or run from Xcode: `Product > Test`.

## Suggested Next Tests
- Invite acceptance and membership transitions.
- Calendar CRUD view-model tests.
- Journal upload/download error paths.
- Notification reschedule behavior on edited medication schedules.
