# VANDERING — The Whole World Is Your Market

Updated social-commerce / affiliate product-discovery storefront.

## Current files
- `index.html`: responsive storefront, category filters, sample product catalogue, product detail modal, retailer-specific purchase messaging, share action and browser-local review demo.
- `admin.html`: admin dashboard setup page. It is deliberately not a working login yet.
- `policies.html`: starter policy outlines; review before production.

## Important current limitations
- Product cards are sample data in the JavaScript array in `index.html`. Their prices and discounts are illustrative.
- Retailer URLs are blank placeholders. Add only your approved affiliate tracking links before enabling purchase buttons.
- Reviews are stored only in the visitor's current browser in this prototype. They are not public or shared between devices.
- The admin page is a setup placeholder, not authentication. Do not use a client-only password check for admin access.

## Activate real admin and catalogue
Connect Supabase Auth, PostgreSQL and Storage. Add server-enforced Row Level Security policies so only authorised admin accounts can insert/update/delete products and moderate reviews. Customers should only be able to submit reviews under controlled policies. Never put a Supabase service-role key in browser code.

## GitHub Pages
Repository Settings → Pages → Deploy from a branch → main → /(root) → Save.
Expected URL: https://sadikfinance.github.io/Vandering-/

## Affiliate and consumer transparency
- Clearly label affiliate links and potential commissions.
- Buy buttons should say “Buy on [retailer]” and explain that checkout, payment, delivery, returns and refunds happen with that retailer.
- Verify prices, variants and availability on retailer pages; prices can change.
- Do not claim retailer partnerships or use retailer logos without permission.
