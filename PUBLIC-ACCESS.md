# EEE dashboard: Vercel hosting and Supabase sync

The dashboard is configured for Vercel static hosting. Supabase stores each signed-in user's dashboard in a private row; Row Level Security limits access to that user's row. The same account on your phone and computer loads the same data, with live updates while both are online.

## 1. Create the Supabase database

1. Create a Supabase project.
2. In the Supabase SQL Editor, open and run [`supabase/schema.sql`](supabase/schema.sql). This creates the private dashboard table and enables live updates.
3. In Supabase project settings, copy the Project URL and the **publishable** key (or legacy anon key). Never use a `service_role` or secret key in this website.

## 2. Deploy with Vercel

1. Put this project in a GitHub repository. `.gitignore` and `.vercelignore` exclude the `tmp` folder, generated build files, and the 153 MB Physics PDF that exceeds Vercel Hobby's 100 MB source upload limit.
2. In Vercel, choose **Add New → Project**, import that repository, and deploy. The included `vercel.json` runs the static build and publishes the site at the root URL.
3. In the Vercel project, open **Settings → Environment Variables** and add:
   - `SUPABASE_URL` — your Supabase Project URL
   - `SUPABASE_ANON_KEY` — your Supabase publishable/anon key
4. Redeploy so the build can connect the site to Supabase.
5. In Supabase **Authentication → URL Configuration**, set the Site URL to your Vercel URL and add that URL to the allowed redirect URLs.

After the first deployment, Vercel gives you a stable `https://…vercel.app` address. When Vercel is connected to GitHub, each push to the production branch publishes the latest project changes.

## Publish later code changes

Save your edits, then commit and push them from the project folder:

```powershell
git add -A
git commit -m "Describe the change"
git push
```

Each push to `main` triggers a new Vercel production deployment after GitHub access is connected.

## 3. Sign in on both devices

Open the Vercel URL, choose **Data**, and create an account. Use that same email and password on your phone. On first sign-in, an empty cloud account receives the current browser's dashboard data; if the account already has saved data, it replaces this browser's local copy. Export a backup first if you have local data you need to preserve. If Supabase email confirmation is enabled, confirm the email before signing in.

The 153 MB Physics PDF remains on your computer and is marked as too large in the hosted course library. The other linked course PDFs and documents are included. Supabase/Vercel credentials are not present in this workspace, so the deployment can't become live until you create those projects and add the two environment variables.

## Temporary link

For local sharing while the computer is on, run `.\start-public.ps1` in PowerShell and open the printed `https://…loca.lt` URL on your phone. Leave the window open; the link changes after restart. This is a temporary option, not the Vercel production URL.
