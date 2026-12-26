# Gravy Souls website (GitHub Pages + Supabase)

Real accounts, real email verification, Google login, password reset, live chat with @pings, live online count, and an admin panel.
Everything is saved in your Supabase database (free tier is fine).

## 1. Create the database (10 minutes)
1. Make a free project at https://supabase.com
2. **SQL Editor > New query**: paste all of `supabase/schema.sql`, press **Run**.
3. **Project Settings > API**: copy the *Project URL* and the *anon public key* into `config.js`.

## 2. Make emails work
- **Authentication > Providers > Email**: keep **Confirm email** ON.
- **Authentication > URL Configuration**: set *Site URL* to your site address (for example `https://YOURNAME.github.io/gravy-souls/`) and add it under *Redirect URLs*.
- Supabase's built-in mail sender only allows a few emails per hour. Before launch, add your own sender under **Authentication > SMTP Settings** (Resend, Brevo or Gmail SMTP all work). Without this, new players will not receive their confirmation emails.

## 3. Google login (optional)
Create an OAuth client in Google Cloud Console, then turn on **Authentication > Providers > Google** and paste the client ID and secret. Add the callback URL Supabase shows you to the Google client. Google players are asked for their Steam ID on first login.

## 4. Put the site on GitHub Pages
Upload all files in this folder to a GitHub repository, then **Settings > Pages > Deploy from a branch > main > / (root)**.

## 5. Make yourself Owner
Register on the site and confirm your email. Then run this in the SQL Editor (use your email):

    update profiles set role='Owner' where id=(select id from auth.users where email='YOU@EXAMPLE.COM');

Only the Owner can give or remove Admin, Co-Owner and Owner ranks. Admins can edit news, servers, ranks below Admin, and bans.

## 6. Live player counts (optional)
`status-server.mjs` is a tiny service that asks the CS 1.6 server for its player count. Run it on any host
(`npm i express cors gamedig` then `ALLOWED=217.156.22.182:27015 node status-server.mjs`), then put its `/status` address in `config.js` as `statusApi`.

## Notes
- Steam IDs are private: nobody can read them from the browser, and they cannot be changed after signup.
- Admin rules are enforced by the database, not only by the page.
- Not included yet: forum threads, tickets, applications and the shop.
