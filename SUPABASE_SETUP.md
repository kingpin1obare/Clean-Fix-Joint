# Clean Fix Joint — Supabase booking setup

This branch adds a Supabase-backed booking form and an administrator dashboard. The site is not live-connected until the configuration and deployment steps below are completed.

## 1. Create / open your Supabase project
Open https://supabase.com/dashboard and create a project. Keep the project URL and **publishable** API key available. Do not use a secret/service-role key in the website.

## 2. Create the database table
In Supabase, open **SQL Editor → New query**. Copy and run the contents of:
`supabase/migrations/20261205000100_create_bookings.sql`

Before running it, replace both occurrences of `REPLACE_WITH_ADMIN_EMAIL` with the administrator email address you will use to sign in.

## 3. Create the administrator login
In **Authentication → Users**, add a user with that same email and a strong password. Disable public sign-ups if you do not need customer accounts.

## 4. Configure the website
In `index.html`, replace:
- `https://YOUR_PROJECT_REF.supabase.co` with your Supabase Project URL.
- `YOUR_SUPABASE_PUBLISHABLE_KEY` with the project's publishable key (or legacy anon key).
- `YOUR_ADMIN_EMAIL` with the administrator email.
- `254700000000` with the shop's real WhatsApp number in international format without +, spaces or dashes.

The publishable key is designed for browser use when RLS is enabled. Never put a secret/service-role key in `index.html`.

## 5. Deploy the booking Edge Function
Install the Supabase CLI, link the project, then run from the repository root:

```sh
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase functions deploy create-booking
```

The function reads the project's `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` from the Edge Function environment. Supabase supplies these automatically to hosted functions. Never copy the service-role key into the website or GitHub.

## 6. Test before publishing
- Submit a booking using a real test phone number.
- Confirm a row appears in **Table Editor → bookings**.
- Open **Admin dashboard** on the website and sign in with the administrator user.
- Change a booking status and confirm it updates in Supabase.
- Test from a second device/browser to verify bookings are shared.

## Important operating notes
- New bookings are **Pending** until a staff member confirms them.
- The selected time is a requested time, not a live availability guarantee. Staff must check the schedule before confirming; automated slot locking is a later enhancement.
- The browser only uses the publishable key. Database RLS restricts booking reads and updates to the administrator email.
- The public Edge Function validates service names and prices server-side. Add rate limiting / CAPTCHA before a high-traffic public launch.
- WhatsApp links still require the correct shop number. Automated WhatsApp API confirmations are not included in this change.
