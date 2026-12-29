# Sachin Website

A personal website with an animated welcome page, a Supabase-backed contact form, and an admin page.

## Structure

```text
.
├── index.html        # Animated welcome page and entry point
├── home.html         # Main public website
├── admin.html        # Supabase admin interface
├── supabase.sql      # Database setup and policies
├── assets/
│   ├── css/          # Stylesheets
│   ├── js/           # JavaScript modules
│   └── images/       # Images and media
├── .gitignore
└── README.md
```

## Run locally

Serve the project with any static HTTP server:

```bash
python3 -m http.server 8000
```

Open `http://localhost:8000`. Select **Enter my website** to open the main site.

## Supabase setup

1. Run `supabase.sql` in the Supabase SQL Editor.
2. Create an email/password user in Supabase Authentication using the admin email and password you want to use.
3. Add that user's UUID to `public.site_admins`.
4. Sign in at `http://localhost:8000/admin.html`. The site uses Supabase Auth; passwords belong in Supabase, never in website files.
5. Keep only the public Supabase project URL and publishable anon key in `home.html` and `admin.html`. Never use a service-role key in browser code.

The welcome-page animation is implemented with CSS and browser JavaScript and does not require a third-party animation API key.
