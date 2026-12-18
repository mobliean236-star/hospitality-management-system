-- MAISON: rebuild the dining floor plan for the current single active property.
-- Historical reservations, sales and kitchen orders are preserved.
-- Their table_id references become NULL when old tables are removed.
begin;

do $$
declare
  target_property uuid;
  property_count integer;
  zone_id uuid;
  zone_record record;
  table_label text;
  table_labels text[];
  zone_number integer;
begin
  select count(*) into property_count
  from public.properties
  where is_active = true;

  select id into target_property
  from public.properties
  where is_active = true
  order by created_at
  limit 1;

  if property_count <> 1 then
    raise exception 'Expected exactly one active property, found %. Stop without changing anything; select the target property explicitly first.', property_count;
  end if;

  -- Delete only this property's old zones. Foreign keys on reservations,
  -- sales and restaurant_orders set historical table references to NULL.
  delete from public.dining_areas
  where property_id = target_property;

  -- Define the five requested zones and table labels.
  for zone_record in
    select * from (values
      (1, array['1','2','3','4','5','6','7','8','9','10','11','12']::text[]),
      (2, array['20','20A','21','21A','22','22A','23','23A']::text[]),
      (3, array['30','31','32','33','34','35']::text[]),
      (4, array['40','41','42','43','44']::text[]),
      (5, array['50','50A','51','51A','52','52A','53','53A','54','54A','55','55A','56','56A']::text[])
    ) as z(zone_no, labels)
    order by zone_no
  loop
    insert into public.dining_areas(property_id, name, sort_order)
    values(target_property, 'Zone ' || zone_record.zone_no, zone_record.zone_no)
    returning id into zone_id;

    foreach table_label in array zone_record.labels
    loop
      insert into public.dining_tables(area_id, label, capacity, sort_order, is_active)
      values(zone_id, table_label, 2, 1, true);
    end loop;
  end loop;
end $$;

commit;

-- Verify the new floor plan:
select a.name as zone, t.label as table_name, t.capacity as seats
from public.dining_areas a
join public.dining_tables t on t.area_id = a.id
where a.name in ('Zone 1','Zone 2','Zone 3','Zone 4','Zone 5')
order by a.sort_order, t.sort_order, t.label;
