# Setting up the Supabase database yourself (Option A — no access token)

You run two prepared scripts in the Supabase dashboard and change a few settings by hand. Claude
never gets access to your Supabase account. About 15 minutes. Dashboard menu names can differ
slightly from what is written here; if something does not match, tell Claude what you see.

Nothing here is secret: the scripts contain no data, keys or passwords.

## Part 1 — Create the database (5 minutes)

1. Open the file **`docs/operations/supabase-setup.sql`** (in the Claude app, or on GitHub: the
   ConvoPilot repository → `docs/operations/supabase-setup.sql` → **Raw**). Select all and copy.
2. Supabase dashboard → your project `convopilot-prod` → **SQL Editor** → **New query**.
3. Paste everything and press **Run**.
   - Expected: a "Success" message.
   - If it shows an error: nothing was changed (it runs all-or-nothing). Send Claude a screenshot
     of the error message.
   - Supabase may warn that the query contains destructive operations: that refers to
     housekeeping inside the setup (e.g. "drop function" when replacing one). It is safe on a new
     project; confirm and run.

## Part 2 — Check it (1 minute)

1. SQL Editor → **New query** → paste **`docs/operations/supabase-check.sql`** → **Run**.
2. All 10 rows should say **PASS**. Send Claude a screenshot (it contains no data).

## Part 3 — Sign-in settings (8 minutes)

**A. Email sign-in** — Authentication → **Sign In / Providers** (or *Providers*):
- **Email**: enabled. **Confirm email**: on. **Secure email change**: on.
- **Email OTP expiration**: `1800` seconds (links last 30 minutes).
- **Phone**: off. **Anonymous sign-ins**: off.
- **Allow new users to sign up**: **on**. (Sign-up still needs an invitation: the hook below and
  the database refuse anyone without one.)

**B. Invite-only hook** — Authentication → **Hooks** (or *Auth Hooks*) → **Add hook** →
**Before User Created** → type **Postgres** → schema **`app_private`** → function
**`before_user_created_hook`** → save, and make sure it is **enabled**.
If `app_private` is not offered in the list, stop and tell Claude.

**C. Email templates** — Authentication → **Emails** (or *Email Templates*). For each template,
replace the subject and paste the whole file (in the repository) as the message body:

| Template | Subject | Body (file) |
| --- | --- | --- |
| Confirm signup | `Confirm your email for ConvoPilot` | `supabase/templates/confirmation.html` |
| Magic Link | `Your ConvoPilot sign-in link` | `supabase/templates/magic_link.html` |
| Reset Password | `Your ConvoPilot sign-in link` | `supabase/templates/recovery.html` |

These templates keep the sign-in token out of web addresses that email scanners open.

**D. Session length** — Project Settings → **JWT Keys** (or Authentication → *Sessions*):
**Access token expiry** = `900` seconds (15 minutes). Leave refresh-token rotation on.

**E. Data API** — Project Settings → **Data API** (or *API*):
- **Exposed schemas**: only `public` (remove `graphql_public` if it is listed).
- Max rows: `1000` (the default).

**F. Website address** — Authentication → **URL Configuration**: leave for now. After Vercel
gives you the address (GO_LIVE §5), set **Site URL** to it (e.g. `https://convopilot-xyz.vercel.app`)
and add the same address under **Redirect URLs**.

## Part 4 — Tell Claude

Send: the check screenshot (Part 2), and "settings done". Then continue with GO_LIVE §3b (become
the first operator) and §5 (Vercel).

---

For maintainers: `supabase-setup.sql` is generated from `supabase/migrations` by
`node scripts/ops/build-supabase-setup.mjs`; a unit test fails if it is out of date. Tested by
applying it to an empty local Supabase database and running the full pgTAP suite (278 tests)
and `supabase-check.sql` against the result (2026-12-06). Later migrations are applied with the
Supabase CLI or the SQL Editor; the script records what it applied in
`supabase_migrations.schema_migrations`, so the CLI skips those.
