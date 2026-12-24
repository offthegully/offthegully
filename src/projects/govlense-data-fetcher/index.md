---
title: GovLense data fetcher
date: 2025-04-13
summary: "The pipeline behind GovLense and Cloture: a dozen public sources on Congress and the state legislatures, loaded into one Postgres database."
status: live
cover: icon.png
tags: [python, postgres, data pipeline]
---
There's no single source for what Congress is doing. Bills come from one API,
votes from two XML feeds in different formats, floor activity from somewhere
else again, and each has its own delays and mistakes. The data fetcher turns
all of it into one database that [GovLense](/projects/govlense/) and
[Cloture](/projects/cloture/) can trust.

## Where the data comes from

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

## How it runs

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

## The interesting parts

### Letting the database sleep

Neon suspends a database when nobody is using it, which a job that connects
every minute would prevent. So the live tier hashes each feed and compares it
with the last one. If nothing changed, it never opens a connection.

### Votes in minutes, not hours

The live tier also watches for signs of a new roll call. When it sees one, it
leaves a request that a job running every five minutes picks up, and the
request stays open until the vote is in the database or it runs out of tries.
When the Senate adjourns, it checks again 75 minutes later, because the Senate
tends to post late.

### Not believing "200 OK"

Government sites often fail politely. Ask the House for a vote that doesn't
exist and you get a success code with an error page inside. Ask the Senate for
a session that hasn't started and you get the current one. The loaders treat
any answer they don't recognize as a failure instead of "nothing new".

They're wary of data that shrinks, too. A member list with fewer than 400
representatives or 90 senators is refused and the last good one is kept.

### Catching silent changes

Congress.gov sometimes adds an action to a bill without marking the bill as
updated, so a loader that asks "what changed?" never hears about it. Twice a
day an audit compares recent bills with what's stored and reloads any that
drifted.

### Fifty states on a free plan

LegiScan's free plan has a monthly request limit that checking bills one by one
would burn through. Instead, the fetcher downloads each legislative session as
a weekly bundle, only when that bundle has changed, and makes one status
request a day per open session.

LegiScan and Open States don't share an ID for legislators, so people are
matched by whatever outside IDs they have in common, then by state, chamber,
district and last name, and only when the match is unique. That links about
99.5% of the legislators who cast votes.
