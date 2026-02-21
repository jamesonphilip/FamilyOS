# FamilyOS (iOS MVP)

FamilyOS is an iOS-first SwiftUI app for parents/caregivers to coordinate family life: shared calendar, journal memories with photos, meds + reminders, and honey-do tasks.

## Documentation Index
- Architecture: `docs/ARCHITECTURE.md`
- Backend setup (Supabase): `docs/BACKEND_SETUP.md`
- Security model and hardening notes: `docs/SECURITY.md`
- Testing: `docs/TESTING.md`
- Release workflow: `docs/RELEASE.md`
- Contribution guidelines: `CONTRIBUTING.md`
- License: `LICENSE`

## Stack Choice
- Backend: **Supabase**
- Rationale: Postgres + RLS gives strong household-level access control, first-party auth/session model, and built-in storage for journal photos with minimal backend code.

## 1. Brief Plan
1. Build app shell + DI + MVVM service abstractions.
2. Implement auth/session persistence + onboarding + household create/join.
3. Implement household-scoped CRUD for Calendar, Journal (+photo upload), Meds (+logs/schedules), Tasks.
4. Add invite flow, local notification scheduling/rescheduling, settings/permissions UX.
5. Add RLS policies and unit tests for key view models.

## 2. Project Structure
```text
FamilyOS/
  App/
  Core/
    Config/
    DI/
    Extensions/
    Models/
    Utilities/
  Services/
    Protocols/
    Supabase/
    Local/
  Features/
    Auth/
    Household/
    Home/
    Calendar/
    Journal/
    Meds/
    Tasks/
    Notifications/
    Settings/
  Database/
    schema.sql
    policies.sql
  Tests/
  project.yml
```

## 3. Local Setup
1. Create a Supabase project.
2. In Supabase SQL editor run `Database/schema.sql`, then `Database/policies.sql`.
3. In Supabase Auth settings:
   - Enable email/password auth.
   - Disable email confirmation for easier MVP onboarding (optional).
4. Install XcodeGen (if needed): `brew install xcodegen`.
5. Copy `App/Config/Secrets.example.xcconfig` to `App/Config/Secrets.xcconfig` and fill:
   - `SUPABASE_URL`
   - `SUPABASE_ANON_KEY`
6. Generate project: `xcodegen generate` (from `FamilyOS/`).
7. Open `FamilyOS.xcodeproj` in Xcode, select a simulator, and run.

## 4. Running Tests
- In Xcode: `Product > Test`
- Or CLI after project generation: `xcodebuild test -scheme FamilyOS -destination 'platform=iOS Simulator,name=iPhone 16'`

## 5. Security Checklist (Implemented)
- No hardcoded secrets in source.
- Supabase keys loaded from build config.
- Auth session persisted in Keychain (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`).
- Household-scoped RLS for all core tables.
- Private storage bucket for journal photos + membership-based storage policies.
- Invite acceptance enforced by DB function (`accept_invite`) and expiry checks.

## 6. Production Gaps (Next)
- APNs push notifications + remote reminder sync across devices.
- Background refresh for medication/task schedule reconciliation.
- Audit logging and admin actions (invite revocation history, membership changes).
- Media encryption strategy and moderation/scanning if required.
- CI pipeline for tests, linting, migration checks, and secret scanning.

## GitHub CI
- Included workflow: `.github/workflows/ios-ci.yml`
- Runs on pushes/PRs to `main`
- Generates project with XcodeGen and runs unit tests
