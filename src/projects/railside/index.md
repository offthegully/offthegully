---
title: Railside
date: 2026-06-12
summary: "An iPhone app for riding Amtrak: is my train running, how late is it, where is it, and when should I leave?"
status: on the App Store
link: https://apps.apple.com/us/app/railside-amtrak-tracker/id6782654346
cover: icon.png
tags: [ios, swiftui, trains]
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
[Railside backend](/projects/railside-backend/). The app's networking types are
generated from the backend's OpenAPI spec, so the two can't quietly disagree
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

Railside is an independent app and isn't affiliated with or endorsed by Amtrak.
