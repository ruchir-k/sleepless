# Design: README as a GitHub landing page

## Intent and why

A visitor landing on the GitHub repo should understand within a few seconds what
Sleepless is, why it exists, and how to get it. The current README is accurate
but shaped like a spec: a small off-center hero followed by state tables, a
9-step manual checklist, and build instructions. The value proposition is buried.
The audience on GitHub is mixed — Mac users with the problem and developers who
want to understand or contribute — so the rewrite serves both.

## Goals

- A first screen that carries the hook: logo, name, one-line promise, the real
  green "Protected" screenshot, and a short 3-step install.
- Trust signals near the top: no network, no telemetry, only our own caffeinate
  is controlled, ad-hoc signed, open source.
- The differentiator stated plainly: green means *caffeinate* holds the sleep
  assertion, not `bluetoothd` or luck.
- Preserve essentially all current technical content in a clearly signposted
  section for developers.

## Non-goals

- No new screenshots or logo work; the three screenshots and `docs/icon.png`
  were just refreshed and stay as-is.
- No new release artifact, installer, or Homebrew formula; install stays
  `git clone && make install` into `~/Applications`.
- No app code, behavior, or build script changes.
- No invented claims, download buttons, or badges that don't exist.

## Anti-goals

- Marketing fluff with no substance, emoji soup, or exaggerated promises.
- Hiding the safety model — it is the strongest reason to trust the app.
- Breaking relative image links on GitHub or dropping the Lucide attribution.

## Constraints

- GitHub-flavored Markdown only; images must remain relative paths.
- Work happens on `feature/implementation` (PR #2 is open).
- CLT-only environment: verification is a README/GitHub-render review, not a build.

## Approaches considered

1. **End-user landing only.** Strongest emotional pull, but developers see little
   architecture up front.
2. **Developer doc only.** Maximum credibility, but weak attraction for the
   visitor who just has the problem.
3. **Hybrid (chosen).** Landing-page top, then a "For developers" section holding
   the current detail. GitHub traffic is usually mixed and this loses nothing.

## Decided how

- New top: centered logo + name, a one-line promise, a short problem statement,
  the `protected.png` hero screenshot, a 3-step quick start, and a compact trust
  strip.
- A "Three states, one glance" section shows all three screenshots in a compact
  layout instead of hiding two in a `<details>` block, since the visuals are the
  product.
- A short "Why this isn't just another keep-awake toggle" section makes the
  assertion-source distinction concrete.
- Everything else — status table, menu table, safety behavior, build/test, manual
  checklist, project layout, credits — moves under a clearly marked developer
  section with wording tightened but no substance removed.
- Keep `LICENSES.md` link and Lucide ISC attribution in place.

## What is left to the builder

- Exact wording and final section order.
- Sanity-check the rendered Markdown structure (headings, image paths, tables).
