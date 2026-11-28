# README Landing Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn `README.md` into a GitHub landing page that hooks a visitor in seconds while preserving all existing technical detail.

**Architecture:** One file, two edits. First replace the top block (hero, problem, states, quick start, trust) with a landing-page opening; then move the remaining technical sections under a clearly marked developer heading with tightened wording. No app code, images, or build scripts change.

**Tech Stack:** GitHub-flavored Markdown, existing PNG screenshots in `docs/screenshots/`.

**Spec:** `docs/superpowers/specs/2026-11-28-readme-landing-page-design.md`

## Global Constraints

- GitHub-flavored Markdown only; all image paths stay relative (`docs/...`).
- Install instructions stay `git clone https://github.com/ruchir-k/sleepless.git` → `cd sleepless` → `make install` → `open ~/Applications/Sleepless.app`. Never `/Applications`.
- No release download button, Homebrew formula, or invented badge — none exists.
- Keep all three existing screenshots and `docs/icon.png`; do not regenerate or replace them.
- Keep the Lucide ISC attribution and `LICENSES.md` link.
- Work on `feature/implementation`; PR #2 picks up pushed commits automatically.
- Verification is a Markdown/render review, not a build (`scripts/test.sh` is unaffected).

## Review Focus

- **GitHub rendering of image paths** — a wrong relative path gives a visitor broken images. Task 2 verifies every `docs/...` path in the README resolves to a real file.
- **Hidden states stay visible** — moving the two states out of `<details>` must not accidentally delete them. Task 1 verifies all three screenshot lines are plain Markdown images.
- **Developer content survives the reorg** — `-w`, `SMAppService`, `LSUIElement`, bundle id, all nine checklist items. Task 2 greps for these exact strings after the edit.
- **No false install claim** — a visitor must not be sent to a nonexistent download or wrong path. Task 1 verifies the exact four-command block from Global Constraints.
- **Attribution preserved** — removing the Credits section would break the Lucide license notice. Task 2 verifies `LICENSES.md` is linked and "ISC" appears.

---

### Task 1: Landing-page opening

**Files:**
- Modify: `README.md` (current lines 1–63)

**Interfaces:**
- Consumes: existing `docs/icon.png` and `docs/screenshots/protected.png`, `incidentally-awake.png`, `both-flags-off.png`.
- Produces: a centered hero (logo + name + one-line promise), a short problem statement, the visible three-screenshot state gallery, the four-command quick start, and a trust strip. The sections that follow start after this block.

- [ ] **Step 1: Replace the opening block through the Quick start note**

Rewrite lines 1–63 so the reader sees, in order: centered logo and name, a one-line promise ("Your Mac won't sleep while your agents run. And you'll know — at a glance — that it won't."), a short paragraph naming the problem (agents run for hours; `bluetoothd`/`coreaudiod`/`powerd` assertions make naive indicators misleading), the `protected.png` screenshot as hero, a "Three states, one glance" section with all three screenshots as plain `![...](docs/screenshots/...)` images and captions (green Protected / amber Incidentally awake / grey At risk), the exact four-command quick start, and a compact trust list: no network or telemetry, only Sleepless's own caffeinate is controlled, ad-hoc signed, open source, launch-at-login off by default. Do not use `<details>`. Do not mention a download or release.

- [ ] **Step 2: Verify the opening**

Run:

```bash
sed -n '1,80p' README.md
grep -n '^!\[' README.md
```

Expected: all three screenshots appear as plain image lines; no `<details>`; the four quick-start commands match Global Constraints exactly; no `/Applications/Sleepless.app` without the `~`.

- [ ] **Step 3: Commit**

```bash
git add README.md
git commit -m "docs: lead README with the Sleepless landing page"
```

### Task 2: Developer section and final verification

**Files:**
- Modify: `README.md` (current lines 64–140)

**Interfaces:**
- Consumes: the developer sections left after Task 1 (`Menu`, `Safety behavior`, `Build and test`, `Manual checklist`, `Project layout`, `Credits`).
- Produces: a single README with a `## For developers` heading containing the retained sections, plus a short "Why this isn't just another keep-awake toggle" paragraph before it that states the assertion-source distinction.

- [ ] **Step 1: Add the differentiator paragraph and developer heading**

Immediately after the trust strip, add a short section explaining that Sleepless turns green only when a `caffeinate` process holds a system-sleep assertion — not when another daemon does — because that is the only signal that actually predicts whether the Mac stays awake. Then add `## For developers` and move every remaining section beneath it, tightening prose but keeping each factual claim and all nine manual-checklist items. Keep `LICENSES.md` linked under Credits.

- [ ] **Step 2: Verify content preservation and links**

Run:

```bash
for s in '-w <app pid>' 'SMAppService' 'LSUIElement' 'com.ruchirkumbhare.sleepless' 'scripts/test.sh' 'LICENSES.md' 'ISC'; do grep -qF "$s" README.md || echo "MISSING: $s"; done
for f in $(grep -o 'docs/[A-Za-z0-9/._-]*' README.md | sort -u); do test -e "$f" || echo "BROKEN: $f"; done
grep -c '^[0-9]\+\.' README.md
```

Expected: no `MISSING:` or `BROKEN:` lines; the checklist count is 9.

- [ ] **Step 3: Read the whole file once**

Run: `cat README.md`

Expected: heading order is hero → states → quick start → trust → differentiator → `For developers` → retained sections; no duplicated headings or orphaned prose.

- [ ] **Step 4: Commit and push**

```bash
git add README.md
git commit -m "docs: group developer detail under a clear README section"
git push origin feature/implementation
```

Expected: PR #2 at `https://github.com/ruchir-k/sleepless/pull/2` shows two new commits.
