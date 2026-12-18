-- MAISON Reservations module upgrade
-- Adds booking source, reference, tags and guest request metadata.
alter table public.reservations
 add column if not exists reference text,
 add column if not exists source text not null default 'Direct',
 add column if not exists source_detail text,
 add column if not exists tags text,
 add column if not exists occasion text,
 add column if not exists special_requests text,
 add column if not exists booked_at timestamptz not null default now();

update public.reservations
set reference = 'RSV-' || upper(substr(replace(id::text,'-',''),1,6))
where reference is null or reference = '';

create unique index if not exists reservations_property_reference_idx
 on public.reservations(property_id,reference)
 where reference is not null;

grant select,insert,update,delete on public.reservations to authenticated;
