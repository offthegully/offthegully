---
title: Railside
date: 2026-06-12
summary: "An iPhone app for riding Amtrak: is my train running, how late is it, where is it, and when should I leave?"
status: on the App Store
link: https://apps.apple.com/us/app/railside-amtrak-tracker/id6782654346
cover: icon.png
tags: [ios, swiftui, typescript, bun, postgres, machine learning, trains]
---
Railside is for the day you take the train. It doesn't sell tickets. It tells
you whether your train is running, how late it is, where it is right now and
when to leave for the station. It's free, with no account and no ads.

## What it does

- **Trips**: your current or next trip fills the home screen, over a map of the
  train. Add one by destination or train number, or share your Amtrak eTicket
  to the app and it fills in the trip, car and seat.
- **Leave by**: when to head out, using the current drive time to the station.
- **Live Activity**: your trip on the Lock Screen and in the Dynamic Island,
  plus a Home Screen widget.
- **Alerts**: time to leave, track or gate posted, departure changed, running
  much later, cancelled, and ten minutes from your stop.
- **Following**: keep an eye on someone else's train, or send a link so they
  can follow yours without the app.
- **Explore**: every Amtrak train on a live map, with arrivals and departures
  for each station.
- **Passport**: the rides you've taken, drawn as your own rail map with miles,
  stations and time lost to delays, ready to share.

## How it's built

A native SwiftUI app for iOS 18 and later, using MapKit for the live map,
ActivityKit for Live Activities and WidgetKit for the widget. The Passport maps
are drawn by hand in a SwiftUI `Canvas`. Trips and Passport history are saved
on the phone.

The trains, arrival times and alerts come from the
[backend](#the-backend). The app's networking types are generated from the
backend's OpenAPI spec, so the two can't quietly disagree
about what a field means.

### One arrival time, everywhere

The app never works out its own arrival time. The server decides it once, and
the map, timeline, Live Activity and notifications all show the same minute.
When a train could plausibly run later, the app says so next to the estimate:
"rarely later than 6:40".

### Time the way the timetable tells it

Trains cross time zones and midnight, and both make phone clocks misleading.
Times are shown in the station's own zone, labelled when that matters. A day on
the railroad ends at 3 AM, so a 12:30 AM arrival still belongs to tonight's
train and not tomorrow's.

### On-time for your trip, not the train

A train's overall on-time record can hide a lot. In one check of 119 trains,
35% had on-time rates that differed by ten points or more between Washington
and Philadelphia. When you're choosing a train, Railside shows the last 90 days
for that departure, measured at the station where you're getting off.

### Built around moments

A feature has to help in a particular situation: choosing a train, riding,
waiting at a station, meeting someone, or looking back afterward. "Generally
useful" isn't enough. It's why the trip is the home screen and not a tab you
have to go and find.

<h2 id="the-backend">The backend</h2>

Railside needs to know where every Amtrak train is and when it will really
arrive. The backend checks every 30 seconds, works out an
arrival time for each stop ahead, and sends updates to the app.

### What it does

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

### How it's built

TypeScript on [Bun](https://bun.sh) with [Hono](https://hono.dev), and
PostgreSQL with PostGIS for anything to do with geography. The model is trained
in Python with LightGBM. The API describes itself with an OpenAPI spec
generated from its Zod schemas, which the iOS app builds its types from. It all
runs in Docker on a single VPS.

### Predicting arrivals

Amtrak publishes its own estimates, and they're a good place to start. The
model learns how far off they tend to be, given the route, the distance left,
whether the delay is growing and how the train is moving.

Across 340,406 predictions from December 6 to 15, 2026, Railside's arrival times
had **20% less error than Amtrak's own estimates**. That's a ten-day record,
and it was measured just before a change that made the model lean earlier. It
isn't better everywhere yet: on the Pacific Surfliner, for one, the two are
about even.

#### It has to earn its place every night

The model is retrained nightly and tested on recent trips it hasn't seen. The
test is split by how far away the arrival is, from under 30 minutes to more than
eight hours. The model is only used at the distances where it beats the
starting estimate; everywhere else, riders see that estimate. A new model that
does worse than the current one is never published.

#### Early is better than late

A wrong arrival time isn't equally bad in both directions. If it's too early,
you wait on the platform. If it's too late, you can miss the train. So the model
is trained to lean early, and a second prediction gives the "rarely later than"
time shown beside it.

#### One answer, held steady

The arrival time is decided once per update and used everywhere: the app,
station boards, notifications and Live Activities. It only changes when two
updates in a row agree, so it doesn't flicker between 6:41 and 6:42.

#### Python trains, TypeScript predicts

LightGBM models are decision trees, so the server walks them directly in
TypeScript, with no Python service to call. Training runs in its own container
with a memory limit, so a heavy night can't take the API down.

### Trusting the data carefully

Sometimes the feed says a train is at a station when it hasn't arrived. Taken at
face value, that had ended 185 trips early in 60 days, including one train
marked as finished about 75 minutes before its last stop nearly every day. An
arrival now needs an actual arrival time.

Delay history is just as strict: it counts only arrivals that were observed,
never estimates. For one train's arrivals in Boston, 47% of the sample had
turned out to be estimates.

Notifications are recorded in the database before they're sent, so a restart
doesn't send one twice.

Railside is an independent app and isn't affiliated with or endorsed by Amtrak.
