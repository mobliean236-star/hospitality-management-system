create table if not exists public.daily_reports (
 id uuid primary key default gen_random_uuid(),
 property_id uuid not null references public.properties(id) on delete cascade,
 business_date date not null,
 report_html text not null,
 checklist_data jsonb not null default '[]'::jsonb,
 checklist_total integer not null default 0,
 checklist_completed integer not null default 0,
 sent_to text,
 sent_at timestamptz,
 created_by uuid references auth.users(id) on delete set null,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 unique(property_id,business_date)
);
alter table public.daily_reports enable row level security;
drop policy if exists "Members view daily reports" on public.daily_reports;
create policy "Members view daily reports" on public.daily_reports
 for select to authenticated using(public.is_property_member(property_id));
drop policy if exists "Managers manage daily reports" on public.daily_reports;
create policy "Managers manage daily reports" on public.daily_reports
 for all to authenticated
 using(public.is_property_member(property_id) and public.current_app_role() in ('owner','general_manager','fb_manager','supervisor'))
 with check(public.is_property_member(property_id) and public.current_app_role() in ('owner','general_manager','fb_manager','supervisor'));
grant select,insert,update on public.daily_reports to authenticated;
create index if not exists daily_reports_property_date_idx on public.daily_reports(property_id,business_date desc);