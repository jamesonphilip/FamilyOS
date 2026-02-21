create extension if not exists pgcrypto;

create type public.membership_role as enum ('owner', 'caregiver');
create type public.invite_status as enum ('pending', 'accepted', 'expired', 'revoked');
create type public.task_status as enum ('todo', 'in_progress', 'done');
create type public.medication_frequency as enum ('interval', 'daily', 'weekly');
create type public.medication_log_status as enum ('taken', 'skipped');

create table public.profiles (
    id uuid primary key references auth.users(id) on delete cascade,
    email text,
    full_name text not null,
    created_at timestamptz not null default now()
);

create table public.households (
    id uuid primary key default gen_random_uuid(),
    name text not null,
    invite_code text not null unique,
    created_by uuid not null references auth.users(id) on delete cascade,
    created_at timestamptz not null default now()
);

create table public.memberships (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references public.households(id) on delete cascade,
    user_id uuid not null references auth.users(id) on delete cascade,
    role public.membership_role not null default 'caregiver',
    created_at timestamptz not null default now(),
    unique(household_id, user_id)
);

create table public.family_members (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references public.households(id) on delete cascade,
    name text not null,
    avatar_url text,
    created_by uuid not null references auth.users(id) on delete cascade,
    created_at timestamptz not null default now()
);

create table public.calendar_events (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references public.households(id) on delete cascade,
    title text not null,
    start_at timestamptz not null,
    end_at timestamptz not null,
    all_day boolean not null default false,
    notes text,
    location text,
    assigned_member_ids uuid[] not null default '{}',
    created_by uuid not null references auth.users(id) on delete cascade,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint calendar_events_time_check check (end_at >= start_at)
);

create table public.journal_entries (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references public.households(id) on delete cascade,
    author_id uuid not null references auth.users(id) on delete cascade,
    note text not null default '',
    photo_urls text[] not null default '{}',
    tagged_member_ids uuid[] not null default '{}',
    entry_at timestamptz not null,
    created_at timestamptz not null default now()
);

create table public.medications (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references public.households(id) on delete cascade,
    family_member_id uuid not null references public.family_members(id) on delete cascade,
    name text not null,
    dosage text not null,
    instructions text not null,
    created_by uuid not null references auth.users(id) on delete cascade,
    created_at timestamptz not null default now()
);

create table public.medication_schedules (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references public.households(id) on delete cascade,
    medication_id uuid not null references public.medications(id) on delete cascade,
    frequency public.medication_frequency not null,
    interval_hours integer,
    times_of_day text[] not null default '{}',
    start_date timestamptz not null,
    end_date timestamptz,
    time_zone_identifier text not null,
    created_at timestamptz not null default now(),
    constraint medication_schedules_interval_check check (
        (frequency = 'interval' and interval_hours is not null)
        or (frequency <> 'interval' and interval_hours is null)
    )
);

create table public.medication_logs (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references public.households(id) on delete cascade,
    medication_id uuid not null references public.medications(id) on delete cascade,
    family_member_id uuid not null references public.family_members(id) on delete cascade,
    status public.medication_log_status not null,
    taken_at timestamptz not null,
    logged_by uuid not null references auth.users(id) on delete cascade,
    created_at timestamptz not null default now()
);

create table public.tasks (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references public.households(id) on delete cascade,
    title text not null,
    notes text,
    due_at timestamptz,
    assignee_member_id uuid references public.family_members(id) on delete set null,
    status public.task_status not null default 'todo',
    created_by uuid not null references auth.users(id) on delete cascade,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create table public.invites (
    id uuid primary key default gen_random_uuid(),
    household_id uuid not null references public.households(id) on delete cascade,
    email text,
    invite_code text not null unique,
    role public.membership_role not null default 'caregiver',
    status public.invite_status not null default 'pending',
    created_by uuid not null references auth.users(id) on delete cascade,
    accepted_by uuid references auth.users(id) on delete set null,
    accepted_at timestamptz,
    expires_at timestamptz not null,
    created_at timestamptz not null default now()
);

create index memberships_household_idx on public.memberships (household_id);
create index memberships_user_idx on public.memberships (user_id);
create index family_members_household_idx on public.family_members (household_id);
create index calendar_events_household_start_idx on public.calendar_events (household_id, start_at);
create index journal_entries_household_entry_idx on public.journal_entries (household_id, entry_at desc);
create index medications_household_idx on public.medications (household_id);
create index medication_schedules_household_idx on public.medication_schedules (household_id);
create index medication_logs_household_taken_idx on public.medication_logs (household_id, taken_at desc);
create index tasks_household_due_idx on public.tasks (household_id, due_at);
create index invites_household_status_idx on public.invites (household_id, status);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
    new.updated_at = now();
    return new;
end;
$$;

create trigger set_calendar_events_updated_at
before update on public.calendar_events
for each row execute function public.set_updated_at();

create trigger set_tasks_updated_at
before update on public.tasks
for each row execute function public.set_updated_at();

create or replace function public.is_household_member(target_household_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
    select exists (
        select 1
        from public.memberships m
        where m.household_id = target_household_id
          and m.user_id = auth.uid()
    );
$$;

create or replace function public.is_household_owner(target_household_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
    select exists (
        select 1
        from public.memberships m
        where m.household_id = target_household_id
          and m.user_id = auth.uid()
          and m.role = 'owner'
    );
$$;

create or replace function public.household_id_from_storage_path(path text)
returns uuid
language plpgsql
immutable
as $$
declare
    parts text[];
begin
    parts := storage.foldername(path);
    if array_length(parts, 1) < 2 then
        return null;
    end if;

    begin
        return parts[2]::uuid;
    exception
        when others then
            return null;
    end;
end;
$$;

create or replace function public.accept_invite(invite_code_input text)
returns setof public.households
language plpgsql
security definer
set search_path = public
as $$
declare
    invite_row public.invites;
    jwt_email text;
begin
    if auth.uid() is null then
        raise exception 'Unauthorized';
    end if;

    jwt_email := lower(coalesce(auth.jwt() ->> 'email', ''));

    select *
      into invite_row
      from public.invites i
     where upper(i.invite_code) = upper(invite_code_input)
       and i.status = 'pending'
       and i.expires_at > now()
     limit 1;

    if invite_row.id is null then
        raise exception 'Invalid invite code';
    end if;

    if invite_row.email is not null and lower(invite_row.email) <> jwt_email then
        raise exception 'Invite email does not match your account';
    end if;

    insert into public.memberships (household_id, user_id, role)
    values (invite_row.household_id, auth.uid(), invite_row.role)
    on conflict (household_id, user_id) do nothing;

    update public.invites
       set status = 'accepted',
           accepted_by = auth.uid(),
           accepted_at = now()
     where id = invite_row.id;

    return query
    select h.*
      from public.households h
     where h.id = invite_row.household_id;
end;
$$;

grant execute on function public.accept_invite(text) to authenticated;

insert into storage.buckets (id, name, public)
values ('journal-photos', 'journal-photos', false)
on conflict (id) do nothing;
