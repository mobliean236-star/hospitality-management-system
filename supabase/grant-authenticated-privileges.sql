-- MAISON: grant the authenticated browser role the SQL privileges
-- needed to read its profile. Row Level Security still limits which rows
-- can be read; this does not bypass the policies.
grant usage on schema public to authenticated;
grant select on table public.profiles to authenticated;
grant execute on function public.current_organization_id() to authenticated;
grant execute on function public.is_property_member(uuid) to authenticated;
grant execute on function public.current_app_role() to authenticated;

-- Read access for the initial application modules.
grant select on table public.organizations to authenticated;
grant select on table public.properties to authenticated;
grant select on table public.property_memberships to authenticated;
grant select on table public.reservations to authenticated;
grant select on table public.staff_shifts to authenticated;
grant select on table public.daily_checklists to authenticated;
grant select on table public.inventory_items to authenticated;
grant select on table public.sales to authenticated;
grant select on table public.sale_items to authenticated;
grant select on table public.service_reports to authenticated;

-- Limited writes remain controlled by the table's RLS policies.
grant insert, update, delete on table public.reservations to authenticated;
grant insert, update, delete on table public.daily_checklists to authenticated;
grant insert, update, delete on table public.staff_shifts to authenticated;
grant insert, update, delete on table public.inventory_items to authenticated;
grant insert on table public.sales to authenticated;
grant insert on table public.sale_items to authenticated;
grant insert, update, delete on table public.service_reports to authenticated;
