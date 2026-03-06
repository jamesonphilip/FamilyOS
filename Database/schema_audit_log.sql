-- Migration: audit_log
-- Immutable append-only table tracking significant actions within a household.
-- Useful for compliance, debugging, and admin transparency.

create type public.audit_action as enum (
    'invite_created',
    'invite_accepted',
    'invite_revoked',
    'member_joined',
    'member_removed',
    'household_updated',
    'medication_created',
    'medication_updated',
    'medication_deleted',
    'medication_dose_logged',
    'task_created',
    'task_updated',
    'task_deleted',
    'journal_entry_created',
    'journal_entry_deleted'
);

create table if not exists public.audit_log (
    id           uuid primary key default gen_random_uuid(),
    household_id uuid not null references public.households(id) on delete cascade,
    actor_id     uuid not null references auth.users(id) on delete cascade,
    action       public.audit_action not null,
    target_type  text,          -- e.g. 'medication', 'task', 'invite'
    target_id    uuid,          -- the affected row's ID
    metadata     jsonb,         -- arbitrary extra context
    created_at   timestamptz not null default now()
);

-- Indexes for common query patterns
create index if not exists audit_log_household_time_idx
    on public.audit_log (household_id, created_at desc);

create index if not exists audit_log_actor_idx
    on public.audit_log (actor_id);

-- RLS: household members can read their household's log;
--      only the system / service role can insert.
alter table public.audit_log enable row level security;

create policy "audit_log: household members select"
    on public.audit_log for select
    using (public.is_household_member(household_id));

-- Inserts are performed via service-role or trusted server functions only.
-- Client code should never have insert permission.
