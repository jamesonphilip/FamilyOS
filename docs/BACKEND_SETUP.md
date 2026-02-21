# Supabase Backend Setup

## Prerequisites
- Supabase account and project.
- Access to SQL Editor and Storage settings.

## 1) Create Project
1. Create a new Supabase project.
2. Keep region close to primary users.

## 2) Apply Schema and Policies
Run SQL in this order:
1. `Database/schema.sql`
2. `Database/policies.sql`

This creates:
- Tables, enums, indexes, helper functions
- `accept_invite(...)` RPC
- Storage bucket: `journal-photos`
- Row-level security for all data tables and storage objects

## 3) Auth Configuration
In Authentication settings:
- Enable Email provider.
- Enable email/password sign-in.
- For faster MVP testing: optionally disable email confirmation.

## 4) Get API Keys
From Project Settings -> API:
- Project URL
- anon public key

## 5) Configure iOS App
Copy file:
- `App/Config/Secrets.example.xcconfig` -> `App/Config/Secrets.xcconfig`

Set:
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`

## 6) Storage Verification
Confirm bucket exists:
- `journal-photos`
- `public = false`

## 7) Smoke Test Checklist
1. Sign up in app.
2. Create household.
3. Create invite and join from second account.
4. Add event/task/medication/journal entry.
5. Upload journal photo.
6. Confirm second household member sees shared records.
