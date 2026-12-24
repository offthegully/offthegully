---
title: Cloture
date: 2026-09-18
summary: "Congress, without the homework: an iPhone app for what happened this week and how your three representatives voted."
status: coming soon
link: https://cloture.govlense.app
cover: icon.png
tags: [ios, react native, expo, typescript, ai]
---
[GovLense](/projects/govlense/) shows you everything Congress does. Cloture is
for everyone who doesn't want everything. It covers the week's few big stories,
how your two senators and your House member voted, and whether they showed up.
It takes a couple of minutes and doesn't need an account.

## What it does

- **This Week**: the biggest stories in plain English, each with how your three
  voted.
- **The Floor**: who controls each chamber, whether it's in session, the votes
  that mattered and how much time it has spent working.
- **My Reps**: a swipeable deck of your reps' votes, their attendance, and a
  page for each with a button to call their office, script included.
- **The weekly ballot**: up to five real measures from the week. Say how you'd
  have voted, see how your reps did, and build up a score of who votes your way.
- **Notifications**: a weekly recap, plus an alert when your reps split or one
  breaks with their party.
- **Sharing**: send a vote, bill or member to anyone. The link opens as a web
  page, so they don't need the app.

## How it's built

Cloture is an Expo and React Native app in the same workspace as GovLense. The
two share an API, a database and a notification worker, all fed by the
[GovLense data fetcher](/projects/govlense/#the-data-pipeline). The
[website](https://cloture.govlense.app) and the pages behind shared links are
Astro.

### The server is the editor

Which story leads, what counts as a split and how a sentence is worded are all
decided on the server, and the app shows what it's given. A bad call can be
fixed in minutes instead of waiting on App Store review, and any card can be
switched off remotely.

### Headlines that don't give away the answer

Claude Haiku writes the one-line headlines and rates how much each bill
matters. A headline says what a measure does and never how the vote went,
because the same line is used on the ballot to ask how you'd vote. Four words
are banned from the app outright: "pro forma", "work period", "roll call" and,
yes, "cloture".

### Numbers that are fair

It's easy to make a politician look bad with a true number. An attendance
figure always appears next to the chamber's average. A member only "broke
ranks" if at least 80% of their party voted the other way. Hours on the floor
come with a reminder that the floor isn't the whole job.

### Filling in for a slow record

The official record can trail the floor by a day or more, and many bills pass
by voice with no roll call at all. Going by the official record, the app once
said the House had passed one bill in a week when it had passed 15. Now it
reads the live floor feeds too, and switches to the official record when it
arrives.

### Few interruptions, little data

Alerts about your reps are capped at one a day and two a week, and never arrive
overnight. The app keeps a log of what it sent, and what it held back and why.

Your district, the members you follow and your ballot answers stay on your
phone, where your scores are worked out. The server only learns who your three
representatives are if you turn notifications on.
