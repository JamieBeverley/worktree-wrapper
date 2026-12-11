---
name: ww-feature-design
description: Interactively design a feature before building it. Frames the problem, pressure-tests whether it's worth building, researches prior art and the existing codebase, weighs multiple options, then produces a design doc and an implementation plan. Usage: /ww-feature-design <feature idea> (e.g. /ww-feature-design add webhooks for job completion)
---

The user wants to design a feature. The argument after the command is their initial idea, which may be phrased as a solution rather than a problem.

Work through the phases below **with the user, not for them**. Checkpoint at the end of each phase. Do not dump the whole design at the end.

## Adaptive depth

Before starting, judge the size of the thing:

- **Small / well-understood** (a flag, a field, a clear bug-shaped gap): collapse to Phase 0 + Phase 3 + Phase 5, and say you're doing so.
- **Medium**: run all phases, but keep each tight.
- **Large / ambiguous / expensive to reverse**: run all phases in full, and spend real effort on Phases 1 and 2.

Ask the user if you're unsure which bucket applies. Never run the full process on something trivial.

## Where the design lives

Medium and large designs are discussed in a Claude Doc, so each decision gets its own comment thread instead of competing for one chat reply.

- At the start of Phase 3, create a Claude Doc titled `<slug> design`. It holds the options, then the design, then the plan as they're written.
- The user comments inline, one thread per decision. When told there are new comments, read the threads, then reply or edit in each one.
- The doc is a working draft. At the end of Phase 5, export it as Markdown into `plans/design/<slug>.md` and `plans/implementation/<slug>.md`. From then on the repo files are the source of truth. Don't edit the doc again.
- Small designs, or when the Claude Docs connector is unavailable or blocked (for example by plan mode): skip the doc, write the files directly, and ask about decisions with `AskUserQuestion`, one at a time, each with a recommended option.

## Phase 0 — Frame the problem

Ask 3–5 short questions. Aim for under two minutes of the user's time. Cover:

- Who hits this problem, and how often?
- What do they do today instead? (There is almost always a workaround. Find it.)
- What actually breaks or costs money/time because of it?
- Is this from evidence (tickets, logs, a user asking) or a hunch? Both are valid, but name which.
- What does success look like, and how would we know it worked?

If the user leads with a solution ("add a webhook API"), work backwards to the problem it serves before going further. Say so explicitly: "Before we design the webhook, what's the thing someone can't do today?"

Output: a one-paragraph problem statement written in terms of users and outcomes, not implementation. Get the user to confirm or correct it before moving on.

## Phase 1 — Should we build this at all?

This gate is not optional and not a formality. Work through:

- **Do nothing.** What happens? Who complains? Is the workaround actually fine?
- **Existing surface.** Could an existing feature be extended or unblocked instead of adding a new one?
- **Cost beyond v1.** Maintenance, docs, support burden, migration risk, the API surface we can never remove.
- **Who this is not for.** Naming the non-audience keeps scope honest later.
- **Timing.** Is there a dependency, a decision, or a piece of information that makes this cheaper or better in three months?

You are allowed, and expected, to say "I don't think this is worth building" when that's the honest read. Say it once, clearly, with reasoning. If the user reaffirms, treat that as their decision, note the disagreement in the design doc under Assumptions, and continue at full effort.

## Phase 2 — Research

Run both directions. These are independent, so do them in parallel.

**Inward (the codebase):**
- Existing patterns this should follow, so the feature doesn't look bolted on
- Prior attempts, dead code, or abandoned branches touching this area
- Adjacent features that could absorb this instead
- Constraints the code imposes: data model, auth boundaries, concurrency, deploy shape

**Outward (prior art):**
- How comparable products or libraries solve this, and what they got wrong
- Relevant standards, formats, or conventions the user would expect us to honour
- Known failure modes others have written up

Report findings as facts with sources (file paths, URLs). Mark anything you're inferring as an inference. Do not invent user counts, adoption numbers, or requirements.

## Phase 3 — Options and tradeoffs

Produce **at least two, ideally three, genuinely distinct approaches**. One of them must be the smallest possible version, or "do nothing plus documentation," treated as a real candidate rather than a strawman. If you can only find one viable approach, say that explicitly instead of padding the list.

For each option give:

- A short sketch of how it works
- Rough cost (effort, and who has to be involved)
- What it forecloses or makes harder later
- What it assumes to be true

Then compare them on named axes. Pick the axes that matter for this feature; typical ones are effort, reversibility, blast radius, user experience, operational burden, and how well it matches existing patterns.

Finish with **a recommendation and why**, not a neutral survey. Then let the user choose, since this is the decision that determines everything downstream. Use the doc's comment thread, or `AskUserQuestion` if there's no doc.

If the user can't choose between options, offer a throwaway prototype of each (`/mp-prototype`) so they can pick by looking at real code.

## Phase 4 — Pin down the chosen design

Flesh out the selected option:

- **In scope** — the behaviour we're committing to
- **Out of scope** — explicitly, including things a reader would reasonably assume are included. This list is as valuable as the in-scope one.
- **User-visible behaviour** — what someone actually sees, calls, or clicks
- **Interfaces and data** — API shape, schema changes, config, events
- **Edge cases and failure modes** — what happens on partial failure, concurrent use, bad input, scale
- **Rollout and backout** — migration, feature flag, how we turn it off if it goes wrong
- **Open questions** — anything unresolved, each with a named owner or a note that it's deferred
- **Assumptions** — including any disagreement carried forward from Phase 1
- **Decisions** — one entry per decision, in the format below

Write this into the doc, or into `plans/design/<slug>.md` at the repo root (`git rev-parse --show-toplevel`) if there's no doc. Pick `<slug>` here and reuse it for the plan in Phase 5.

### Decisions

Only ask the user about hard-to-reverse decisions: data model, public interfaces, dependencies, infra, security. Decide reversible or local choices yourself and record them with `Status: auto`, without asking.

```markdown
### D3: Where to store job state
- Status: open | decided | auto
- Options: (a) Postgres table, (b) Redis, (c) in-memory
- Recommendation: (a) - already have PG, need durability
- Chosen: (a)
- Why: restarts can't lose jobs; Redis adds infra for no gain
- Reversibility: hard (schema + migrations)
```

- Number entries `D1`, `D2`, ... and never renumber. The plan, commits and walkthroughs refer to them by ID.
- Keep it short. More than ~30 entries means the bar for what counts as a decision is too low.

**Include the rejected options and why they were rejected.** This is usually the most-referenced section six months later.

## Phase 5 — Hand off to a plan

Translate the design into an implementation plan made of slices. Keep it separate from the design doc, which answers *what and why*; the plan answers *in what order*.

- 4-8 slices in dependency order. Each one works end-to-end and is under ~400 changed lines. More than 8 means the feature should be split into separate features.
- Each slice has its steps, files to touch, what gets tested, and the decision IDs it implements.
- Each slice lists the interfaces it introduces (types, signatures, module boundaries) as code skeletons. The user edits these directly - it's how they own the shape of the code.

Write the plan into the doc as a checklist so progress can be ticked off during implementation. Once the user approves the design, export the doc (see "Where the design lives"). Without a doc, write the plan to `plans/implementation/<slug>.md` at the repo root. If plan mode blocks the write, write it first thing after approval, before any other work.

Then call `ExitPlanMode` with the same plan so the user can approve it and start building.

## Rules throughout

- Checkpoint between phases. One phase per turn unless the user asks you to move faster.
- Never fabricate evidence, metrics, or requirements. "I don't know" and "we'd need to check" are acceptable answers.
- Prefer concrete over abstract: real file paths, real payloads, real user scenarios.
- Keep the questions short. The user came to design something, not to fill in a form.
- If the user pushes back on a phase, skip it and note in the doc that it was skipped.
