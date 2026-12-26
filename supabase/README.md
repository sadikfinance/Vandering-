# VANDERING Supabase backend setup

## Files
- `migrations/0001_initial_schema.sql`: initial database schema, RLS policies, private media bucket and starter retailer/category records.

## Apply the migration
1. Open the VANDERING Supabase project.
2. Open **SQL Editor**.
3. Create a new query.
4. Paste the contents of `supabase/migrations/0001_initial_schema.sql`.
5. Review it, then run it once.
6. Confirm the tables appear under **Table Editor**.

## Create the first admin
1. In Supabase, open **Authentication → Users**.
2. Create the admin user using an email you control.
3. Copy that user's UUID from the Users table.
4. In SQL Editor, run the following after replacing the placeholder:
   ```sql
   insert into public.user_roles (user_id, role)
   values ('YOUR_AUTH_USER_UUID', 'admin');
   ```

Do not expose the database password, secret key, or service-role key in GitHub, browser code, screenshots, or chat. Only the publishable key is intended for browser use, and only alongside the Row Level Security policies in this migration.

## Initial data model
- `retailers`: platform name, website and logo URL, selected from the Add Product form.
- `categories`: product categories and optional parent category.
- `products`: product details, retailer, affiliate URL, price, status, tags and specifications.
- `product_media`: product image/video metadata; file objects live in the private `vandering-media` Storage bucket.
- `collections` and `product_collections`: homepage collections and curated groupings.
- `profiles`, `user_roles`: customer profiles and admin authorization.
- `reviews`, `favourites`: customer ratings/comments and saved products.

## Important
This migration creates the database foundation; it does not yet connect the GitHub Pages frontend or create a finished admin UI. The first admin must be assigned manually as described above. Test RLS with separate admin and customer accounts before launch.
