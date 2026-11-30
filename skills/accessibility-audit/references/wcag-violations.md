<!-- generated: passthrough -->

# WCAG violations reference — platform-agnostic

Scanning engine: **axe-core**, injected directly into the page. Checks
structural/programmatic WCAG failures only — not content quality (alt text
accuracy, link text phrasing, heading wording).

For fix locations, read `references/platforms/<platform>.md` if the domain's
platform is known, otherwise `references/platforms/generic.md`. File-path/
template guidance belongs there, not here.

---

## Common violations

| Issue | WCAG criterion | Level |
|---|---|---|
| Colour contrast < 4.5:1 (normal text) | 1.4.3 Contrast (Minimum) | AA |
| Colour contrast < 3:1 (large text / UI) | 1.4.11 Non-text Contrast | AA |
| Heading levels skip (e.g. H1 → H3) | 1.3.1 Info and Relationships | A |
| Interactive control nested inside another interactive control | 4.1.2 Name, Role, Value | A |
| Missing alt attribute on images | 1.1.1 Non-text Content | A |
| Hidden form fields still readable by screen readers | 1.3.1 / 4.1.2 | A |
| Broken link / 404 | 2.4.4 Link Purpose (In Context) | A |
| Missing focus indicators | 2.4.7 Focus Visible | AA |
| Unlabelled form control | 3.3.2 Labels or Instructions | A |

Not exhaustive. axe-core's `violations` array is authoritative — record
everything it returns. For a rule not in this table, use its `helpUrl` for
the WCAG criterion.

In any output shown to a person (report, chat summary), link each criterion
to its W3C page: `https://www.w3.org/WAI/WCAG21/Understanding/<slug>.html`
— e.g. `1.4.3` → `contrast-minimum`, `4.1.2` → `name-role-value`. Use
axe-core's `helpUrl` to confirm the slug rather than guessing it.

## Recurring patterns

- Promo banners: most common contrast failure (light text on saturated
  background, often just under 4.5:1).
- Nav dropdowns: nested `<a>`/`<button>` → 4.1.2. Fix once in the shared
  nav/header component.
- Filter/sort labels marked up as `<h2>` for styling → 1.3.1, `moderate`.
- Footer country/currency selectors: visually hidden but DOM-present.
- Third-party widgets (rewards, chat, reviews): not fixable in site code —
  `needs-investigation`, note to raise with vendor. Never patch a
  third-party embed directly.
- Clearance/sale pages: verify 200 before scanning — high-traffic 404s are
  `critical` (2.4.4) but the fix is nav/redirect, not code; route to a human.

---

## Severity

Use axe-core's `impact` field as-is: `minor` | `moderate` | `serious` |
`critical`.

- 404 on a high-traffic page: not returned by axe-core (it scans a loaded
  page) — assign `critical` manually (WCAG 2.4.4).

---

## Pooling

Before scoring or reporting anything, pool every violation across all
audited pages into one list. Deduplicate first — this is the most
important step.

- If the same **selector + criterion** appears on multiple pages, it's one
  shared-component violation, not several. Collapse it into a single
  pooled entry and sum the traffic across every page it appears on.
- "Selector" means the shared-component identifier (a class/snippet/
  section — e.g. `.promo-banner`, `header nav a`), not every literal DOM
  node. 33 product-card titles sharing one CSS rule are one pooled entry
  with 33 instances, not 33 entries.
- Two violations with the same rule id but different selectors (e.g. body
  text contrast vs. a banner's contrast) are different pooled entries —
  they're different fixes, even under the same rule.
- Pooling by exact selector + criterion means axe-core's `impact` should
  already be uniform within a pooled entry — if it isn't, use the most
  severe value present.

## Priority

Shared ranking, used the same way in reports and when automatically
drafting pull requests (PR) — pool first (see **Pooling** above), then
score each pooled entry:

```
priority = severity_weight × log10(total_30d_pageviews_affected) × breadth_multiplier

severity_weight (from axe-core impact):
  critical  5.0
  serious   3.0
  moderate  1.5
  minor     0.5

breadth_multiplier:
  1.0 + (0.2 × number of pages the violation appears on), capped at 2.0
```

Traffic is log-scaled deliberately — a violation shouldn't get 9x the
weight just because its page has 9x the pageviews of another. Breadth is
scored separately from traffic so a shared-component violation (same
selector pattern on many pages) ranks above a single-page violation with
comparable per-page traffic.

Sort descending by `priority`. This produces the ranking for both a
report's "ordered by priority" list and the top-N selection when
automatically drafting pull requests (PR) — don't compute it differently
in the two modes.

---

## Noibu audit results (this host's scanner)

`noibu_list_detected_issues` returns one row per rule per page:
`{id, humanId, title, description, url, device, impact, state, fixStatus,
firstSeenAt, lastSeenAt}`. There is no rule id, selector, HTML snippet,
element count or help URL in the row, so:

- **Severity** from `impact`: 4 critical, 3 serious, 2 moderate, 1 minor.
- **Instances**: each row is one rule on one page, so the stats paragraph
  counts rows ("We found 46 violations across the 10 pages: one rule failing
  on one page each. Many repeat on several pages; pooled, that's 14 unique
  fixes.").
- **Pooling**: same `title` = one pooled finding, whatever page it is on;
  pages affected = the pages with that title, pageviews = the sum of their
  30-day pageviews; severity = the highest `impact` among them.
- **Where the elements are**: the page's audit run link
  (`https://console.noibu.com/<domain UUID>/ada-audit/runs?ids=<run id>`),
  which lists each failing element with its selector and HTML.
- **WCAG criterion** from the `title` (the checker's rule description).
  Use this table; for a title not in it, name the criterion only when you
  are sure which rule it is, otherwise write "WCAG criterion: see the audit
  run" and keep the finding. A title the table marks **best practice**, and any title not in the table that says **should** rather than **must** (that is how the checker words its best-practice rules), is not a WCAG
  2.1 AA failure: leave it out of the findings, the counts and the
  severity cards, and add one line under the Pages scanned table ("N
  best-practice issues, which are not WCAG failures, are listed in the
  Noibu audit runs.").

| Title (as the audit writes it) | Criterion | W3C slug |
|---|---|---|
| Images must have alternative text | 1.1.1 | non-text-content |
| Image buttons must have alternate text | 1.1.1 | non-text-content |
| `[role="img"]` elements must have an alternative text | 1.1.1 | non-text-content |
| `<svg>` elements with an img role must have an alternative text | 1.1.1 | non-text-content |
| `<object>` elements must have alternative text | 1.1.1 | non-text-content |
| Videos must have captions | 1.2.2 | captions-prerecorded |
| Certain ARIA roles must contain particular children | 1.3.1 | info-and-relationships |
| Certain ARIA roles must be contained by particular parents | 1.3.1 | info-and-relationships |
| `<ul>` and `<ol>` must only directly contain `<li>`, `<script>` or `<template>` elements | 1.3.1 | info-and-relationships |
| `<li>` elements must be contained in a `<ul>` or `<ol>` | 1.3.1 | info-and-relationships |
| `<dl>` elements must only directly contain properly-ordered `<dt>` and `<dd>` groups, `<script>`, `<template>` or `<div>` elements | 1.3.1 | info-and-relationships |
| `<dt>` and `<dd>` elements must be contained by a `<dl>` | 1.3.1 | info-and-relationships |
| Table cells that use the headers attribute must only refer to cells in the same table | 1.3.1 | info-and-relationships |
| autocomplete attribute must be used correctly | 1.3.5 | identify-input-purpose |
| Elements must meet minimum color contrast ratio thresholds | 1.4.3 | contrast-minimum |
| Links must be distinguishable without relying on color | 1.4.1 | use-of-color |
| Zooming and scaling must not be disabled | 1.4.4 | resize-text |
| Scrollable region must have keyboard access | 2.1.1 | keyboard |
| Delayed refresh under 20 hours must not be used | 2.2.1 | timing-adjustable |
| Page must have means to bypass repeated blocks | 2.4.1 | bypass-blocks |
| Documents must have `<title>` element to aid in navigation | 2.4.2 | page-titled |
| Links must have discernible text | 2.4.4 | link-purpose-in-context |
| `<html>` element must have a lang attribute | 3.1.1 | language-of-page |
| `<html>` element must have a valid value for the lang attribute | 3.1.1 | language-of-page |
| lang attribute must have a valid value | 3.1.2 | language-of-parts |
| Form elements must have labels | 4.1.2 | name-role-value |
| Select element must have an accessible name | 4.1.2 | name-role-value |
| Buttons must have discernible text | 4.1.2 | name-role-value |
| Input buttons must have discernible text | 4.1.2 | name-role-value |
| Interactive controls must not be nested | 4.1.2 | name-role-value |
| Frames must have an accessible name | 4.1.2 | name-role-value |
| Elements must only use supported ARIA attributes | 4.1.2 | name-role-value |
| Elements must only use permitted ARIA attributes | 4.1.2 | name-role-value |
| ARIA attributes must conform to valid names | 4.1.2 | name-role-value |
| ARIA attributes must conform to valid values | 4.1.2 | name-role-value |
| Required ARIA attributes must be provided | 4.1.2 | name-role-value |
| ARIA roles used must conform to valid values | 4.1.2 | name-role-value |
| ARIA hidden element must not be focusable or contain focusable elements | 4.1.2 | name-role-value |
| `aria-hidden="true"` must not be present on the document body | 4.1.2 | name-role-value |
| ARIA commands must have an accessible name | 4.1.2 | name-role-value |
| ARIA input fields must have an accessible name | 4.1.2 | name-role-value |
| ARIA toggle fields must have an accessible name | 4.1.2 | name-role-value |
| ARIA meter / progressbar / tooltip nodes must have an accessible name | 4.1.2 | name-role-value |
| Heading levels should only increase by one | best practice | |
| Page should contain a level-one heading | best practice | |
| All page content should be contained by landmarks | best practice | |
| Landmarks should have a unique role or role/label/title (i.e. accessible name) combination | best practice | |
| Document should have one main landmark | best practice | |
| Banner / contentinfo / main / complementary landmark should not be contained in another landmark | best practice | |
| Elements marked as presentational should be consistently ignored | best practice | |
| ARIA role should be appropriate for the element | best practice | |
| Alternative text of images should not be repeated as text | best practice | |
| Table headers in a data table must refer to data cells | 1.3.1 | info-and-relationships |
| Form field must not have multiple label elements | 3.3.2 | labels-or-instructions |
| Ensure that the page, or at least one of its frames contains a level-one heading | best practice | |
| Ensure that scrollable region has keyboard access *(older wording)* | 2.1.1 | keyboard |
| Touch targets must have sufficient size and space | WCAG 2.2 (2.5.8), not 2.1 AA: treat as best practice | |

Plain-English descriptions and suggested fixes come from what the rule
checks (the row's `description`) and the platform file; never claim to know
which element failed beyond what the audit run shows.

---

## Scan mechanics (Playwright fallback only)

1. Navigate to the plain page URL (no query parameter).
2. Inject axe-core, call `axe.run()`. Returns
   `{ url, timestamp, violations, passes, incomplete, inapplicable }`.
3. Each `violations` entry: `id`, `impact`, `helpUrl`, `nodes` (CSS
   `target` selectors, HTML snippets, `tags` e.g. `wcag2a`, `wcag21aa`).
4. Parse `violations` directly. No screenshots — the report and any PR/ticket
   evidence use the selector + HTML snippet from `nodes` instead. Screenshot
   capture and per-finding cropping was slow and token-heavy for little
   marginal value over that text data.
5. `incomplete` entries: not confirmed violations — surface separately as
   "needs manual review" if the count is notable.

Record per page: URL, 30-day pageview count, violation count by `impact`, and
`{rule id, WCAG tag(s), impact, selector, html snippet, helpUrl}` per
violation.

**If injection fails** (CSP block):
- Retry once against the plain URL.
- If site-wide, report it explicitly — don't silently switch scanning
  engines.


