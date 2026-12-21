# AI Chatbot for Business

A Flutter web **chatbot studio** for small businesses: pick a business
type, teach the bot from a knowledge base, test it in a live chat
preview, and watch analytics show what customers ask — and what the
bot still needs to learn.

Built by [Fahad Riaz](https://github.com/fahadRiaz008) as part of a
series of detailed Flutter web systems.

## Signature animation — Neural Pulse

Every system in the series has its own living identity. This one's is
**Neural Pulse**: a small neural network that breathes behind the
hero — glowing violet/cyan nodes fire bright pulses along their
connections, the network speeds up while the bot is "thinking", chat
bubbles morph in with a spring, and the typing indicator ripples like
a signal wave. Cards also use the portfolio soft scroll reveal
(fade + 56px rise glide, `easeOutCubic`) as they scroll into view.

Theme: deep violet/indigo with cyan glow — deliberately distinct from
the emerald Inventory system and the teal Phintech LMS.

## Features

- **Three ready-made businesses** — School (Bright Future School,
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
- **Conversations** — history across channels (website widget,
  WhatsApp, Instagram DM) with full transcripts and answered/
  unanswered badges.
- **Analytics** — conversations, bot replies, answered rate,
  average confidence, top topics chart, and a **Teach the bot** list:
  every unanswered customer question can become a knowledge entry in
  one tap, which also fixes the stored conversation.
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
`chatbot_knowledge`, `chatbot_conversations` and `chatbot_messages`
(intent + confidence + answered flag), indexes, an `updated_at`
trigger, row-level security (owners manage their data; the public
widget can read enabled knowledge and insert chats), and seeds the
three demo businesses.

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

Coming with the first Firebase deploy on a unique `web.app` link
(planned name: `fahad-ai-chatbot.web.app`, if available).

## Project structure

```
lib/
  main.dart            entry point
  app.dart             studio shell (sidebar / mobile pill nav)
  core/theme.dart      deep violet + cyan theme
  brain/chat_brain.dart  intent engine + optional AI API hook
  data/models.dart     Business, KnowledgeEntry, Conversation, ...
  data/store.dart      demo store, seed data, analytics
  screens/             dashboard, chat, knowledge, insights
  widgets/             Neural Pulse animations, shared UI
supabase/schema.sql    chatbot_* tables + RLS + seed
docs/                  Firebase Hosting workflow (add via web UI)
test/                  brain, CRUD/teach flow, 360/390px layout tests
```
