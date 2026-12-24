---
title: Identity Crisis
date: 2026-09-25
summary: "A pass-the-phone party game for iPhone and iPad: work out which person or character you are before everyone else does."
status: on the App Store
link: https://apps.apple.com/us/app/identity-crisis-guess-people/id6831803538
cover: icon.png
tags: [game, ios, swiftui]
---
Identity Crisis is a party game for one phone and a group of people. Everyone
gets a person or fictional character they have to work out, and everyone can
see who you are except you.

## How it plays

1. **Add players.** Enter each player's name and the person or character
   they'll be guessing. A character is hidden once it's locked in. Drag
   players to set the turn order. You need at least two.
2. **Pass the phone.** On your turn, start the countdown and turn the screen
   toward everyone else so they can see who you are. Shake the phone or tap
   to put it away.
3. **Ask yes or no questions.** Narrow it down, and keep notes as you go.
   Notes are tagged with the turn they were written on and carry over to your
   next turn.
4. **Call it.** Tap "I got it!" when you've guessed it, or give up (the app
   asks you to confirm with "I'm a wimp"). Play goes on until everyone's done.
   The results screen ranks players by how many turns they took and lists
   who gave up.

Tapped the wrong button? The handover screen has a Back button that returns
to the previous turn, including undoing "I got it" or "Give up".

## How it's built

A native SwiftUI app for iPhone and iPad.

- An `@Observable` game model moves each turn through three phases: handover
  (pass the phone), show (the countdown and your character on screen) and
  question (asking, notes and ending your turn). It skips players who have
  finished, and keeps just enough of the previous turn to make Back work.
- Shake to continue comes from a small UIKit view, wrapped for SwiftUI, that
  listens for the system shake gesture.
- One shared theme (turquoise, navy and off-white) covers light and dark mode.
- App Store screenshots come from a script. It builds the app once, then
  relaunches it in the simulator on each screen and saves a screenshot.

There's no account, no network and nothing stored: games run on the device
and are gone when they end.
