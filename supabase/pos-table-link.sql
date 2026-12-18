-- MAISON POS: link a completed sale to its dining table when applicable.
alter table public.sales
  add column if not exists table_id uuid
  references public.dining_tables(id) on delete set null;

create index if not exists sales_property_created_idx
  on public.sales(property_id, created_at desc);
