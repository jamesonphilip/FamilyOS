# Security Notes

## Implemented Controls
- No secrets committed in source.
- Runtime config loaded from Info.plist keys populated by `Secrets.xcconfig`.
- Auth session persisted in Keychain using `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`.
- Database access enforced by Supabase RLS with household membership checks.
- Private journal media bucket with storage object policies tied to household membership.
- Invite acceptance validates status, expiry, and optional email via DB function.

## Access Control Model
- Primary boundary: `household_id`.
- Every shared resource row is readable/writable only by household members.
- Owner checks are used for privileged household updates.

## Sensitive Data
- Auth tokens stored only in Keychain.
- No plaintext token persistence in `UserDefaults`.
- Journal photos are not exposed via public URLs.

## Recommended Production Hardening
- Enforce verified email and optional MFA.
- Add API rate limiting/abuse controls for auth and invite operations.
- Add audit log table for membership changes and invite lifecycle events.
- Add periodic policy regression tests.
- Add secure backup/restore and incident response procedures.
- Add static analysis and dependency vulnerability scanning in CI.

## Security Testing Suggestions
- Multi-account boundary tests (cross-household read/write denial).
- Expired invite rejection tests.
- Storage path tampering tests against RLS storage policies.
- Notification permission denial UX checks.
