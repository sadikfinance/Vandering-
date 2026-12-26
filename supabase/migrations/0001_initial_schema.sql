-- VANDERING initial backend schema
-- Apply through Supabase SQL Editor or Supabase CLI after reviewing.
-- Never place a service_role/secret key in this repository.

create extension if not exists pgcrypto;

create type public.product_status as enum ('draft','published','archived');
create type public.user_role as enum ('admin','customer');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  avatar_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.user_roles (
  user_id uuid not null references auth.users(id) on delete cascade,
  role public.user_role not null default 'customer',
  created_at timestamptz not null default now(),
  primary key (user_id, role)
);

create table public.retailers (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  slug text not null unique,
  website_url text,
  logo_url text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  description text,
  image_url text,
  parent_id uuid references public.categories(id) on delete set null,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.products (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  title text not null,
  brand text,
  description text,
  category_id uuid references public.categories(id) on delete set null,
  retailer_id uuid references public.retailers(id) on delete set null,
  retailer_product_url text,
  affiliate_url text,
  price numeric(12,2),
  mrp numeric(12,2),
  currency text not null default 'INR',
  status public.product_status not null default 'draft',
  is_featured boolean not null default false,
  is_trending boolean not null default false,
  tags text[] not null default '{}',
  specifications jsonb not null default '{}'::jsonb,
  created_by uuid references auth.users(id) on delete set null,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint products_price_nonnegative check (price is null or price >= 0),
  constraint products_mrp_nonnegative check (mrp is null or mrp >= 0)
);

create table public.product_media (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  media_type text not null check (media_type in ('image','video')),
  storage_path text not null,
  alt_text text,
  sort_order integer not null default 0,
  is_primary boolean not null default false,
  created_at timestamptz not null default now(),
  unique(product_id, storage_path)
);

create table public.collections (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  description text,
  image_url text,
  is_active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.product_collections (
  product_id uuid not null references public.products(id) on delete cascade,
  collection_id uuid not null references public.collections(id) on delete cascade,
  sort_order integer not null default 0,
  primary key(product_id, collection_id)
);

create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  rating smallint not null check (rating between 1 and 5),
  title text,
  body text,
  is_visible boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(product_id, user_id)
);

create table public.favourites (
  user_id uuid not null references auth.users(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key(user_id, product_id)
);

create index products_public_listing_idx on public.products(status, category_id, created_at desc);
create index products_retailer_idx on public.products(retailer_id);
create index products_featured_idx on public.products(is_featured) where is_featured = true;
create index products_trending_idx on public.products(is_trending) where is_trending = true;
create index product_media_product_sort_idx on public.product_media(product_id, sort_order);
create index reviews_product_created_idx on public.reviews(product_id, created_at desc);

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.user_roles
    where user_id = (select auth.uid()) and role = 'admin'
  );
$$;

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_updated_at before update on public.profiles
for each row execute function public.set_updated_at();
create trigger retailers_updated_at before update on public.retailers
for each row execute function public.set_updated_at();
create trigger categories_updated_at before update on public.categories
for each row execute function public.set_updated_at();
create trigger products_updated_at before update on public.products
for each row execute function public.set_updated_at();
create trigger collections_updated_at before update on public.collections
for each row execute function public.set_updated_at();
create trigger reviews_updated_at before update on public.reviews
for each row execute function public.set_updated_at();

alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.retailers enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.product_media enable row level security;
alter table public.collections enable row level security;
alter table public.product_collections enable row level security;
alter table public.reviews enable row level security;
alter table public.favourites enable row level security;

create policy "Profiles readable by owner or admin" on public.profiles
for select to authenticated using (id = (select auth.uid()) or public.is_admin());
create policy "Users create own profile" on public.profiles
for insert to authenticated with check (id = (select auth.uid()));
create policy "Users update own profile" on public.profiles
for update to authenticated using (id = (select auth.uid()) or public.is_admin())
with check (id = (select auth.uid()) or public.is_admin());

create policy "Users read own roles" on public.user_roles
for select to authenticated using (user_id = (select auth.uid()) or public.is_admin());
create policy "Admins manage roles" on public.user_roles
for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "Public read active retailers" on public.retailers
for select to anon, authenticated using (is_active or public.is_admin());
create policy "Admins manage retailers" on public.retailers
for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "Public read active categories" on public.categories
for select to anon, authenticated using (is_active or public.is_admin());
create policy "Admins manage categories" on public.categories
for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "Public read published products" on public.products
for select to anon, authenticated using (status = 'published' or public.is_admin());
create policy "Admins manage products" on public.products
for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "Public read media for published products" on public.product_media
for select to anon, authenticated using (
  exists (select 1 from public.products p where p.id = product_id and p.status = 'published')
  or public.is_admin()
);
create policy "Admins manage product media" on public.product_media
for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "Public read active collections" on public.collections
for select to anon, authenticated using (is_active or public.is_admin());
create policy "Admins manage collections" on public.collections
for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "Public read collection products when published" on public.product_collections
for select to anon, authenticated using (
  exists (select 1 from public.products p where p.id = product_id and p.status = 'published')
  or public.is_admin()
);
create policy "Admins manage collection products" on public.product_collections
for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "Public read visible reviews for published products" on public.reviews
for select to anon, authenticated using (
  (is_visible and exists (select 1 from public.products p where p.id = product_id and p.status = 'published'))
  or user_id = (select auth.uid()) or public.is_admin()
);
create policy "Authenticated users create own reviews" on public.reviews
for insert to authenticated with check (
  user_id = (select auth.uid())
  and exists (select 1 from public.products p where p.id = product_id and p.status = 'published')
);
create policy "Users update own reviews" on public.reviews
for update to authenticated using (user_id = (select auth.uid()) or public.is_admin())
with check (user_id = (select auth.uid()) or public.is_admin());
create policy "Users delete own reviews or admin" on public.reviews
for delete to authenticated using (user_id = (select auth.uid()) or public.is_admin());

create policy "Users manage own favourites" on public.favourites
for all to authenticated using (user_id = (select auth.uid()))
with check (user_id = (select auth.uid()));

-- Product media bucket. Files remain private; use signed URLs for controlled display.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('vandering-media', 'vandering-media', false, 52428800,
  array['image/jpeg','image/png','image/webp','image/avif','video/mp4','video/webm'])
on conflict (id) do nothing;

create policy "Public read media for published product assets" on storage.objects
for select to anon, authenticated using (
  bucket_id = 'vandering-media'
  and (
    public.is_admin()
    or exists (
      select 1 from public.product_media pm
      join public.products p on p.id = pm.product_id
      where pm.storage_path = name and p.status = 'published'
    )
  )
);
create policy "Admins upload product assets" on storage.objects
for insert to authenticated with check (bucket_id = 'vandering-media' and public.is_admin());
create policy "Admins update product assets" on storage.objects
for update to authenticated using (bucket_id = 'vandering-media' and public.is_admin())
with check (bucket_id = 'vandering-media' and public.is_admin());
create policy "Admins delete product assets" on storage.objects
for delete to authenticated using (bucket_id = 'vandering-media' and public.is_admin());

-- Seed retailer and category records. Logo URLs can be replaced in the admin panel.
insert into public.retailers (name, slug, website_url) values
('Amazon','amazon','https://www.amazon.in'),
('Flipkart','flipkart','https://www.flipkart.com'),
('Myntra','myntra','https://www.myntra.com'),
('AJIO','ajio','https://www.ajio.com'),
('Meesho','meesho','https://www.meesho.com'),
('Other','other',null)
on conflict (slug) do nothing;

insert into public.categories (name, slug, sort_order) values
('Fashion & Clothing','fashion',1),
('Footwear','footwear',2),
('Electronics','electronics',3),
('Beauty & Personal Care','beauty',4),
('Home & Kitchen','home-kitchen',5),
('Sports & Fitness','sports-fitness',6),
('Books & Lifestyle','books-lifestyle',7),
('Accessories','accessories',8),
('Grocery & Daily Essentials','grocery-essentials',9)
on conflict (slug) do nothing;

-- After creating your first admin user in Supabase Auth, run:
-- insert into public.user_roles (user_id, role)
-- values ('PASTE_AUTH_USER_UUID_HERE', 'admin');
