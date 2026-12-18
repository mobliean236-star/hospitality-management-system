-- MAISON: reservation duration and seating timestamps.
alter table public.reservations
  add column if not exists duration_minutes integer not null default 120
  check (duration_minutes between 30 and 480),
  add column if not exists seated_at timestamptz,
  add column if not exists completed_at timestamptz;
