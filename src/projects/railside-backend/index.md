---
title: Railside backend
date: 2026-06-14
summary: "The service behind Railside: it tracks every Amtrak train, predicts when each will arrive, and tells riders when something changes."
status: live
link: https://railside.xyz
cover: icon.png
tags: [typescript, bun, postgres, machine learning, trains]
---
[Railside](/projects/railside/) needs to know where every Amtrak train is and
when it will really arrive. The backend checks every 30 seconds, works out an
arrival time for each stop ahead, and sends updates to the app.

## What it does

- **Live trains**: positions, speeds and stop-by-stop times from Amtrak's
  train-tracking map data, streamed to the app.
- **Routes and timetables**: from Amtrak's published GTFS schedules.
- **Arrival times**: for every upcoming stop, from a model trained on past
  trips.
- **Station boards and delay history**: what's due, and how each train usually
  does.
- **Notifications**: alerts and Live Activity updates, sent straight to Apple's
  push service.
- **eTicket import**: turns the text of an Amtrak eTicket into a trip.

## How it's built

TypeScript on [Bun](https://bun.sh) with [Hono](https://hono.dev), and
PostgreSQL with PostGIS for anything to do with geography. The model is trained
in Python with LightGBM. The API describes itself with an OpenAPI spec
generated from its Zod schemas, which the iOS app builds its types from. It all
runs in Docker on a single VPS.

## Predicting arrivals

Amtrak publishes its own estimates, and they're a good place to start. The
model learns how far off they tend to be, given the route, the distance left,
whether the delay is growing and how the train is moving.

Across 340,406 predictions from December 6 to 15, 2026, Railside's arrival times
had **20% less error than Amtrak's own estimates**. That's a ten-day record,
and it was measured just before a change that made the model lean earlier. It
isn't better everywhere yet: on the Pacific Surfliner, for one, the two are
about even.

### It has to earn its place every night

The model is retrained nightly and tested on recent trips it hasn't seen. The
test is split by how far away the arrival is, from under 30 minutes to more than
eight hours. The model is only used at the distances where it beats the
starting estimate; everywhere else, riders see that estimate. A new model that
does worse than the current one is never published.

### Early is better than late

A wrong arrival time isn't equally bad in both directions. If it's too early,
you wait on the platform. If it's too late, you can miss the train. So the model
is trained to lean early, and a second prediction gives the "rarely later than"
time shown beside it.

### One answer, held steady

The arrival time is decided once per update and used everywhere: the app,
station boards, notifications and Live Activities. It only changes when two
updates in a row agree, so it doesn't flicker between 6:41 and 6:42.

### Python trains, TypeScript predicts

LightGBM models are decision trees, so the server walks them directly in
TypeScript, with no Python service to call. Training runs in its own container
with a memory limit, so a heavy night can't take the API down.

## Trusting the data carefully

Sometimes the feed says a train is at a station when it hasn't arrived. Taken at
face value, that had ended 185 trips early in 60 days, including one train
marked as finished about 75 minutes before its last stop nearly every day. An
arrival now needs an actual arrival time.

Delay history is just as strict: it counts only arrivals that were observed,
never estimates. For one train's arrivals in Boston, 47% of the sample had
turned out to be estimates.

Notifications are recorded in the database before they're sent, so a restart
doesn't send one twice.
