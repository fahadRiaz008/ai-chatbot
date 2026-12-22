-- AI Chatbot for Business — Supabase schema (chatbot_* tables)
-- Run this in the Supabase SQL editor of the shared management-systems
-- project. The Flutter app runs in demo mode until SUPABASE_URL /
-- SUPABASE_ANON_KEY are provided via --dart-define; no secrets in code.

create extension if not exists "pgcrypto";

-- Businesses (school / clinic / restaurant / any type)
create table if not exists public.chatbot_businesses (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid references auth.users (id) on delete cascade,
  type text not null check (type in ('school', 'clinic', 'restaurant', 'shop', 'other')),
  name text not null,
  tagline text not null default '',
  bot_name text not null default 'Nova',
  greeting text not null default '',
  suggested_questions text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Knowledge base: one teachable fact per row
create table if not exists public.chatbot_knowledge (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.chatbot_businesses (id) on delete cascade,
  category text not null,
  question text not null,
  answer text not null,
  keywords text[] not null default '{}',
  enabled boolean not null default true,
  times_used integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists chatbot_knowledge_business_idx
  on public.chatbot_knowledge (business_id, enabled);

-- Conversations from any channel (website widget, WhatsApp, ...)
create table if not exists public.chatbot_conversations (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.chatbot_businesses (id) on delete cascade,
  customer_name text not null default 'Visitor',
  channel text not null default 'Website widget',
  started_at timestamptz not null default now()
);

create index if not exists chatbot_conversations_business_idx
  on public.chatbot_conversations (business_id, started_at desc);

-- Messages with detected intent + confidence (feeds analytics and
-- the "teach the bot" unanswered list where answered = false)
create table if not exists public.chatbot_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.chatbot_conversations (id) on delete cascade,
  sender text not null check (sender in ('user', 'bot')),
  body text not null,
  intent text,
  confidence numeric(4, 3) check (confidence is null or (confidence >= 0 and confidence <= 1)),
  answered boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists chatbot_messages_conversation_idx
  on public.chatbot_messages (conversation_id, created_at);

create index if not exists chatbot_messages_unanswered_idx
  on public.chatbot_messages (answered) where answered = false;

-- Leads captured by the website widget (callback requests) or added
-- by the owner. Status moves new -> contacted -> qualified -> closed.
create table if not exists public.chatbot_leads (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null references public.chatbot_businesses (id) on delete cascade,
  conversation_id uuid references public.chatbot_conversations (id) on delete set null,
  name text not null check (char_length(trim(name)) >= 2),
  contact text not null check (char_length(trim(contact)) >= 7),
  interest text not null default 'General enquiry',
  note text not null default '',
  source text not null default 'Website widget',
  status text not null default 'new'
    check (status in ('new', 'contacted', 'qualified', 'closed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists chatbot_leads_business_status_idx
  on public.chatbot_leads (business_id, status, created_at desc);

-- Embeddable website-widget settings, one row per business. These
-- drive the live preview and the generated embed snippet.
create table if not exists public.chatbot_widget_settings (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null unique references public.chatbot_businesses (id) on delete cascade,
  position text not null default 'right' check (position in ('left', 'right')),
  launcher_label text not null default 'Chat with us',
  welcome_text text not null default '',
  accent_color text not null default '#0B5D4E'
    check (accent_color ~ '^#[0-9A-Fa-f]{6}$'),
  enabled boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- updated_at trigger
create or replace function public.chatbot_touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists chatbot_businesses_touch on public.chatbot_businesses;
create trigger chatbot_businesses_touch
  before update on public.chatbot_businesses
  for each row execute function public.chatbot_touch_updated_at();

drop trigger if exists chatbot_knowledge_touch on public.chatbot_knowledge;
create trigger chatbot_knowledge_touch
  before update on public.chatbot_knowledge
  for each row execute function public.chatbot_touch_updated_at();

drop trigger if exists chatbot_leads_touch on public.chatbot_leads;
create trigger chatbot_leads_touch
  before update on public.chatbot_leads
  for each row execute function public.chatbot_touch_updated_at();

drop trigger if exists chatbot_widget_settings_touch on public.chatbot_widget_settings;
create trigger chatbot_widget_settings_touch
  before update on public.chatbot_widget_settings
  for each row execute function public.chatbot_touch_updated_at();

-- Row Level Security: owners manage their own businesses and data;
-- the public chat widget may read enabled knowledge and insert
-- conversations/messages (anon), nothing more.
alter table public.chatbot_businesses enable row level security;
alter table public.chatbot_knowledge enable row level security;
alter table public.chatbot_conversations enable row level security;
alter table public.chatbot_messages enable row level security;
alter table public.chatbot_leads enable row level security;
alter table public.chatbot_widget_settings enable row level security;

drop policy if exists "owners manage businesses" on public.chatbot_businesses;
create policy "owners manage businesses"
  on public.chatbot_businesses
  for all
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

drop policy if exists "public read businesses" on public.chatbot_businesses;
create policy "public read businesses"
  on public.chatbot_businesses
  for select
  using (true);

drop policy if exists "owners manage knowledge" on public.chatbot_knowledge;
create policy "owners manage knowledge"
  on public.chatbot_knowledge
  for all
  using (
    exists (
      select 1 from public.chatbot_businesses b
      where b.id = business_id and b.owner_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.chatbot_businesses b
      where b.id = business_id and b.owner_id = auth.uid()
    )
  );

drop policy if exists "public read enabled knowledge" on public.chatbot_knowledge;
create policy "public read enabled knowledge"
  on public.chatbot_knowledge
  for select
  using (enabled = true);

drop policy if exists "owners read conversations" on public.chatbot_conversations;
create policy "owners read conversations"
  on public.chatbot_conversations
  for select
  using (
    exists (
      select 1 from public.chatbot_businesses b
      where b.id = business_id and b.owner_id = auth.uid()
    )
  );

drop policy if exists "widget insert conversations" on public.chatbot_conversations;
create policy "widget insert conversations"
  on public.chatbot_conversations
  for insert
  with check (true);

drop policy if exists "owners read messages" on public.chatbot_messages;
create policy "owners read messages"
  on public.chatbot_messages
  for select
  using (
    exists (
      select 1
      from public.chatbot_conversations c
      join public.chatbot_businesses b on b.id = c.business_id
      where c.id = conversation_id and b.owner_id = auth.uid()
    )
  );

drop policy if exists "widget insert messages" on public.chatbot_messages;
create policy "widget insert messages"
  on public.chatbot_messages
  for insert
  with check (true);

-- Leads: owners manage their own; the public widget may only drop a
-- brand-new lead in (no reading, editing or deleting other leads).
drop policy if exists "owners manage leads" on public.chatbot_leads;
create policy "owners manage leads"
  on public.chatbot_leads
  for all
  using (
    exists (
      select 1 from public.chatbot_businesses b
      where b.id = business_id and b.owner_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.chatbot_businesses b
      where b.id = business_id and b.owner_id = auth.uid()
    )
  );

drop policy if exists "widget insert leads" on public.chatbot_leads;
create policy "widget insert leads"
  on public.chatbot_leads
  for insert
  with check (status = 'new' and source = 'Website widget');

-- Widget settings: owners manage their own; the public widget reads
-- the enabled settings so it can render with the right look.
drop policy if exists "owners manage widget settings" on public.chatbot_widget_settings;
create policy "owners manage widget settings"
  on public.chatbot_widget_settings
  for all
  using (
    exists (
      select 1 from public.chatbot_businesses b
      where b.id = business_id and b.owner_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.chatbot_businesses b
      where b.id = business_id and b.owner_id = auth.uid()
    )
  );

drop policy if exists "public read enabled widget settings" on public.chatbot_widget_settings;
create policy "public read enabled widget settings"
  on public.chatbot_widget_settings
  for select
  using (enabled = true);

-- Seed: the three demo businesses (owner_id null = demo rows;
-- claim them by setting owner_id after signing up).
insert into public.chatbot_businesses (type, name, tagline, bot_name, greeting, suggested_questions)
values
  ('school', 'Bright Future School',
   'Admissions, fees and campus life — answered instantly.', 'Nova',
   'Assalam-o-Alaikum! I am Nova, the Bright Future School assistant. Ask me about admissions, fees, timings or transport.',
   array['How can I apply for admission?', 'What is the monthly fee?', 'What are school timings?', 'Is transport available?']),
  ('clinic', 'CarePoint Clinic',
   'Appointments, doctors and services — answered instantly.', 'Cura',
   'Hello! I am Cura from CarePoint Clinic. I can help you book an appointment, check doctor timings or lab services.',
   array['How do I book an appointment?', 'What are clinic timings?', 'Do you offer lab tests?', 'What is the consultation fee?']),
  ('restaurant', 'Zaiqa House Restaurant',
   'Menu, reservations and delivery — answered instantly.', 'Zaiqa',
   'Welcome to Zaiqa House! I am Zaiqa, your host. Ask me about our menu, table booking or home delivery.',
   array['Can I book a table for tonight?', 'What is on the menu?', 'Do you deliver at home?', 'Any offers today?'])
on conflict do nothing;

-- Seed: default widget settings for the demo businesses.
insert into public.chatbot_widget_settings
  (business_id, position, launcher_label, welcome_text, accent_color)
select b.id, 'right', 'Chat with us',
       'Assalam o alaikum! I am ' || b.bot_name || ' from ' || b.name ||
       '. Ask me anything, or leave your number and we will call you back.',
       case b.type
         when 'clinic' then '#0E6E63'
         when 'restaurant' then '#B45309'
         else '#0B5D4E'
       end
from public.chatbot_businesses b
where b.name in ('Bright Future School', 'CarePoint Clinic', 'Zaiqa House Restaurant')
on conflict (business_id) do nothing;

-- Seed: a few demo leads across the pipeline (only when empty, so
-- re-running this file never duplicates them).
insert into public.chatbot_leads
  (business_id, name, contact, interest, note, source, status)
select b.id, seed.name, seed.contact, seed.interest, seed.note,
       'Website widget', seed.status
from (values
  ('Bright Future School', 'Ayesha Khan', '0300-5551234', 'Admissions',
   'Wants admission for Grade 6, asked about the assessment date.', 'new'),
  ('Bright Future School', 'Fatima Noor', 'fatima.noor@example.com', 'Fees',
   'Asked about sibling discount for three kids.', 'qualified'),
  ('CarePoint Clinic', 'Hassan Raza', '0301-5557788', 'Appointments',
   'Wants Dr. Sara slot this week, evening preferred.', 'new'),
  ('Zaiqa House Restaurant', 'Ali Hamza', '0344-5552211', 'Birthday party',
   'Hall for 40 guests next Friday, needs menu quote.', 'qualified')
) as seed (business_name, name, contact, interest, note, status)
join public.chatbot_businesses b on b.name = seed.business_name
where not exists (select 1 from public.chatbot_leads);
