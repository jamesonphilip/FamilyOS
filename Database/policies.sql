alter table public.profiles enable row level security;
alter table public.households enable row level security;
alter table public.memberships enable row level security;
alter table public.family_members enable row level security;
alter table public.calendar_events enable row level security;
alter table public.journal_entries enable row level security;
alter table public.medications enable row level security;
alter table public.medication_schedules enable row level security;
alter table public.medication_logs enable row level security;
alter table public.tasks enable row level security;
alter table public.invites enable row level security;

create policy "profiles_select_own"
on public.profiles
for select
using (id = auth.uid());

create policy "profiles_insert_own"
on public.profiles
for insert
with check (id = auth.uid());

create policy "profiles_update_own"
on public.profiles
for update
using (id = auth.uid())
with check (id = auth.uid());

create policy "households_select_member"
on public.households
for select
using (public.is_household_member(id));

create policy "households_insert_owner"
on public.households
for insert
with check (created_by = auth.uid());

create policy "households_update_owner"
on public.households
for update
using (public.is_household_owner(id))
with check (public.is_household_owner(id));

create policy "households_delete_owner"
on public.households
for delete
using (public.is_household_owner(id));

create policy "memberships_select_member"
on public.memberships
for select
using (public.is_household_member(household_id));

create policy "memberships_insert_self"
on public.memberships
for insert
with check (
    user_id = auth.uid()
    and (
        exists (
            select 1
            from public.households h
            where h.id = memberships.household_id
              and h.created_by = auth.uid()
        )
        or exists (
            select 1
            from public.invites i
            where i.household_id = memberships.household_id
              and i.status = 'pending'
              and i.expires_at > now()
              and (
                  i.email is null
                  or lower(i.email) = lower(coalesce(auth.jwt() ->> 'email', ''))
              )
        )
    )
);

create policy "memberships_delete_owner"
on public.memberships
for delete
using (public.is_household_owner(household_id));

create policy "family_members_select_member"
on public.family_members
for select
using (public.is_household_member(household_id));

create policy "family_members_insert_member"
on public.family_members
for insert
with check (
    public.is_household_member(household_id)
    and created_by = auth.uid()
);

create policy "family_members_update_member"
on public.family_members
for update
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id));

create policy "family_members_delete_member"
on public.family_members
for delete
using (public.is_household_member(household_id));

create policy "calendar_events_select_member"
on public.calendar_events
for select
using (public.is_household_member(household_id));

create policy "calendar_events_insert_member"
on public.calendar_events
for insert
with check (
    public.is_household_member(household_id)
    and created_by = auth.uid()
);

create policy "calendar_events_update_member"
on public.calendar_events
for update
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id));

create policy "calendar_events_delete_member"
on public.calendar_events
for delete
using (public.is_household_member(household_id));

create policy "journal_entries_select_member"
on public.journal_entries
for select
using (public.is_household_member(household_id));

create policy "journal_entries_insert_member"
on public.journal_entries
for insert
with check (
    public.is_household_member(household_id)
    and author_id = auth.uid()
);

create policy "journal_entries_delete_member"
on public.journal_entries
for delete
using (public.is_household_member(household_id));

create policy "medications_select_member"
on public.medications
for select
using (public.is_household_member(household_id));

create policy "medications_insert_member"
on public.medications
for insert
with check (
    public.is_household_member(household_id)
    and created_by = auth.uid()
);

create policy "medications_update_member"
on public.medications
for update
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id));

create policy "medications_delete_member"
on public.medications
for delete
using (public.is_household_member(household_id));

create policy "medication_schedules_select_member"
on public.medication_schedules
for select
using (public.is_household_member(household_id));

create policy "medication_schedules_insert_member"
on public.medication_schedules
for insert
with check (public.is_household_member(household_id));

create policy "medication_schedules_update_member"
on public.medication_schedules
for update
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id));

create policy "medication_schedules_delete_member"
on public.medication_schedules
for delete
using (public.is_household_member(household_id));

create policy "medication_logs_select_member"
on public.medication_logs
for select
using (public.is_household_member(household_id));

create policy "medication_logs_insert_member"
on public.medication_logs
for insert
with check (
    public.is_household_member(household_id)
    and logged_by = auth.uid()
);

create policy "tasks_select_member"
on public.tasks
for select
using (public.is_household_member(household_id));

create policy "tasks_insert_member"
on public.tasks
for insert
with check (
    public.is_household_member(household_id)
    and created_by = auth.uid()
);

create policy "tasks_update_member"
on public.tasks
for update
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id));

create policy "tasks_delete_member"
on public.tasks
for delete
using (public.is_household_member(household_id));

create policy "invites_select_member"
on public.invites
for select
using (public.is_household_member(household_id));

create policy "invites_insert_member"
on public.invites
for insert
with check (
    public.is_household_member(household_id)
    and created_by = auth.uid()
);

create policy "invites_update_member"
on public.invites
for update
using (public.is_household_member(household_id))
with check (public.is_household_member(household_id));

create policy "invites_delete_member"
on public.invites
for delete
using (public.is_household_member(household_id));

alter table storage.objects enable row level security;

create policy "journal_storage_select_member"
on storage.objects
for select
to authenticated
using (
    bucket_id = 'journal-photos'
    and public.is_household_member(public.household_id_from_storage_path(name))
);

create policy "journal_storage_insert_member"
on storage.objects
for insert
to authenticated
with check (
    bucket_id = 'journal-photos'
    and public.is_household_member(public.household_id_from_storage_path(name))
    and owner = auth.uid()
);

create policy "journal_storage_delete_member"
on storage.objects
for delete
to authenticated
using (
    bucket_id = 'journal-photos'
    and public.is_household_member(public.household_id_from_storage_path(name))
);
