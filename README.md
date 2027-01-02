# BotStudio — Chatbot for Any Website

A Flutter web **chatbot studio** for any website — a business, a
personal site, a portfolio, anything. One guided, autosaving form:
Basics → Your Website → Questions & Answers → Appearance → Test →
Publish/Connect. No templates, no categories.

Built by [Fahad Riaz](https://github.com/fahadRiaz008).

**Live:** https://fahad-ai-chatbot.web.app

## How it works

1. Fill the form — website name, about, bot name, welcome message.
2. Add contact details and your WhatsApp number for leads.
3. Teach the bot at least 3 answers in your own words — or use the
   **Bulk Q&A Importer**: paste many questions and answers at once
   (`Q:`/`A:` pairs, `Question | Answer` lines, or a question with
   its answer underneath), check the preview, and add every ready
   answer in one tap. Questions the bot already knows, repeats in
   the paste, and pairs missing an answer are named in plain
   English and skipped, never added twice. The same step holds the
   **Answer Polish Studio**: a 0–100 friendliness score for your own
   words, with safe tidies previewed before they apply (spacing,
   punctuation, repeated words, a missing "?", ALL-CAPS softened to
   sentence case) and plain advice for answers that are too short,
   a long wall of text, missing a next step, duplicated, blank, or
   switched off. Meaning is never invented — polish in one tap, or
   apply each tidy on its own.
4. Pick one of 6 mascots, a colour and the bubble position. The
   same step holds **Smart Quick Questions**: the tappable chips
   visitors see first are tested against the real bot (a chip the
   bot cannot answer, a repeat, or an over-long chip is named in
   plain English), scored 0–100, and the best four are recommended
   from answers you already taught it — what you offer, price,
   contact, hours, in the order visitors ask, one chip per topic.
   Put the best four on in one tap, swap a single chip in (the
   weakest chip makes room), or keep writing your own below.
5. Test it in the live preview (beside the form on desktop), and
   check the **Publish Readiness Coach** score — a 0–100 audit of
   your name, answers, quick questions, WhatsApp and buttons, with
   one plain-English fix per amber item and tappable suggestions
   for questions visitors commonly ask. Then run the **Visitor Test
   Pack**: realistic visitor questions (prices, contact, timings, one
   in Roman Urdu, your own quick questions, and one off-topic probe
   the bot should hand over to you) are asked to the real bot, each
   reply is shown with an Answered / Handed to you / Needs an answer
   verdict and a visitor score, and any gap can be added to step 3
   with one tap. The same step holds **Confusion Guard**: every
   question you taught (plus each "other ways to ask" phrase) is
   asked to the real bot and checked to land on its own answer, so
   answers that steal each other's questions are named with the
   shared words behind the mix-up, scored 0–100, and the words
   that tell them apart can be added in one tap. The same step
   holds the **Roman Urdu Bridge**: every taught answer is asked
   in Roman Urdu the way visitors really type ("Fees kitni hai?",
   "Jagah kahan hai, pata bata dein?") and checked to land on its
   own answer, scored 0–100 with understood / wrong-answer /
   no-answer verdicts. Answers the bot cannot reach in Roman Urdu
   can be taught the everyday Roman Urdu words in one tap, and the
   bridge re-checks immediately. The same step holds the **Privacy
   Shield**: because answers travel inside the copied embed code, it
   scans exactly what gets published for a CNIC/ID number, bank
   IBAN, card number (Luhn-checked), a password or secret code, a
   long account number, or an internal staff note — scored 0–100,
   each risky item shown masked, never in full. Contact email,
   phone and WhatsApp are meant to be public and are never flagged;
   switched-off answers are not scanned. One tap hides an item from
   visitors (an internal-note sentence is removed whole) and the
   shield re-checks immediately. The same step holds **Link
   Doctor**: every link a visitor can tap — website address, useful
   links, contact email, WhatsApp, links inside answers and answer
   buttons — is checked for placeholder addresses, a missing
   https://, spaces, a mistyped start and insecure http, scored
   0–100 with broken / check-first verdicts. Certain corrections
   apply in one tap and re-check immediately; placeholder links and
   wrong numbers are named for the owner to replace, never guessed.
6. Choose your platform — Custom HTML, WordPress, Shopify, Wix,
   React, Next.js, Flutter Web or Other — follow only its numbered
   steps, copy the embed code, and paste it into your website.
   The same step holds the **Bot Backup Vault**: copy a portable,
   safety-coded backup of the whole bot (website details, every
   answer, widget look — never leads), keep it in a note or email,
   and paste it back on any device to restore. A pasted backup is
   checked first and previewed (answers, quick questions, WhatsApp,
   warnings) before anything changes; a damaged or edited backup
   is refused in plain English.

Your answers and settings travel inside the copied code. Changed an
answer later? Copy the new code and paste it over the old one.
Visitor leads open in the owner's WhatsApp, message prefilled.

The studio header is a full-size premium glass bar — content scrolls
beneath it and fades out through an ivory gradient, portfolio-style. The form
stays easy: each step shows a Done / To do pill and a tick in the hero
chips, a "Continue" button jumps to the first unfinished step,
suggestion chips already added are marked and disabled, and finished
Q&A cards collapse to a one-line preview so the form stays short.

The app and widget are English-only; the in-app user manual is
available in Urdu and English.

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
