---
title: GovLense
date: 2025-04-05
summary: "An iPhone app for following Congress: bills, votes, hearings, and what your own representatives are doing."
status: on the App Store
link: https://apps.apple.com/us/app/govlense-congress-tracker/id6763469523
cover: icon.png
tags: [ios, react native, expo, typescript, postgres, ai]
---
What Congress does is public, but it's spread across half a dozen government
sites and written for people who already know how it works. GovLense puts it in
one app, starting with the three people who represent you. It's free,
non-partisan and works without an account.

## What it does

Enter a ZIP code or address, or share your location, and the app finds your
representative and senators.

- **Home**: what your reps did this week, a deck of bills worth knowing about,
  the latest big vote and the next hearing.
- **Congress**: every member, committee and leadership post, how the House and
  Senate compare, and what becomes of the bills they introduce.
- **Activity**: what's happening on the House and Senate floors, the schedule,
  and committee meetings.
- **Reps**: a two-week recap of your representatives and any other members you
  follow.
- **Bills in full**: actions, amendments, cosponsors, votes, summaries and
  Congressional Research Service reports.
- **State legislatures**: bills, votes and legislators for all 50 states and
  DC, from [LegiScan](https://legiscan.com) and
  [Open States](https://openstates.org).
- **Alerts**: a push when one of your reps' bills is voted on, passes, goes to
  the President or becomes law, plus a morning digest. An optional account adds
  a Monday email recap.

## How it's built

The app is Expo and React Native. Behind it are a [Hono](https://hono.dev) API
on Node and an always-on worker that sends notifications, both on Fly.io, with
[Neon](https://neon.tech) serverless Postgres. The app, API and worker share
one pnpm workspace, which also holds [Cloture](/projects/cloture/), a more
casual app on the same backend. The data comes from a separate pipeline, the
[GovLense data fetcher](/projects/govlense-data-fetcher/).

### One contract, and it only grows

An app update has to go through App Store review, so old versions stay in use
long after the API moves on. Every response is described once, as a Zod schema
that the API and the apps share. New fields are optional and lists of known
values stay open, so a change on the server can't break an app someone
installed months ago.

### Headlines from Claude, with guardrails

Official bill titles rarely tell you what a bill does. Claude Haiku writes a
one-line headline in plain English and rates each bill as major, notable, minor
or ceremonial, which helps decide what gets shown first.

Bills go to the model ten at a time, and it has to repeat each bill's number
with its answer so a headline can't land on the wrong bill. Headlines that lean
on jargon are thrown out, and a headline is rewritten when better source
material arrives.

### Notifications that send once

A bill's passage can show up in two sources, hours or days apart. Each event
gets a key built from what happened, such as "this bill passed the House on
this date", and that key is recorded per device before anything is sent.
Whichever source arrives first triggers the push, and the second is ignored.

The worker doesn't poll for news. The data fetcher wakes it after loading new
data, with an hourly check as a fallback, so the database can go to sleep when
nothing is happening.

### Personal, without a profile

The server sends everyone the same scored pool of bills, and the phone reorders
it around your interests. Representative lookups are cached by district, never
by address, and your state legislative districts never leave the phone.
