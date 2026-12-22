# AI Chatbot for Business

A Flutter web **chatbot studio** for small businesses: pick a business
type, teach the bot from a knowledge base, test it in a live chat
preview, and watch analytics show what customers ask — and what the
bot still needs to learn.

Built by [Fahad Riaz](https://github.com/fahadRiaz008) as part of a
series of detailed Flutter web systems.

## Signature design — BotStudio (premium)

Mature SaaS look for business owners: deep emerald and warm amber on
soft ivory, Plus Jakarta Sans app headings with Inter body,
a living sweet mascot (blinking, bobbing, live-pulse rings) in an
emerald aurora hero ("Your AI is live"), staggered card entrances,
soft scroll reveal, hover lift and press-scale feedback, Chats Answered / New Leads stat cards, and big
quick-action tiles — My Answers, Try My Bot, Customers, Reports.
Plain labels and large tap targets keep it easy for non-technical
owners. No cartoon/clay, no generic purple-AI theme.

## Make it yours (sellable)

In **My Shop** every owner writes their own business name, owner
name, business type (school / clinic / restaurant / shop), bot name,
greeting and bot colour, with a live preview. Choices and answers
persist in the browser, so each buyer gets their own bot.

## Features

- **Four ready-made businesses** (school, clinic, restaurant, shop) — School (Bright Future School,
  bot "Nova"), Clinic (CarePoint Clinic, bot "Cura") and Restaurant
  (Zaiqa House, bot "Zaiqa"), each with its own greeting, suggested
  questions and seeded knowledge base. Switch anytime; the whole
  studio follows.
- **Smart local brain (no paid API)** — real intent detection over
  the knowledge base: keyword + synonym scoring ("cost" → fees,
  "join" → admissions), exact-phrase bonus, question-overlap scoring,
  conversation-context follow-ups ("And what documents?",
  "How much is it?"), greeting/thanks/human-handoff intents, and a
  confidence score on every reply.
- **Live chat preview** — talk to the bot like a customer: typing
  wave, suggested questions, quick replies after each answer, and
  intent + confidence chips on every bot bubble. On desktop a
  **Brain inspector** panel shows the last intent and confidence live.
- **Knowledge base CRUD** — add/edit/pause/delete entries
  (topic, question, answer, keywords), search + category filters,
  usage counters. Edits apply to the bot instantly.
- **Customers** — history across channels (website widget,
  WhatsApp, Instagram DM) with full transcripts and answered/
  unanswered badges.
- **Website widget + lead capture** — a live preview of the
  embeddable chat widget on a mock website: breathing launcher with
  a pulse ring that morphs open into a working mini chat (same local
  brain, suggested questions, typing wave). Widget settings —
  position (bottom left/right), launcher label, welcome message,
  accent colour, on/off — update the preview instantly and generate
  a copyable embed snippet. Visitors can **request a callback**;
  name + phone/email are validated and saved as a lead.
- **Leads pipeline** — every captured lead with interest, source and
  note, moving New → Contacted → Qualified → Closed on an animated
  glowing pipeline. Search + status filters, add/advance/delete,
  total / new-waiting / qualified / conversion stats, and a
  new-leads badge on the Customers tab. Leads and widget settings
  persist in the browser alongside the bot customisation.
- **Reports** — conversations, bot replies, answered rate,
  average confidence, top topics chart, website-leads pipeline with
  conversion, and a **Teach the bot** list: every unanswered
  customer question can become a knowledge entry in one tap, which
  also fixes the stored conversation.
- **Bot settings** — business name, bot name, tagline and greeting.
- **Responsive** — desktop sidebar + full multi-column layout;
  mobile gets a compact floating pill nav and a full-height chat
  (tested at 360px and 390px with no overflow).

## AI engine: demo brain + optional API hook

By default the bot runs **fully locally** — no API key, no cost, no
secrets in code. A clearly structured hook for a real LLM provider
is included (`lib/brain/chat_brain.dart`, `AiApiConfig` /
`RemoteAiResponder`) and stays **off** unless configured at build
time:

```bash
flutter run -d chrome \
  --dart-define=AI_API_KEY=your-key \
  --dart-define=AI_API_ENDPOINT=https://your-provider.example/v1 \
  --dart-define=AI_MODEL=your-model
```

## Supabase-ready data layer

The app runs in demo mode with realistic seed data. When a Supabase
project is connected, run [`supabase/schema.sql`](supabase/schema.sql)
in the SQL editor: it creates `chatbot_businesses`,
`chatbot_knowledge`, `chatbot_conversations`, `chatbot_messages`
(intent + confidence + answered flag), `chatbot_leads` (widget
callback capture with a new → contacted → qualified → closed
pipeline) and `chatbot_widget_settings` (position, launcher label,
welcome text, accent colour), indexes, `updated_at` triggers,
row-level security (owners manage their data; the public widget can
read enabled knowledge/settings, insert chats and drop in brand-new
leads — never read them back), and seeds the demo businesses,
widget settings and a few leads.

## Tech stack

- Flutter (web-first, Material 3), Dart
- Zero third-party dependencies — plain `ChangeNotifier` store
- Local rule-based intent engine (`lib/brain/chat_brain.dart`)
- Supabase-ready SQL schema with RLS (`supabase/schema.sql`)
- Firebase Hosting on a unique `web.app` link (workflow in `docs/firebase-hosting-workflow.yml`)

## Run it

```bash
flutter pub get
flutter run -d chrome
```

Tests and release build:

```bash
flutter analyze
flutter test
flutter build web --release --pwa-strategy=none
```

## Live demo

https://fahad-ai-chatbot.web.app

## Project structure

```
lib/
  main.dart            entry point
  app.dart             studio shell (sidebar / mobile pill nav)
  core/theme.dart      BotStudio emerald/amber/ivory theme
  brain/chat_brain.dart  intent engine + optional AI API hook
  data/models.dart     Business, KnowledgeEntry, Lead, WidgetSettings, ...
  data/store.dart      demo store, seed data, analytics, leads, snippet
  screens/             dashboard, chat, knowledge, insights, leads (widget studio)
  widgets/             glass scene, ring gauges, shared UI
supabase/schema.sql    chatbot_* tables + RLS + seed
docs/                  Firebase Hosting workflow (add via web UI)
test/                  brain, CRUD/teach flow, 360/390px layout tests
```
