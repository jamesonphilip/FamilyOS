# Release and Deployment Notes

## Pre-Release Checklist
1. Confirm Supabase migrations (`schema.sql`, `policies.sql`) are applied to target environment.
2. Verify `Secrets.xcconfig` uses production URL/key.
3. Run unit tests and manual smoke checks on latest iOS simulator and at least one physical device.
4. Validate notification permission flow.
5. Validate photo upload/download behavior with realistic network conditions.

## Build Steps
1. Generate project: `xcodegen generate`.
2. Open `FamilyOS.xcodeproj`.
3. Configure signing and bundle identifier.
4. Archive and distribute through TestFlight.

## Operational Notes
- Monitor Supabase auth errors, RLS-denied query errors, storage upload failures.
- Track notification scheduling failures when permissions are denied.
- Keep database schema and app model changes synchronized.

## Post-Release Verification
- New account onboarding works.
- Household invite/join flow works across two real accounts.
- Shared tabs show consistent data across members.
