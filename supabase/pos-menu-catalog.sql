-- MAISON POS: property-specific menu catalog.
create table if not exists public.menu_items (
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references public.properties(id) on delete cascade,
  name text not null,
  category text not null default 'Other',
  description text,
  price numeric(12,2) not null check(price >= 0),
  is_available boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(property_id, name)
);

create index if not exists menu_items_property_category_idx
  on public.menu_items(property_id, category, sort_order);

alter table public.menu_items enable row level security;

drop policy if exists "Members view menu items" on public.menu_items;
create policy "Members view menu items" on public.menu_items
  for select to authenticated
  using (public.is_property_member(property_id));

drop policy if exists "Managers manage menu items" on public.menu_items;
create policy "Managers manage menu items" on public.menu_items
  for all to authenticated
  using (
    public.is_property_member(property_id)
    and public.current_app_role() in ('owner','general_manager','fb_manager','supervisor')
  )
  with check (
    public.is_property_member(property_id)
    and public.current_app_role() in ('owner','general_manager','fb_manager','supervisor')
  );

grant select, insert, update, delete on public.menu_items to authenticated;
