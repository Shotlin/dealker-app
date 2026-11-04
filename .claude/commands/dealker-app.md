---
description: Resume work on the Dealker Flutter customer app (loads CLAUDE.md, PROGRESS.md, plan and design spec, then continues)
argument-hint: "[what to work on — optional; default is 'Next up' in PROGRESS.md]"
---

You are continuing the **Dealker customer app** (Flutter) in `/Users/sayan/Documents/dealker X shotlin/dealker-app`.

Do this first, before anything else:
1. Read, in full: `dealker-app/CLAUDE.md` (rules — they override your defaults), `dealker-app/PROGRESS.md` (state, requirements, next steps), `dealker-app/docs/PLAN.md`, `dealker-app/docs/DESIGN_SPEC.md`.
2. Check the world still matches the docs: `ls dealker-app`, `flutter analyze --no-pub` (baseline 0 errors), and whether the backend answers: `curl -s localhost:4500/api/v1/theme/tabs | head -c 200`. Don't restart the user's Docker stack.
3. Tell the user in 3–5 lines: current phase, what is done, what you will do now.

Then work on: $ARGUMENTS
(If empty: do the first item of "Next up" in PROGRESS.md.)

While working:
- For **every UI change**, open the matching image in `dealker-app/docs/design/` and compare it against a simulator screenshot (recipe in CLAUDE.md). List the differences, fix, re-check. UI must be a duplicate of the image.
- Real API data only; log anything the backend can't supply under "Backend gaps" and tell the user.
- Before ending your turn, update `PROGRESS.md` (checklist, session log, next up, decisions, gaps, new user requirements) — this is how the next session resumes. Update `docs/PLAN.md` / `docs/DESIGN_SPEC.md` if they changed.
- If the user states a new rule or requirement, record it in "Requirements & rules" immediately.
