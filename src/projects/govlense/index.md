---
title: GovLense
date: 2025-04-05
summary: "An iPhone app for following Congress: bills, votes, hearings, and what your own representatives are doing."
status: on the App Store
link: https://apps.apple.com/us/app/govlense-congress-tracker/id6763469523
cover: icon.png
tags: [ios, react native, expo, typescript, python, postgres, data pipeline, ai]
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
casual app on the same backend. The data comes from a separate
[pipeline](#the-data-pipeline).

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

<h2 id="the-data-pipeline">The data pipeline</h2>

There's no single source for what Congress is doing. Bills come from one API,
votes from two XML feeds in different formats, floor activity from somewhere
else again, and each has its own delays and mistakes. The data fetcher turns
all of it into one database that GovLense and
[Cloture](/projects/cloture/) can trust.

### Where the data comes from

- **[Congress.gov](https://www.congress.gov)**: bills and their full text,
  amendments, committees, hearings, nominations, laws and Congressional
  Research Service reports.
- **House Clerk and Senate**: roll-call votes, live floor activity and
  schedules.
- **Government Publishing Office**: the Daily Digest, for which days each
  chamber met.
- **[congress-legislators](https://github.com/unitedstates/congress-legislators)**:
  members, terms, leadership and committee seats.
- **[Voteview](https://voteview.com)**: ideology scores.
- **[LegiScan](https://legiscan.com)** (CC BY 4.0) and
  **[Open States](https://openstates.org)**: bills, votes and legislators for
  all 50 states and DC, from 2025 on.

### How it runs

It's plain Python and SQL, with no framework or ORM, writing to
[Neon](https://neon.tech) serverless Postgres. It runs in Docker on a single
VPS, split into tiers by how fast the data changes:

- **Live**, every minute: House and Senate floor activity.
- **Votes**, checked every 5 minutes: new roll calls, when there are any.
- **Hot**, every 4 hours: bills, amendments, hearings, votes and schedules.
- **Warm**, twice a day: members, laws, research reports and state data.
- **Cold**, weekly: ideology scores and a full re-check of the session's votes.

One failed step doesn't stop the rest of its tier, and it sends a push alert to
my phone.

### The interesting parts

#### Letting the database sleep

Neon suspends a database when nobody is using it, which a job that connects
every minute would prevent. So the live tier hashes each feed and compares it
with the last one. If nothing changed, it never opens a connection.

#### Votes in minutes, not hours

The live tier also watches for signs of a new roll call. When it sees one, it
leaves a request that a job running every five minutes picks up, and the
request stays open until the vote is in the database or it runs out of tries.
When the Senate adjourns, it checks again 75 minutes later, because the Senate
tends to post late.

#### Not believing "200 OK"

Government sites often fail politely. Ask the House for a vote that doesn't
exist and you get a success code with an error page inside. Ask the Senate for
a session that hasn't started and you get the current one. The loaders treat
any answer they don't recognize as a failure instead of "nothing new".

They're wary of data that shrinks, too. A member list with fewer than 400
representatives or 90 senators is refused and the last good one is kept.

#### Catching silent changes

Congress.gov sometimes adds an action to a bill without marking the bill as
updated, so a loader that asks "what changed?" never hears about it. Twice a
day an audit compares recent bills with what's stored and reloads any that
drifted.

#### Fifty states on a free plan

LegiScan's free plan has a monthly request limit that checking bills one by one
would burn through. Instead, the fetcher downloads each legislative session as
a weekly bundle, only when that bundle has changed, and makes one status
request a day per open session.

LegiScan and Open States don't share an ID for legislators, so people are
matched by whatever outside IDs they have in common, then by state, chamber,
district and last name, and only when the match is unique. That links about
99.5% of the legislators who cast votes.
