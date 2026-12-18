# MAISON — Hospitality Management System

Multi-property hospitality operations platform, starting in Luang Prabang, Laos.

## Current status
The repository contains a responsive dashboard prototype and the initial Supabase schema. Dashboard figures and sample reservations are illustrative. Authentication and persistent app data are not connected yet.

## Planned modules
- Multi-property organization and access management
- Role-based staff accounts
- Reservations, guest notes, zones and tables
- Restaurant and coffee point of sale
- Daily operations checklists and shift handovers
- Staff schedules, inventory, recipes and suppliers
- Daily/monthly performance reports
- Service reports and incident tracking

## Supabase setup
1. Create a Supabase project.
2. Open SQL Editor in the Supabase dashboard.
3. Run supabase/schema.sql.
4. Keep the project URL and publishable/anon key in local deployment configuration. Never commit a service_role key.
5. Create the first organization, property, profile and property membership through SQL Editor. Keep public sign-up disabled until owner onboarding is implemented.

## Initial roles
owner, general_manager, fb_manager, supervisor, cashier, staff.

## Security
Row Level Security is enabled on the initial tables and access is scoped to property memberships. Review and test all policies before using real guest, employee or financial information. Fine-grained permissions, audit logs and production hardening remain required.

## Preview
This first version is a static HTML/CSS/JavaScript prototype. Open index.html in a browser or deploy with GitHub Pages. Supabase authentication and persistent data integration are the next development step.
