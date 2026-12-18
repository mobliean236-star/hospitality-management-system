-- MAISON: fix profile visibility policy without self-referencing profiles under RLS.
create or replace function public.current_organization_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select organization_id
  from public.profiles
  where user_id = auth.uid() and is_active = true
  limit 1;
$$;

drop policy if exists "Users view organization profiles" on public.profiles;
create policy "Users view organization profiles"
on public.profiles for select to authenticated
using (organization_id = public.current_organization_id());

-- Allow a signed-in user to read their own profile row.
drop policy if exists "Users view own profile" on public.profiles;
create policy "Users view own profile"
on public.profiles for select to authenticated
using (user_id = auth.uid());
