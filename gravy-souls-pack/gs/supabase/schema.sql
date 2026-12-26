-- Gravy Souls: run this whole file once in Supabase > SQL Editor
create table profiles(
 id uuid primary key references auth.users on delete cascade,
 username text unique not null check(username ~ '^[A-Za-z0-9_]{3,20}$'),
 steam_id text unique check(steam_id ~* '^STEAM_[0-5]:[01]:[0-9]{3,10}$'),
 role text not null default 'Member' check(role in ('Member','VIP','Donor','Moderator','Admin','Co-Owner','Owner')),
 avatar text, banner text, bio text default '', status text default 'on', fx_name text, fx_ring text, name_font text,
 banned boolean default false, ban_reason text, last_seen timestamptz default now(), created_at timestamptz default now());
create function rk(r text) returns int language sql immutable as $$ select array_position(array['Member','VIP','Donor','Moderator','Admin','Co-Owner','Owner'],r) $$;
create function my_rk() returns int language sql stable security definer set search_path=public as $$ select coalesce((select rk(role) from profiles where id=auth.uid()),0) $$;
create function my_steam() returns text language sql stable security definer set search_path=public as $$ select steam_id from profiles where id=auth.uid() $$;
create function check_signup(u text,s text) returns text language plpgsql security definer set search_path=public as $$
begin
 if exists(select 1 from profiles where lower(username)=lower(u)) then return 'That username is taken'; end if;
 if exists(select 1 from profiles where upper(steam_id)=upper(s)) then return 'That Steam ID is already registered'; end if;
 return null; end $$;
create function new_user() returns trigger language plpgsql security definer set search_path=public as $$
declare u text:=coalesce(new.raw_user_meta_data->>'username',regexp_replace(split_part(new.email,'@',1),'[^A-Za-z0-9_]','','g')||floor(random()*900+100)::int);
begin insert into profiles(id,username,steam_id) values(new.id,left(u,20),upper(nullif(new.raw_user_meta_data->>'steam_id',''))); return new; end $$;
create trigger on_auth_user after insert on auth.users for each row execute function new_user();
create function guard() returns trigger language plpgsql security definer set search_path=public as $$
begin
 if auth.uid() is null then return new; end if;  -- SQL editor / dashboard
 if my_rk()<5 then
  if new.role<>old.role or new.banned<>old.banned or new.ban_reason is distinct from old.ban_reason or new.username<>old.username then raise exception 'not allowed'; end if;
  if old.steam_id is not null and new.steam_id is distinct from old.steam_id then raise exception 'Steam ID is locked'; end if;
  if my_rk()<4 and (new.fx_name is distinct from old.fx_name or new.fx_ring is distinct from old.fx_ring) then raise exception 'staff only'; end if;
 elsif my_rk()<7 and new.role<>old.role and (rk(new.role)>=5 or rk(old.role)>=5) then raise exception 'Only the Owner can change admin ranks'; end if;
 return new; end $$;
create trigger guard_profiles before update on profiles for each row execute function guard();
create table channels(id serial primary key,name text not null,staff_only boolean default false,sort int default 0);
insert into channels(name,staff_only,sort) values('General',false,1),('Find a team',false,2),('Off topic',false,3),('Staff room',true,4);
create table messages(id bigserial primary key,channel_id int references channels on delete cascade,user_id uuid references profiles default auth.uid(),body text not null check(char_length(body) between 1 and 240),created_at timestamptz default now());
create table notifications(id bigserial primary key,user_id uuid references profiles,from_id uuid references profiles default auth.uid(),body text,read boolean default false,created_at timestamptz default now());
create table servers(id serial primary key,name text,ip text,port int default 27015,sort int default 0);
insert into servers(name,ip,port) values('[Gravy Souls] Zombie Plague','217.156.22.182',27015);
create table announcements(id serial primary key,title text,body text,author uuid default auth.uid(),created_at timestamptz default now());
insert into announcements(title,body) values('Welcome to Gravy Souls','Register, add your Steam ID and join the servers.');
alter table profiles enable row level security; alter table channels enable row level security; alter table messages enable row level security;
alter table notifications enable row level security; alter table servers enable row level security; alter table announcements enable row level security;
create policy p_sel on profiles for select using(true);
create policy p_upd on profiles for update using(id=auth.uid() or my_rk()>=5);
create policy c_sel on channels for select using(not staff_only or my_rk()>=4);
create policy m_sel on messages for select using(exists(select 1 from channels c where c.id=channel_id and (not c.staff_only or my_rk()>=4)));
create policy m_ins on messages for insert with check(user_id=auth.uid() and not exists(select 1 from profiles where id=auth.uid() and banned) and exists(select 1 from channels c where c.id=channel_id and (not c.staff_only or my_rk()>=4)));
create policy m_del on messages for delete using(user_id=auth.uid() or my_rk()>=4);
create policy n_sel on notifications for select using(user_id=auth.uid());
create policy n_ins on notifications for insert with check(from_id=auth.uid());
create policy n_upd on notifications for update using(user_id=auth.uid());
create policy s_sel on servers for select using(true);
create policy s_all on servers for all using(my_rk()>=5) with check(my_rk()>=5);
create policy a_sel on announcements for select using(true);
create policy a_all on announcements for all using(my_rk()>=5) with check(my_rk()>=5);
-- Steam IDs stay private: nobody can read the steam_id column except through my_steam()
revoke select on profiles from anon,authenticated;
grant select(id,username,role,avatar,banner,bio,status,fx_name,fx_ring,name_font,banned,ban_reason,last_seen,created_at) on profiles to anon,authenticated;
alter publication supabase_realtime add table messages, notifications;
-- AFTER you register on the site, make yourself Owner (change the email):
-- update profiles set role='Owner' where id=(select id from auth.users where email='YOU@EXAMPLE.COM');
