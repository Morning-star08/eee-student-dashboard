# Public class portal setup

The site is a public class information portal. Friends do not need accounts. They can suggest assignments and library links, or send feedback. Suggestions remain private until the site admin approves them.

## Configure Supabase

1. Create a Supabase project and run [`supabase/schema.sql`](supabase/schema.sql) in its SQL Editor.
2. In Supabase Authentication, create the one admin user for this site. Do not add sign-up controls to the public site.
3. Copy that user's UUID from Authentication > Users. In the SQL Editor, run:

   ```sql
   insert into public.class_portal_admins (user_id)
   values ('PASTE-ADMIN-USER-UUID-HERE');
   ```

4. Copy the project URL and publishable/anon key. Do not use a service-role or secret key in the site.

## Build and publish

Set `SUPABASE_URL` and `SUPABASE_ANON_KEY` as build environment variables in your hosting service. The included `build.mjs` writes them into `dist/supabase-config.js`. Build with `npm run build`, then deploy the generated `dist` folder. The repository includes Vercel settings for this build.

For this repository, GitHub Pages publishes at `https://morning-star08.github.io/eee-student-dashboard/`. The included Actions workflow builds `dist` with the repository's `SUPABASE_URL` and `SUPABASE_ANON_KEY` secrets, then deploys it. Never commit the key values. The build handles the repository subpath so the app, library files, and service worker work on Pages.

## Admin workflow

Open **Settings** on the site and sign in with the allowlisted admin account. On **Overview**, publish class notices and targets. Open **Feedback & Support** to review pending assignment, library, and feedback submissions. Approving an assignment or resource publishes it to everyone. Feedback stays private and can be marked reviewed or declined. The admin can upload the payment QR image there. The Instagram profile link appears below the QR.

The public timetable and course list are available without sign-in. Supabase is required for submissions and moderation. Without the project configuration, visitors can browse the starter content but submissions cannot be stored.
