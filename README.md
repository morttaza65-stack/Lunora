# Lunora shop

A sample online store with live 3D products (Story, Carousel and Showroom views), a cart, and a checkout that saves orders to a free Supabase (Postgres) database.

There is no server to run. The site is plain files (`index.html` + `config.js`), so any free static host works. Persian/Dari guide: `README.fa.md`.

```
index.html               the whole site (3D, styles, cart)
config.js                your Supabase URL and public key (empty = demo mode)
supabase/schema.sql      database tables, security rules and product data
.github/workflows/       daily ping that keeps the free database awake
```

## 1. Try it locally

Open `index.html` in a browser. It works right away in demo mode. You need internet, because the 3D library and fonts load online.

## 2. Put it on GitHub

1. Create a free account at github.com and click **New repository**. Name it `lunora-shop`.
2. Easiest way: on the empty repository page click **uploading an existing file**, drag in everything from this folder (including the hidden `.github` folder), and click **Commit changes**.
   With Git instead:
   ```
   git init
   git add .
   git commit -m "Lunora shop"
   git branch -M main
   git remote add origin https://github.com/YOUR-NAME/lunora-shop.git
   git push -u origin main
   ```

## 3. Create the free database (Supabase)

1. Sign up at supabase.com and click **New project**. Pick a region near your customers and save the database password.
2. Open **SQL Editor > New query**, paste all of `supabase/schema.sql`, and click **Run**. This creates the `products` and `orders` tables, the security rules and the 4 products.
3. Open **Project Settings > API**. Copy the **Project URL** and the **anon public** key.
4. Paste them into `config.js`, then commit the change on GitHub (edit the file there with the pencil icon).

The anon key is meant to be public. The rules in `schema.sql` are what protect your data: visitors can read products and add orders, and nothing else. Never put the `service_role` key in this project.

## 4. Publish the website (free)

Pick one:

- **GitHub Pages:** repo **Settings > Pages**, source = `main` branch, root folder. Free repositories must be public for this.
- **Netlify, Vercel or Cloudflare Pages:** connect the repository, leave the build command empty, and set the publish directory to `/` (the root). This also works with a private repository.

## 5. See your orders and edit products

In Supabase, open **Table Editor**:

- `orders`: every checkout appears here (name, email, address, items, total). Change `status` yourself, for example `new`, `paid`, `shipped`.
- `products`: change the name, price, description, specs and colors. The site shows the new values on the next page load. Keep the four `slug` values (`aura`, `tempo`, `pulse`, `frame`), because each one is tied to a 3D model in the code. Adding a brand-new 3D product needs a code change.

## 6. Keep the free database awake

Supabase pauses free projects that get almost no activity for a week. A paused project keeps its data and you can resume it from the dashboard, but your store would be down until then. To prevent this:

1. In your GitHub repo open **Settings > Secrets and variables > Actions** and add two secrets: `SUPABASE_URL` and `SUPABASE_ANON_KEY` (same values as `config.js`).
2. The workflow in `.github/workflows/keep-alive.yml` now queries the database once a day. Run it once from the **Actions** tab to check that it turns green.

GitHub turns off scheduled workflows on public repositories after 60 days with no commits. If you get that email, click **Enable workflow**. A busy store does not need this. Paid plans are never paused.

## Things to know

- **No payments.** Checkout only records the order. Add a payment provider (Stripe, for example) before selling real products.
- **Customer data.** Orders contain names, emails and addresses. You are responsible for protecting them and for a privacy notice.
- **Prices.** The database recalculates every order total from the real product prices, so a visitor cannot change a price from the browser.
- **Spam.** Anyone can submit an order. Check orders before shipping. For heavy traffic, add a captcha or move order creation to a server function.
- **Free limits.** At the time of writing, the free plan includes 500 MB of database storage and 2 active projects.
