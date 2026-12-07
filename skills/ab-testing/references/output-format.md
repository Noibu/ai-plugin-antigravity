<!-- overlay: replace — no artifact or page builder on this host — the deliverable is one HTML report file built from assets/report-template.html, with today/proposed previews drawn over live-site screenshots; field rules unchanged — upstream @ c8d5f1e75f0e -->

# Output format: the "Recommended tests" report

The deliverable is ONE HTML file, `<domain-short>-test-recommendations.html`,
saved and handed to the user, with `candidates.json` next to it. Build it
from `assets/report-template.html`: copy the file, keep its `<head>` exactly
(it forces a white page; Antigravity's viewer is dark), and write the
content inside `<main>` in the order below, each bold field its own `<p>`.
Do NOT paste the recommendations into the conversation. The chat gets only the
closing message in the fixed shape SKILL.md defines (quiet-mode rule 5).

The report's job: let a busy merchant read what each test is, see why the
data supports it, see what to confirm on the site, and pick the tests to
create in Noibu. Every test is one section in that order: what to change,
why, the setup as Noibu will receive it, traffic, dev notes.

## Layout

The order and wording of the report, shown in Markdown shorthand (`#` is the `<h1>`, `##` an `<h2>`, `**Field:**` a `<p><b>Field:</b>`, `- ` a list item); write it as HTML in the template.

```markdown
# Recommended tests: <domain>

<goal line: "Goal: Increase add to cart rate (success metric: Add to cart rate).", or "Goal: All goals.">

<data line: "Noibu, <window> (<N> days, about <sessions> sessions, <mobile share> on mobile)", plus one clause when it applies: the market the report is written for, or "checkout is tracked on <sibling domain>"; end it with a period>

<check line: "Checked on the live site <date> (desktop view): <the pages checked>.", or, when the check could not run, "Based on Noibu data only. Page layout and copy were not checked on the live site.">

## 1. <title>

**Where:** <surface path(s)>

**What to change:** <one or two plain sentences: the change a shopper would notice>

**Why:** <one or two sentences: the measured problem, at most 3 numbers; correlational evidence labeled in one clause>

**On the site today:** <one sentence: what the live-site check saw on this surface that bears on the test, e.g. "The product page has one Add to basket button and it scrolls out of view; no sticky bar on desktop."; leave this line out when the check did not reach this surface>

<the preview block: Today and Proposed side by side; see "Previews" below>

**Traffic:** <the metric-volume line>

**Already running:** <the overlap line, only when it applies>

**Fix first:** <only when a verified defect sits on this surface; always include the issue as [#id](issueUrl)>

**Setup in Noibu**
- Title: <title>
- Hypothesis: <hypothesis>
- Success metric: <label> (<baseline>)
- Secondary metrics: <up to 3, or None>
- Targeting: <conditions, or Everyone (skip this section)>
- Variations: A: Original (control) · B: <name>, split equally

**Dev notes:** <1 to 3 sentences per lettered variation, then the "Check on the site first" line>

## 2. ...

## Outside your goal
- <at most 2 one-line candidates on another metric; omit for "All goals">

## Notes
- <footer lines, in plain words (never a tool, field or measure name: "This account can't list existing A/B tests, so overlap with running tests wasn't checked", not "noibu_list_ab_tests returned unauthorized"; "Baselines are approximate; Noibu's setup screen shows the exact figure", not "derived from session funnel depth"), each only when it applies: the multi-market note, "mobile layout was not checked" when a test rests on mobile evidence, the baseline note, the thin-traffic note, the instrumentation note, the blank-country exclusion; one line per idea the live-site check dropped ("Dropped: quick add on category cards, already there."); other testing tools seen on the site; and, only when the check did not run, "Expect one or two tests to fall away once someone checks the live page.">
```

## Previews

Every test shows what its page looks like today and what variation B would
look like, side by side (the `.pv` block in the template). The browser can't
change a live page, so "Proposed" is a **mockup drawn over today's
screenshot**: the same image with the change placed on top of it in HTML,
outlined in a dashed line. Its caption names variation B and says it is a
mockup.

- **Images.** Use the preview shot the live-site check took for this test
  (`references/live-site-check.md`, "Preview shots"), written as
  `src="file:///<path>"`. Both figures use the same image. After saving
  the report, run `node <skill dir>/scripts/inline_images.mjs <report>`
  so the images are embedded and the file can be shared.
- **Size.** Set the `.shot` box's style to the shot's `shotSize`:
  `aspect-ratio:1279/800;--w:1279`. `--w` makes the mockup's text and
  buttons keep the page's proportions, so size overlay content in `em`
  (1em is 14 page pixels), never in `px`. Use the `.pv.phone` variant when the shot is a
  phone shot (`mobileRendered: true`).
- **Placing the change.** The check returns boxes for the named elements
  in the shot's own coordinates (`{x, y, width, height}`, CSS pixels).
  Position each overlay with `left`, `top` and `width` in percent of
  `shotSize` (`left: x / shotWidth × 100%`); leave `height` to its content
  (set it only on `.ov.cover`, which blanks a box). Use the template's pieces:
  `.ov-bar` for a sticky bottom bar (bottom edge of the shot, no box
  needed), `.ov-pills` and `.ov-pill` for filter or sort pills, `.ov-strip`
  and `.ov-tile` for a row of links or categories, `.ov-btn` for an added
  button, `.ov-text` for added copy (a delivery line, a badge), and
  `.ov.cover` to blank out what the change replaces or moves. An added row
  can't push the page down in a mockup, so never lay it over existing
  content: put it over empty space, or put a `.ov.cover` of the same box
  under it so it reads as inserted rather than pasted on top. A cover may hide empty space or what the change replaces, never a control the variant keeps (active filter chips, a buy button): place the new row just below such a control instead. Keep added
  copy short (one line) so it doesn't spill over the page.
- **Content.** Use what the page really says: the product's name and
  price, the site's own button label ("Add to basket"), real filter and
  category names from the check. Never invent a price, a rating or a
  product.
- **Captions.** Today: `<b>Today</b> · <path> (desktop)` or `(phone)`.
  Proposed: `<b>Proposed</b> · B: <variation name> · mockup drawn over today's page`. A mobile
  test drawn on a desktop shot adds "; the test runs on mobile".
- **A dimmed or blank shot** (`"dimmed": true`, or the page is washed
  out when you look at it) is not a preview: leave the block out.
- **No shot for this test** (the check didn't reach the page, or the shot
  doesn't show the part the test changes): leave the preview block out
  and keep the "Check on the site first" line. Never use a shot of a
  different part of the page.

Each test also has a `createInput`: the exact `noibu_create_ab_test`
arguments for it, minus `domainId` and `rationale`, per the mapping in
`references/create-drafts.md`. It is not printed in the report; it goes
into `candidates.json`, and a draft is created from it. The report's setup
block and `createInput` must say the same thing.

## Voice

Write for a busy merchant scanning on a phone. Short sentences. Plain
words. One idea per sentence. Say "shoppers" not "sessions" where the
meaning survives. Never use em dashes: use colons, commas, periods, or
parentheses. No hype adjectives, no pitch framing. At most 3 numbers per
test in `why`; pick the ones that carry the argument. Every number must
come from this run's queries, pages, or documents. A baseline you measured
is "about X%" (the battery derives it from session funnel depth and the
product's own definition may differ, so the setup screen's figure wins);
one you did not measure is "baseline shown at setup".

## Field-by-field rules (the `setup` block and `createInput`)

### Title

Name the change, not the metric. About 30 to 45 characters so it scans in
the tests list, and it must still make sense months later. The backend
derives the test's flag key from it, and a title already used on the
domain is rejected, so never reuse one.

### Hypothesis

Match the shape of the field's own example ("Moving the add to cart button
higher on the PDP will increase add to cart rate."). One sentence:
mechanism → expected direction → the success metric.

### Success metric

Exactly one, and it must be the metric the variant acts on most directly,
not the most impressive one. When the user chose a goal, every test uses
that goal's metric: the goal was the brief, and a test whose most direct
metric is something else does not answer it (it can be one line in
`outsideGoal` instead).

The product supports exactly three success metrics (the set the Noibu
create-test API accepts: ADD_TO_CART_RATE, CHECKOUT_CONVERSION_RATE,
PAGE_VIEW_TO_URL_RATE with either a page URL or a page group). Write the
label the way the setup screen shows it:

| Write this label | Use when the variant directly drives... |
| --- | --- |
| Add to cart rate | adding a product to the cart |
| Checkout conversion rate | completing a purchase |
| Viewed page: \<URL\> | reaching one specific page (a landing page, the checkout URL, a sale page) |
| Viewed page: page group \<name\> | reaching any page in a Noibu page group (product pages, collection pages, checkout, cart) |

So "more checkout starts" is `Viewed page: page group Checkout` (or the
checkout URL when the domain has no Checkout group), "more product page
views" is `Viewed page: page group Product`, and "more collection views" is
`Viewed page: page group Collection`. Use the page group names exactly as
the domain's data reports them (Batch 1 query #8 lists them); if the
domain has no page groups, fall back to the URL form with the path from
Batch 1 #5. Average order value exists as a secondary metric
only. Do not use metrics outside this set (no bounce rate, revenue per
session, exit rate, scroll depth, email capture, or per-step completion
rates). If a test's natural KPI is unsupported, choose the nearest
supported metric and, at most, note in one clause what the test
consequently does not measure.

If checkout completion is not instrumented on the domain (Batch 1 check
#4), do not use Checkout conversion rate; use `Viewed page: page group
Checkout` (or the checkout URL) and say in one clause that the test
measures reaching checkout, not buying.

### Secondary metrics

Up to 3. They give directional context and never decide the winner, so pick
the ones that would catch a side effect of this specific variant (a cart
change that might depress order size: Average order value; a routing change
that might just shuffle traffic: Viewed page on the destination). "None" is
a fine value; do not pad.

### Targeting

Only write conditions the product can express: UTM campaign, UTM medium,
UTM source, UTM term, UTM content, device type (Mobile, which includes
tablets, or Desktop), and location (country, set in the console).
Conditions combine with "and". Example: "UTM medium is email and device
type is Mobile". If the evidence is not segment-specific, write "Everyone
(skip this section)": targeting narrows traffic, and less traffic means a
longer wait for a verdict, so recommend a condition only when the measured
gap lives in that segment. If a candidate's natural audience cannot be
expressed with these conditions (returning customers, cart value bands,
logged-in state), either widen it to everyone and note the dilution in one
clause, or drop the candidate; do not invent targeting the setup screen
does not offer. On a multi-market store, write the market as a location
condition to be added in the console after creation ("Location is United
Kingdom, set in the console"), and keep `createInput` free of it. (Custom attributes registered through the SDK can extend
targeting, but that is dev work, not a setup-screen option; if a test
genuinely needs one, say so in dev notes, not in Targeting.)

### Variations

Variation A is always "Original" and is the control; never rename it. Name
B (and C at most: more variants split traffic thinner and stretch the
verdict) with a short noun phrase describing the experience, because that
name is what the results page, the verdict banner, and the SDK's flag value
will carry ("Button above info box", not "Variant B"). Default to "split
equally"; recommend an uneven split only with a stated reason.

### Dev notes

Noibu owns the split, targeting, and metrics; the store's own code decides
what each variation renders, by reading the assignment from Noibu's SDK
(the pattern is documented in `references/shared/noibu-feature-flag-sdk.md`
for the skill that writes the code), so a developer is in the loop on every
test and the variation code must be live before the test starts. These
notes are the one to three sentences per lettered variation that tell that
developer what to build: the page, the element or block, and what changes.
Concrete enough to start from ("PDP: move the whole add-ons block after the
trust badges block in the product info column"), never actual code, and
never instructions for A (the control renders the current experience by
definition). Name the block to change, not the inner element. End each
test's notes with one "Check on the site first" line: what the developer
must confirm on the live page before building (the control looks as the
report assumes, the variant does not already exist), because this host
does not read the site.

### Fix first

Omit when there is nothing verified to fix. When a verified defect (error,
broken element, poor vitals, from this run's queries) sits inside a
test's surface, one line: what to fix and why it would otherwise pollute
the test's result.

## Guardrails and results framing

Guardrails are fixed and automatic in the product: error rate, P95 LCP,
sample ratio mismatch. They warn; they never block. Do not present ordinary
metrics as "guardrails" and do not invent per-test guardrails. Results in
the product are Bayesian ("chance to win", verdict banners); do not explain
this in the report and do not fabricate expected lifts, run durations, or
power calculations. No confidence ratings, no sizing, no duration
estimates: the product computes "About N days to reach a verdict" from the
real traffic at setup. The one traffic figure a card carries is
`metricVolume`: the measured weekly count of the success metric's event,
which is a fact from this run's queries, not a projection.

## Ranking

Order by evidence strength × traffic exposure × plausible effect, not
novelty. Aim for 3 to 6 tests.
