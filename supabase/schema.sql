-- Lunora shop database (Supabase / Postgres).
-- Run this whole file once: Supabase dashboard > SQL Editor > New query > paste > Run.
-- It is safe to run again: products are updated, orders are kept.

-- 1) Products: visitors can read them, nobody can change them from the website.
create table if not exists public.products (
  slug        text primary key,               -- aura, tempo, pulse, frame (matches the 3D models)
  sort        int  not null default 0,
  name        text not null,
  category    text not null,
  price       numeric(10,2) not null check (price >= 0),
  description text not null,
  specs       jsonb not null default '[]',    -- [["Battery","60 h"], ...] (first 3 are shown)
  colors      jsonb not null default '[]',    -- [["Black","#1c1c1f"], ...] (name + hex)
  active      boolean not null default true,
  created_at  timestamptz not null default now()
);

alter table public.products enable row level security;

drop policy if exists "products are public" on public.products;
create policy "products are public"
  on public.products for select
  to anon, authenticated
  using (active);

-- 2) Orders: visitors can only add an order. Only you can read them (in the dashboard).
create table if not exists public.orders (
  id             uuid primary key default gen_random_uuid(),
  created_at     timestamptz not null default now(),
  customer_name  text not null check (char_length(customer_name) between 2 and 100),
  customer_email text not null check (char_length(customer_email) <= 200
                                      and customer_email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  address        text check (char_length(address) <= 500),
  items          jsonb not null check (jsonb_typeof(items) = 'array'
                                       and jsonb_array_length(items) between 1 and 50),
  total          numeric(10,2) not null default 0 check (total >= 0),
  status         text not null default 'new'
);

alter table public.orders enable row level security;

drop policy if exists "anyone can place an order" on public.orders;
create policy "anyone can place an order"
  on public.orders for insert
  to anon, authenticated
  with check (status = 'new');

-- The total is always recalculated from real product prices, so visitors cannot fake it.
create or replace function public.orders_set_total()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  t   numeric(10,2) := 0;
  it  jsonb;
  pr  numeric;
  q   int;
begin
  for it in select value from jsonb_array_elements(new.items) loop
    select price into pr from public.products where slug = it->>'slug' and active;
    if pr is null then
      raise exception 'Unknown product: %', it->>'slug';
    end if;
    q := greatest(1, least(99, coalesce((it->>'qty')::int, 1)));
    t := t + pr * q;
  end loop;
  new.total := t;
  return new;
end;
$$;

drop trigger if exists orders_total on public.orders;
create trigger orders_total
  before insert on public.orders
  for each row execute function public.orders_set_total();

grant select on public.products to anon, authenticated;
grant insert on public.orders   to anon, authenticated;

-- 3) Seed data (edit any of this later in Table Editor > products).
insert into public.products (slug, sort, name, category, price, description, specs, colors) values
('aura', 1, 'Aura Max', 'Wireless headphones', 249,
 'Adaptive noise cancelling that listens to the room, then quietly removes it. Sixty hours on a single charge.',
 '[["Battery","60 h"],["Drivers","40 mm"],["Weight","254 g"]]',
 '[["Black","#1c1c1f"],["Silver","#b8bcc4"],["Gold","#c9a45c"]]'),
('tempo', 2, 'Tempo S2', 'Smartwatch', 329,
 'An always-on sapphire display, a seven-day battery and a case so slim it disappears on the wrist.',
 '[["Battery","7 days"],["Case","42 mm"],["Water","50 m"]]',
 '[["Gold","#c9a45c"],["Silver","#b8bcc4"],["Midnight","#1f2a44"]]'),
('pulse', 3, 'Pulse Orb', 'Portable speaker', 159,
 '360° sound from a sphere that fits a backpack pocket. The ring around it pulses with the beat.',
 '[["Battery","24 h"],["Sound","360°"],["Rating","IP67"]]',
 '[["Ivory","#e9e2d0"],["Charcoal","#2a2a2e"],["Navy","#1f2a44"]]'),
('frame', 4, 'Frame 7', 'Mirrorless camera', 899,
 'A 26 MP sensor, a collapsible lens and a body that slips into a coat pocket. Made for street days.',
 '[["Sensor","26 MP"],["Video","4K 60"],["Weight","410 g"]]',
 '[["Black","#1a1a1c"],["Silver","#c9ced8"],["Champagne","#d9c39a"]]')
on conflict (slug) do update set
  sort = excluded.sort, name = excluded.name, category = excluded.category,
  price = excluded.price, description = excluded.description,
  specs = excluded.specs, colors = excluded.colors;
