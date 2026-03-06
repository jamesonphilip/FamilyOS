-- Migration: push_tokens
-- Stores APNs / FCM device tokens so that server-side Edge Functions can
-- deliver cross-device push notifications.

create table if not exists public.push_tokens (
    id          uuid primary key default gen_random_uuid(),
    user_id     uuid not null references auth.users(id) on delete cascade,
    token       text not null,
    platform    text not null default 'apns',   -- 'apns' | 'fcm'
    updated_at  timestamptz not null default now(),
    created_at  timestamptz not null default now(),
    unique (user_id, token)
);

create index if not exists push_tokens_user_idx on public.push_tokens (user_id);

-- RLS: users can only manage their own tokens
alter table public.push_tokens enable row level security;

create policy "push_tokens: owner select"
    on public.push_tokens for select
    using (auth.uid() = user_id);

create policy "push_tokens: owner insert"
    on public.push_tokens for insert
    with check (auth.uid() = user_id);

create policy "push_tokens: owner update"
    on public.push_tokens for update
    using (auth.uid() = user_id)
    with check (auth.uid() = user_id);

create policy "push_tokens: owner delete"
    on public.push_tokens for delete
    using (auth.uid() = user_id);
