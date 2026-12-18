-- MAISON dining floor plan: zones, tables, capacities and reservation assignment.
create table if not exists public.dining_areas (
 id uuid primary key default gen_random_uuid(),
 property_id uuid not null references public.properties(id) on delete cascade,
 name text not null,
 sort_order integer not null default 0,
 created_at timestamptz not null default now(),
 unique(property_id,name)
);
create table if not exists public.dining_tables (
 id uuid primary key default gen_random_uuid(),
 area_id uuid not null references public.dining_areas(id) on delete cascade,
 label text not null,
 capacity integer not null check(capacity>0 and capacity<=100),
 sort_order integer not null default 0,
 is_active boolean not null default true,
 created_at timestamptz not null default now(),
 unique(area_id,label)
);
alter table public.reservations
 add column if not exists table_id uuid references public.dining_tables(id) on delete set null;

create index if not exists dining_areas_property_idx on public.dining_areas(property_id,sort_order);
create index if not exists dining_tables_area_idx on public.dining_tables(area_id,sort_order);
create index if not exists reservations_table_time_idx on public.reservations(table_id,reservation_at);

alter table public.dining_areas enable row level security;
alter table public.dining_tables enable row level security;

drop policy if exists "Members manage dining areas" on public.dining_areas;
create policy "Members manage dining areas" on public.dining_areas
 for all to authenticated using(public.is_property_member(property_id))
 with check(public.is_property_member(property_id));

drop policy if exists "Members manage dining tables" on public.dining_tables;
create policy "Members manage dining tables" on public.dining_tables
 for all to authenticated using(exists(
  select 1 from public.dining_areas a
  where a.id=dining_tables.area_id and public.is_property_member(a.property_id)
 )) with check(exists(
  select 1 from public.dining_areas a
  where a.id=dining_tables.area_id and public.is_property_member(a.property_id)
 ));

grant select,insert,update,delete on public.dining_areas to authenticated;
grant select,insert,update,delete on public.dining_tables to authenticated;
grant select,insert,update,delete on public.reservations to authenticated;
