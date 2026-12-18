create extension if not exists pgcrypto;
create type public.app_role as enum ('owner','general_manager','fb_manager','supervisor','cashier','staff');
create type public.reservation_status as enum ('pending','confirmed','seated','completed','cancelled','no_show');

create table public.organizations (
 id uuid primary key default gen_random_uuid(), name text not null,
 base_currency text not null default 'LAK', created_at timestamptz not null default now()
);
create table public.properties (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete cascade,
 name text not null, city text not null default 'Luang Prabang',
 country text not null default 'Laos', timezone text not null default 'Asia/Vientiane',
 currency text not null default 'LAK', is_active boolean not null default true,
 created_at timestamptz not null default now(), unique(organization_id,name)
);
create table public.profiles (
 user_id uuid primary key references auth.users(id) on delete cascade,
 organization_id uuid not null references public.organizations(id) on delete cascade,
 full_name text not null, role public.app_role not null default 'staff',
 is_active boolean not null default true, created_at timestamptz not null default now()
);
create table public.property_memberships (
 property_id uuid not null references public.properties(id) on delete cascade,
 user_id uuid not null references public.profiles(user_id) on delete cascade,
 created_at timestamptz not null default now(), primary key(property_id,user_id)
);
create table public.reservations (
 id uuid primary key default gen_random_uuid(),
 property_id uuid not null references public.properties(id) on delete cascade,
 guest_name text not null, guest_contact text,
 guest_count integer not null check(guest_count>0), reservation_at timestamptz not null,
 area text, table_label text, notes text,
 status public.reservation_status not null default 'pending',
 created_by uuid references auth.users(id) on delete set null,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.staff_shifts (
 id uuid primary key default gen_random_uuid(),
 property_id uuid not null references public.properties(id) on delete cascade,
 user_id uuid not null references public.profiles(user_id) on delete cascade,
 shift_start timestamptz not null, shift_end timestamptz not null,
 department text, notes text, created_at timestamptz not null default now(),
 check(shift_end>shift_start)
);
create table public.daily_checklists (
 id uuid primary key default gen_random_uuid(),
 property_id uuid not null references public.properties(id) on delete cascade,
 task text not null, service_period text not null default 'daily',
 completed boolean not null default false,
 completed_by uuid references auth.users(id) on delete set null,
 completed_at timestamptz, business_date date not null default current_date,
 created_at timestamptz not null default now()
);
create table public.inventory_items (
 id uuid primary key default gen_random_uuid(),
 property_id uuid not null references public.properties(id) on delete cascade,
 name text not null, category text, unit text not null,
 quantity numeric(12,3) not null default 0, par_level numeric(12,3) not null default 0,
 unit_cost numeric(12,2), created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(), unique(property_id,name)
);
create table public.sales (
 id uuid primary key default gen_random_uuid(),
 property_id uuid not null references public.properties(id) on delete cascade,
 receipt_number text, business_date date not null default current_date,
 subtotal numeric(12,2) not null default 0, discount numeric(12,2) not null default 0,
 total numeric(12,2) not null default 0, currency text not null default 'LAK',
 payment_method text, created_by uuid references auth.users(id) on delete set null,
 created_at timestamptz not null default now()
);
create table public.sale_items (
 id uuid primary key default gen_random_uuid(),
 sale_id uuid not null references public.sales(id) on delete cascade,
 item_name text not null, quantity numeric(12,3) not null check(quantity>0),
 unit_price numeric(12,2) not null check(unit_price>=0),
 line_total numeric(12,2) not null check(line_total>=0)
);
create table public.service_reports (
 id uuid primary key default gen_random_uuid(),
 property_id uuid not null references public.properties(id) on delete cascade,
 business_date date not null default current_date, service_period text not null,
 guest_count integer not null default 0, walk_in_count integer not null default 0,
 summary text, incidents text, created_by uuid references auth.users(id) on delete set null,
 created_at timestamptz not null default now()
);

create index reservations_property_time_idx on public.reservations(property_id,reservation_at);
create index sales_property_date_idx on public.sales(property_id,business_date);
create index shifts_property_start_idx on public.staff_shifts(property_id,shift_start);
create index checklist_property_date_idx on public.daily_checklists(property_id,business_date);

create or replace function public.is_property_member(target_property uuid)
returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.property_memberships pm
 join public.profiles p on p.user_id=pm.user_id
 where pm.property_id=target_property and pm.user_id=auth.uid() and p.is_active=true);
$$;
create or replace function public.current_app_role()
returns public.app_role language sql stable security definer set search_path=public as $$
 select role from public.profiles where user_id=auth.uid() and is_active=true limit 1;
$$;

alter table public.organizations enable row level security;
alter table public.properties enable row level security;
alter table public.profiles enable row level security;
alter table public.property_memberships enable row level security;
alter table public.reservations enable row level security;
alter table public.staff_shifts enable row level security;
alter table public.daily_checklists enable row level security;
alter table public.inventory_items enable row level security;
alter table public.sales enable row level security;
alter table public.sale_items enable row level security;
alter table public.service_reports enable row level security;

create policy "Users view own organization" on public.organizations for select to authenticated
using(exists(select 1 from public.profiles p where p.organization_id=organizations.id and p.user_id=auth.uid() and p.is_active));
create policy "Members view assigned properties" on public.properties for select to authenticated
using(public.is_property_member(id));
create policy "Users view organization profiles" on public.profiles for select to authenticated
using(organization_id=(select p.organization_id from public.profiles p where p.user_id=auth.uid() and p.is_active limit 1));
create policy "Members view property memberships" on public.property_memberships for select to authenticated
using(public.is_property_member(property_id));
create policy "Members manage reservations" on public.reservations for all to authenticated
using(public.is_property_member(property_id)) with check(public.is_property_member(property_id));
create policy "Members view shifts" on public.staff_shifts for select to authenticated
using(public.is_property_member(property_id));
create policy "Managers manage shifts" on public.staff_shifts for all to authenticated
using(public.is_property_member(property_id) and public.current_app_role() in ('owner','general_manager','fb_manager','supervisor'))
with check(public.is_property_member(property_id) and public.current_app_role() in ('owner','general_manager','fb_manager','supervisor'));
create policy "Members manage checklists" on public.daily_checklists for all to authenticated
using(public.is_property_member(property_id)) with check(public.is_property_member(property_id));
create policy "Managers manage inventory" on public.inventory_items for all to authenticated
using(public.is_property_member(property_id) and public.current_app_role() in ('owner','general_manager','fb_manager','supervisor'))
with check(public.is_property_member(property_id) and public.current_app_role() in ('owner','general_manager','fb_manager','supervisor'));
create policy "Members view sales" on public.sales for select to authenticated
using(public.is_property_member(property_id));
create policy "Cashiers and managers create sales" on public.sales for insert to authenticated
with check(public.is_property_member(property_id) and public.current_app_role() in ('owner','general_manager','fb_manager','supervisor','cashier'));
create policy "Members view sale items" on public.sale_items for select to authenticated
using(exists(select 1 from public.sales s where s.id=sale_items.sale_id and public.is_property_member(s.property_id)));
create policy "Cashiers and managers create sale items" on public.sale_items for insert to authenticated
with check(exists(select 1 from public.sales s where s.id=sale_items.sale_id and public.is_property_member(s.property_id) and public.current_app_role() in ('owner','general_manager','fb_manager','supervisor','cashier')));
create policy "Members view service reports" on public.service_reports for select to authenticated
using(public.is_property_member(property_id));
create policy "Managers manage service reports" on public.service_reports for all to authenticated
using(public.is_property_member(property_id) and public.current_app_role() in ('owner','general_manager','fb_manager','supervisor'))
with check(public.is_property_member(property_id) and public.current_app_role() in ('owner','general_manager','fb_manager','supervisor'));

-- Bootstrap the first organization, property, profile and membership manually in the SQL Editor.
-- Do not expose the Supabase service_role key in frontend code.
