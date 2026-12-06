# AccessPath Lite

Accessible-places directory for PWDs and seniors. Anyone can search and view places. A free account is required to report a barrier. Admins manage places and review reports.

GitHub Pages hosts the website files. Supabase provides the online database and login. Security is enforced by the database (Row Level Security), not by hidden buttons.

Files: `index.html` (the whole app), `config.js` (your Supabase keys), `setup.sql` (tables, security, sample data).

## 1. Create the Supabase project
1. Go to supabase.com, sign in, click **New project**, choose a name and database password, wait until it is ready.
2. Open **Project Settings > API**. Copy the **Project URL** and the **publishable (anon) key**.

## 2. Run the database script
1. Open **SQL Editor > New query**, paste all of `setup.sql`, click **Run**. It should say "Success".
2. Run it only once. To start over, use **Database > Tables** to delete the tables first.

## 3. Login settings (for the classroom demo)
**Authentication > Sign In / Providers > Email**: turn OFF **Confirm email** so new accounts can log in right away. For real use, keep it ON.

## 4. Add your keys
Edit `config.js` and replace the two placeholders. Never use the `service_role` or secret key.

## 5. Create the demo accounts
1. Open the website, go to **Sign up**, create `user@accesspath.demo` / `user123` (the Demo User).
2. Sign up `admin@accesspath.demo` / `admin123` (the Demo Admin). Demo passwords only. Never reuse them for real accounts.
3. In **SQL Editor**, run this single line to make the second account an admin:
   `update public.profiles set role = 'admin' where email = 'admin@accesspath.demo';`
4. Log out and log in again as admin. The **Admin** link now appears. Only someone with access to your Supabase dashboard can do step 3. Users cannot promote themselves.

## 6. Test locally
Do not double-click the file. In VS Code install **Live Server**, right-click `index.html`, **Open with Live Server**.

## 7. Put it online (GitHub Pages)
1. Create a GitHub repository and upload `index.html`, `config.js`, `setup.sql` and `README.md`.
2. **Settings > Pages**: Source = **Deploy from a branch**, branch **main**, folder **/(root)**, Save.
3. After a minute your site is at `https://YOUR-NAME.github.io/REPO-NAME/`.
4. In Supabase **Authentication > URL Configuration**, set **Site URL** to that address.
5. Open the link on your phone and test: search, sign up, report, log in as admin.

## Known limitations
- Map tiles need internet. If they fail, the list below the map still works.
- Accessibility data is demo data until an admin edits it and marks it Verified.
- No password reset page, email notifications, photo uploads, or reviews yet.
