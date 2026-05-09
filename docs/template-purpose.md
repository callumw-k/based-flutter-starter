# Template Purpose & Maintenance Notes

This document holds brick-internal context that does **not** ship to consumers of the `based_flutter` Mason brick. It pairs with `template-foundations.md` (decided foundations — consumer-shippable) and `pending.md` (active backlog).

---

## Purpose

This repo is the seed for a Mason brick — a reusable, opinionated Flutter project template (`based_flutter`). It is built **iteratively**: foundations are added only when a feature or concrete problem motivates them. Avoid speculative scaffolding.

Anything decided in `template-foundations.md` should be defensible as something we'd want in **every** new Flutter project. App-specific concerns do not belong in the brick.

---

## How to use these documents

When starting work on a new piece of the template:

1. **Read the relevant section of `template-foundations.md`** — it may already lock in a decision.
2. **If extending**, update `template-foundations.md` in the same change that adds the feature.
3. **If a backlog item now needs resolving**, brainstorm it explicitly, then move it from `pending.md` to a "Decided foundations" section in `template-foundations.md` with the rationale.
4. **Append new open questions to `pending.md`** as they emerge. Don't pre-answer questions that aren't blocking current work.

---

## Brick maintenance

The Mason brick lives in the sibling repo `based_flutter/`. Manual sync workflow: after meaningful changes to `flutter_reference/`, run `dart run tool/sync.dart` from the based_flutter checkout. See based_flutter's `README.md` for details.

Files in this repo that are **never** synced into the brick: `docs/template-purpose.md`, `docs/pending.md`, `docs/superpowers/`, `env/*.json`, platform directories (`android/`, `ios/`, etc.).