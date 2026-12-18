-- MAISON: open restaurant orders and kitchen tickets.
create table if not exists public.restaurant_orders (
 id uuid primary key default gen_random_uuid(),
 property_id uuid not null references public.properties(id) on delete cascade,
 order_number text not null,
 table_id uuid references public.dining_tables(id) on delete set null,
 guest_name text,
 notes text,
 status text not null default 'open' check(status in ('open','sent','preparing','ready','served','paid','cancelled')),
 subtotal numeric(12,2) not null default 0,
 created_by uuid references auth.users(id) on delete set null,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 unique(property_id,order_number)
);
create table if not exists public.restaurant_order_items (
 id uuid primary key default gen_random_uuid(),
 order_id uuid not null references public.restaurant_orders(id) on delete cascade,
 item_name text not null,
 quantity numeric(12,3) not null check(quantity>0),
 unit_price numeric(12,2) not null check(unit_price>=0),
 line_total numeric(12,2) not null check(line_total>=0),
 notes text,
 status text not null default 'new' check(status in ('new','preparing','ready','served','cancelled')),
 created_at timestamptz not null default now()
);
create index if not exists restaurant_orders_property_status_idx on public.restaurant_orders(property_id,status,created_at desc);
create index if not exists restaurant_order_items_order_idx on public.restaurant_order_items(order_id,created_at);
alter table public.restaurant_orders enable row level security;
alter table public.restaurant_order_items enable row level security;
drop policy if exists "Members manage restaurant orders" on public.restaurant_orders;
create policy "Members manage restaurant orders" on public.restaurant_orders for all to authenticated
 using(public.is_property_member(property_id)) with check(public.is_property_member(property_id));
drop policy if exists "Members manage restaurant order items" on public.restaurant_order_items;
create policy "Members manage restaurant order items" on public.restaurant_order_items for all to authenticated
 using(exists(select 1 from public.restaurant_orders o where o.id=order_id and public.is_property_member(o.property_id)))
 with check(exists(select 1 from public.restaurant_orders o where o.id=order_id and public.is_property_member(o.property_id)));
grant select,insert,update,delete on public.restaurant_orders,public.restaurant_order_items to authenticated;
