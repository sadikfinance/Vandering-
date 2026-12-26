-- VANDERING: create customer profile and default role automatically.
-- Safe to apply more than once; does not delete existing data.

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name, avatar_url)
  values (
    new.id,
    nullif(trim(coalesce(new.raw_user_meta_data ->> 'display_name', '')), ''),
    nullif(trim(coalesce(new.raw_user_meta_data ->> 'avatar_url', '')), '')
  )
  on conflict (id) do update
    set display_name = coalesce(public.profiles.display_name, excluded.display_name),
        avatar_url = coalesce(public.profiles.avatar_url, excluded.avatar_url);

  insert into public.user_roles (user_id, role)
  values (new.id, 'customer')
  on conflict (user_id, role) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created_vand on auth.users;
create trigger on_auth_user_created_vand
after insert on auth.users
for each row execute function public.handle_new_user();

-- Backfill accounts created before this trigger was installed.
insert into public.profiles (id, display_name, avatar_url)
select u.id,
       nullif(trim(coalesce(u.raw_user_meta_data ->> 'display_name', '')), ''),
       nullif(trim(coalesce(u.raw_user_meta_data ->> 'avatar_url', '')), '')
from auth.users u
on conflict (id) do nothing;

insert into public.user_roles (user_id, role)
select u.id, 'customer'::public.user_role
from auth.users u
on conflict (user_id, role) do nothing;
