# FamilyOS Architecture

## Goals
- iOS-first SwiftUI app with clear MVVM boundaries.
- Async/await service APIs for backend and platform operations.
- Testable view models with protocol-driven dependency injection.
- Secure defaults for auth session and household data isolation.

## Layering
- `App/`: app entry, route decisions, tab composition.
- `Features/`: UI + feature-specific view models.
- `Services/Protocols/`: feature-agnostic contracts used by view models.
- `Services/Supabase/`: backend implementations.
- `Services/Local/`: platform implementations (local notifications, in-app feed storage).
- `Core/`: shared models, config loading, errors, utilities.

## MVVM Rules
- Views only bind to observable state and invoke view-model intents.
- ViewModels coordinate validation, orchestration, and UI state.
- Services encapsulate persistence/network side effects.
- Domain models are shared and Codable to map directly with Supabase rows.

## App Flow
1. `FamilyOSApp` loads container and `AppViewModel`.
2. `AppViewModel.start()` attempts session restore.
3. Routes:
   - `.auth` -> Sign in/up/reset.
   - `.onboarding` -> create or join household.
   - `.main` -> tab shell with Home/Calendar/Journal/Meds/Tasks/Settings.

## Data Access
- All shared rows include `household_id` and are protected by RLS policies.
- Household membership is the core authorization gate.
- Invite acceptance uses DB function `accept_invite(...)` to safely add membership.

## Notifications
- `LocalNotificationService` schedules/cancels:
  - Medication reminders from schedules.
  - Task due reminders.
- In-app notification feed is stored via `InAppNotificationStore` actor and surfaced in Settings.

## Media Handling
- Journal photos upload to private Supabase Storage bucket `journal-photos`.
- Storage paths include household id.
- Downloaded images are cached in memory via `ImageCache`.

## Test Strategy
- Unit tests focus on view-model behavior and reminder orchestration.
- Service protocols allow pure mock implementations in `Tests/MockServices.swift`.
