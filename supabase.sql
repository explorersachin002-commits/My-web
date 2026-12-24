4
['create table if not exists public.contact_messages (
	id uuid primary key default gen_random_uuid(),
	name text not null check (char_length(name) between 1 and 100 and char_length(btrim(name)) > 0),
	email text not null check (char_length(email) between 3 and 254),
	message text not null check (char_length(message) between 1 and 5000 and char_length(btrim(message)) > 0),
	created_at timestamptz not null default now()
);

alter table public.contact_messages enable row level security;

revoke all on public.contact_messages from anon, authenticated;
grant insert on public.contact_messages to anon, authenticated;

drop policy if exists "Anyone can submit a contact message" on public.contact_messages;
create policy "Anyone can submit a contact message"
	on public.contact_messages
	for insert
	to anon, authenticated
	with check (true);

create table if not exists public.site_admins (
	user_id uuid primary key references auth.users(id) on delete cascade,
	created_at timestamptz not null default now()
);

alter table public.site_admins enable row level security;
revoke all on public.site_admins from anon, authenticated;

create or replace function public.is_site_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
	select exists (
		select 1
		from public.site_admins
		where user_id = auth.uid()
	);
$$;

revoke all on function public.is_site_admin() from public;
grant execute on function public.is_site_admin() to authenticated;

create table if not exists public.site_settings (
	id text primary key check (id = 'main'),
	data jsonb not null,
	updated_at timestamptz not null default now()
);

alter table public.site_settings enable row level security;
revoke all on public.site_settings from anon, authenticated;
grant select on public.site_settings to anon, authenticated;
grant insert, update on public.site_settings to authenticated;

drop policy if exists "Public can read site settings" on public.site_settings;
create policy "Public can read site settings"
	on public.site_settings
	for select
	to anon, authenticated
	using (true);

drop policy if exists "Admins can insert site settings" on public.site_settings;
create policy "Admins can insert site settings"
	on public.site_settings
	for insert
	to authenticated
	with check (public.is_site_admin());

drop policy if exists "Admins can update site settings" on public.site_settings;
create policy "Admins can update site settings"
	on public.site_settings
	for update
	to authenticated
	using (public.is_site_admin())
	with check (public.is_site_admin());

insert into public.site_settings (id, data)
values (
	'main',
	$settings$
	{
		"display_name": "Sachin.",
		"hero_intro": "Curious by nature. Thoughtful by choice. I’m here to make useful things, stay open to new ideas, and enjoy the little moments in between.",
		"about_heading": "A little less ordinary.\nA little more human.",
		"about_text": "I believe the best work comes from being curious, showing up with care, and making space for people to be themselves.",
		"quote": "Make a life that feels as good on the inside as it looks on the outside.",
		"contact_intro": "Have a thought, a story, or just want to say hi?",
		"values": [
			{"label": "01 / CURIOSITY", "title": "Always exploring", "description": "I love asking better questions, finding fresh perspectives, and learning something new every day."},
			{"label": "02 / CREATIVITY", "title": "Ideas into reality", "description": "Big or small, meaningful ideas deserve patience, a little play, and the courage to begin."},
			{"label": "03 / CONNECTION", "title": "People first", "description": "Good conversations, shared laughter, and being there for one another make everything richer."}
		],
		"socials": [
			{"name": "Instagram", "url": "https://www.instagram.com/sksaini2005m/"},
			{"name": "YouTube", "url": "https://www.youtube.com/@yourchannel"},
			{"name": "Facebook", "url": "https://www.facebook.com/yourusername"},
			{"name": "GitHub", "url": "https://github.com/yourusername"},
			{"name": "WhatsApp", "url": "https://wa.me/9549601665"}
		]
	}
	$settings$::jsonb
)
on conflict (id) do nothing;

create table if not exists public.content_items (
	id uuid primary key default gen_random_uuid(),
	kind text not null check (kind in ('project', 'post')),
	title text not null check (char_length(title) between 1 and 160),
	body text not null check (char_length(body) between 1 and 10000),
	link_url text,
	image_url text,
	image_path text,
	published boolean not null default true,
	created_at timestamptz not null default now(),
	updated_at timestamptz not null default now()
);

alter table public.content_items enable row level security;
revoke all on public.content_items from anon, authenticated;
grant select on public.content_items to anon, authenticated;
grant insert, update, delete on public.content_items to authenticated;

drop policy if exists "Public can read published content" on public.content_items;
create policy "Public can read published content"
	on public.content_items
	for select
	to anon, authenticated
	using (published);

drop policy if exists "Admins can read all content" on public.content_items;
create policy "Admins can read all content"
	on public.content_items
	for select
	to authenticated
	using (public.is_site_admin());

drop policy if exists "Admins can insert content" on public.content_items;
create policy "Admins can insert content"
	on public.content_items
	for insert
	to authenticated
	with check (public.is_site_admin());

drop policy if exists "Admins can update content" on public.content_items;
create policy "Admins can update content"
	on public.content_items
	for update
	to authenticated
	using (public.is_site_admin())
	with check (public.is_site_admin());

drop policy if exists "Admins can delete content" on public.content_items;
create policy "Admins can delete content"
	on public.content_items
	for delete
	to authenticated
	using (public.is_site_admin());

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('site-media', 'site-media', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
set public = excluded.public,
	file_size_limit = excluded.file_size_limit,
	allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Public can view site media" on storage.objects;
create policy "Public can view site media"
	on storage.objects
	for select
	to anon, authenticated
	using (bucket_id = 'site-media');

drop policy if exists "Admins can upload site media" on storage.objects;
create policy "Admins can upload site media"
	on storage.objects
	for insert
	to authenticated
	with check (bucket_id = 'site-media' and public.is_site_admin());

drop policy if exists "Admins can update site media" on storage.objects;
create policy "Admins can update site media"
	on storage.objects
	for update
	to authenticated
	using (bucket_id = 'site-media' and public.is_site_admin())
	with check (bucket_id = 'site-media' and public.is_site_admin());

drop policy if exists "Admins can delete site media" on storage.objects;
create policy "Admins can delete site media"
	on storage.objects
	for delete
	to authenticated
	using (bucket_id = 'site-media' and public.is_site_admin());
