# BetaCarrot – no Open World, Remembered Items

Status: resolved

## Problem Statement

Open World as the default / base gear only works partly. While farming gold I wanted to change my second trinket; BetaCarrot swapped it back every time.

Cause (confirmed with a test against 2.4.0): in a slot Open World decided, a hand change was only kept by Adopting, and Adopting refused every item another Situation assigns; the Hand Override (2.4.0) skipped Open World's slots.

## Solution (user's decision, 2026-12-15)

Open World goes completely. BetaCarrot works with what the player wears: without an active Situation the current equipment is the player's own (Free Slots). When a Situation changes a slot, BetaCarrot remembers what was there and puts it back when the slot is free again (Remembered Items). A hand change during a Situation stays a Hand Override. Details are the implementer's: every decision is in `OmnyForever_BetaCarrot/docs/SPEC.md`, "Extension 2026-12-15", and in the BetaCarrot GLOSSARY (Free Slot, Remembered Item, Hand Override, Open World).

## Tickets

`issues/01-remembered-items.md` (one slice: Engine, Settings v5 migration, UI, docs).
