<!-- overlay: antigravity — add — replaces site-validation.md on this host: the built-in browser runs Playwright-style locator scripts in a worker with no page JavaScript, so the read uses locators, ariaSnapshot and screenshots, and there are no injected previews -->

# Live-site check (Antigravity built-in browser)

Purpose: confirm or kill every data-derived candidate before it reaches the
report. For each surface the check answers: (1) does the change a test would
make already exist? (2) is the problem a defect rather than a test? (3) what
does the surface really show, so "Why", the dev notes and the "Check on the
site first" line are accurate?

## What the browser can and can't do

The check runs in a **browser subagent** (`invoke_subagent` with
`TypeName: "browser"`, `Model: "flash"`). Its `webview_browser` tool runs
Playwright-style scripts in an isolated worker:

- Works: `page.goto`, `page.title`, `page.content()` (HTML with `<script>`
  tags stripped), `page.ariaSnapshot()` / `locator.ariaSnapshot()`,
  `getByRole` / `getByText` / `locator(css)` with `count`, `innerText`,
  `allInnerTexts`, `getAttribute`, `boundingBox`, `isVisible`, `isDisabled`,
  `page.mouse.wheel`, clicks, `page.networkRequests()`, `page.screenshot()`.
- Does not work: `evaluate` and anything that runs JavaScript in the page,
  `addStyleTag` / `addScriptTag` (so no injected previews), xpath, cookies.
- The viewport tends to fall back to **desktop** once a page finishes
  loading, even after `setViewportSize`. The prompt tries a phone viewport
  again after load and reports whether it held (`mobileRendered`); make a
  mobile-layout claim only from a page read with `mobileRendered: true`.
- `isVisible()` is true for an element scrolled out of view; use
  `boundingBox()` against the viewport height to tell whether something is
  on screen.
- Accessible names can differ from visible text ("Add Flocked Fir Tree to
  basket" vs "Add to basket"): match buttons with
  `page.locator("button").filter({ hasText: /add to (basket|cart|bag)/i })`
  as well as `getByRole`.
- Screenshots land in the subagent's own folder
  (`.../brain/<subagent id>/browser_sandbox/screenshots/...`); a `path`
  argument keeps only its file name. The script result lists the saved path.
- Each script returns at most 10 KB. Return counts, short texts and paths,
  never whole snapshots or HTML.

## When it runs

Launch the subagent **in the Block 4 message**, next to the Batch 2 queries,
as soon as Batch 1 has named the surfaces. Don't wait for it: the Batch 2
results usually land first. When everything else is in and its message
hasn't arrived, write one status line ("Checking the live site…") and wait;
its reply arrives as a message in the same turn. Never end the run without
it unless it reports it was blocked.

Two subagent calls per run, never a third: the **read** below (Block 4),
and the **preview shots** after synthesis (see "Preview shots"), which can
also carry any element the read missed.

## Surfaces (from Batch 1)

| Goal | Surfaces |
| --- | --- |
| Add to cart rate | home, top product page by visits, top listing page by visits, search results if search is in the top pages |
| Product or collection page views | home, top listing page, top product page when product pages show as exits |
| Viewed page: \<URL\> | home, that URL |
| Checkout starts / completes | home, top product page, the cart page (empty: the check never adds to cart) |
| All goals | home, top product page, top listing page, the cart page |

Use full URLs on the domain (`https://<domain><path>`). Take mobile's top
URL when the mobile and desktop lists differ. For the product page, send
the top two product URLs: the subagent uses the first one that can be
bought (a page showing "unavailable" or "out of stock" on its buy box is
skipped).

## The subagent prompt

Send this, with the surfaces filled in and the questions for each surface
type kept only for the surfaces you send. Ask for one script per surface,
so a failure on one page doesn't stop the rest.

```
Live-site check for an A/B test report on <domain>. Read only: never log in,
never add to cart, never submit a form, never click Accept on a consent
banner (decline, or "required/necessary only", if it blocks the page; else
leave it). Use one webview_browser script per page, wait with
waitForLoadState("load") or locator.waitFor() (never waitForTimeout), and
return small JSON (counts, short texts under 120 characters, paths). If a
call fails, record the error under that field and carry on. Don't
summarize: reply with one JSON object, keyed by page, exactly as the
scripts returned it.

HOME <url>
- title; first 300 characters of body innerText (announcement bar, promos)
- any text matching /free (delivery|shipping)|click ?& ?collect|returns/i
  (up to 5, under 120 characters each)
- testing tools: hosts in page.networkRequests() matching
  /optimizely|vwo|convert\.com|abtasty|kameleoon|dynamicyield|intelligems|shoplift|visually|monetate|qubit|adobe.*target|google.*optimize/i
- consent banner: present? has a decline / necessary-only button?
- screenshot "home.png" (top of page)

EVERY PAGE: after load, call page.setViewportSize({width: 390, height: 844})
again and read page.locator("body").boundingBox(). mobileRendered = its width
is 420 or less. Record mobileRendered and do the rest of that page's reads in
whatever layout you got. Grids and cards often render after load: before
counting anything on a listing or search page, wait for the first product
link (locator.first().waitFor({ timeout: 8000 })), scroll it into view, and
count after that.

PRODUCT <url 1> (or <url 2> if url 1 shows "unavailable" or "out of stock" at
the buy box; record which one you used)
- h1 text; price text near it; stock or delivery message near the buy box
- the main buy button: buttons matching /add .*to (basket|cart|bag)|add to
  (basket|cart|bag)|buy now|click ?& ?collect|reserve/i (getByRole name and
  filter hasText): count, first text, isDisabled, boundingBox.
  If none is found, set buyButton: "not found" and skip the sticky check
- sticky check (only with a buy button): scroll 2000px with mouse.wheel, then
  is any matching button's boundingBox inside the viewport?
- express pay or finance: count of text /apple pay|google pay|paypal|klarna|clearpay|afterpay/i
- reviews: count of text /reviews?|ratings?/i; quantity selector present?
- screenshot "product.png" with the buy box in view: scroll the buy button
  into view first; with no buy button, scroll to the top of the page

LISTING <url>
- product links (a[href*="<product path fragment>"]) count
- quick add on cards: count of buttons with hasText /add to (basket|cart|bag)|quick (add|shop|view)/i,
  and separately the same match inside the first product card
- filter and sort controls: count of buttons/comboboxes named /filter|sort/i
- pagination: show more / load more button count; numbered page links count
- screenshot "listing.png" (top of grid)

SEARCH <url>  (same fields as LISTING, plus the search box value)

CART <url>
- empty-cart text; any delivery threshold or promo-code field visible
- screenshot "cart.png"

Return: { "<page>": { ...fields..., "screenshot": "<saved path>" }, ... }
```

## Reading the results (the validation itself)

- **Compare with the variant, not the control.** A test is killed when what
  its variation B would add is already on the page. When the check finds
  what the test would replace or change (control A), that confirms the
  test: a Show more button on search confirms "auto-load instead of Show
  more"; it doesn't kill it.
- **A missing element proves nothing by itself, and a 0 can be read too
  early.** A test that would *add* something the read counted as 0 goes
  into the preview-shot call with a `confirm` line, and is kept only if
  that recount is still 0 **and** its screenshot doesn't show the thing.
- **A missing element proves nothing by itself.** "Buy button not found",
  a count of 0 or an error means that check didn't work: the claim it
  would have backed stays "inferred from data" with its "Check on the site
  first" line, and the report never states it as seen ("no sticky bar"
  needs a buy button that was found and scrolled out of view).
- **What already exists** kills the candidate that would add it: quick add
  on cards, a sticky add-to-basket bar, a Show more vs infinite scroll
  choice already made, express pay, a delivery message in the buy box, a
  promo field. This is the main reason the check runs. The converse is not
  safe: a zero can be a selector miss, so a candidate that exists only
  because a count came back 0 keeps its "Check on the site first" line.
- **Defects** become "Fix first", not tests: a disabled add-to-basket on a
  top product, an error page, a banner with no decline that covers the
  fold.
- **Other testing tools** on the page kill nothing; they go on every test's
  "Already running" line and in the footer ("<tool> also runs on this
  site; the surface may already carry someone else's test").
- **Announcement vs page.** A delivery threshold stated two different ways
  on two surfaces is a "Fix first" defect.
- **Mobile.** Pages read with `mobileRendered: true` can back mobile claims.
  Otherwise anything that depends on the mobile layout (sticky bars on
  mobile, above-the-fold on a phone) stays "inferred from data" with its
  "Check on the site first" line, and the footer keeps "Mobile layout was
  not checked on the live site."
- **Blocked or failed.** If the subagent reports BOT_CHECK_DETECTED, a
  permission refusal or no result for a page, treat that surface as not
  checked: its claims stay inferred, and the data line says which pages
  were checked.

Write down every candidate the check killed, with the reason ("already
present: category cards show Add to basket"); they go in
`candidates.json` under `killed` and in one footer line of the report.

## Preview shots (second call, after synthesis)

Once the tests are chosen, send one more subagent call that takes the shot
each test's preview is drawn on (`references/output-format.md`,
"Previews"). Write the report while it runs; add the previews when its reply
lands. For each test, name the page, what must be in view, and the elements
whose boxes the mockup needs:

```
Preview shots for an A/B test report on <domain>. Same rules as before: read
only, no forms, no cart, decline consent banners, one webview_browser script
per shot, small JSON back.

For each item: page.goto the URL and wait for load; call
page.setViewportSize({width: 390, height: 844}) and record mobileRendered
(body boundingBox width 420 or less) — try this only for items marked PHONE;
scroll the "in view" element into view (scrollIntoViewIfNeeded) and wait for
it; then, with no scrolling in between, read boundingBox() of each named
element and take page.screenshot("<name>.png"). Return per item:
{ "shot": "<saved path>", "shotSize": page.viewportSize(), "mobileRendered":
true|false|null, "boxes": { "<element name>": {x,y,width,height} | null } }.
Boxes must be read right before the screenshot so they match it. Before
each screenshot, wait for the images in view to load (the first img in view:
waitFor visible) and close any popup or overlay that dims the page (a
newsletter or app prompt: its close button). If the shot would still be
washed out or blank, wait 2 seconds and take it once more; say so in the
item ("dimmed": true) if it still is.

For an item with a confirm line, right before the screenshot also count the
named element in the whole page and inside the in-view element, and return
them as "confirm": { "page": N, "inView": N }.

1. test-1 PHONE <url>  in view: the main buy button
   boxes: buyButton (main buy button), price (price near the title), title (h1)
2. test-2 <url>  in view: the product grid
   boxes: filterBar (the filter or sort controls above the grid), firstCard (first product card), grid (the grid)
3. test-3 PHONE <url>  in view: the first product card
   boxes: firstCard, grid
   confirm: buttons with hasText /add to (basket|cart|bag)|quick add/i (0 expected)
...

Return { "test-1": {...}, "test-2": {...} }.
```

Pick the "in view" element and boxes from what the variant changes: a
sticky bar needs the page scrolled **past** the buy box (scroll the buy
button into view, then mouse.wheel down one screen so it is out of view),
plus the price and button text read before scrolling, since the bar only
matters once the button is gone; pills
or a sort bar need the filter controls and the grid's first row; a strip
of categories needs the header and the first block under it; a quick add
needs a product card. Add a `confirm` line to every test whose variation
adds an element (quick add, a sticky bar, pills, a delivery line, a badge),
naming that element. A shot whose boxes come back `null` for the element
the test changes can't carry a mockup: leave that test's preview out.

**Before drawing any preview, open each preview shot and look at it** (read
the image file). If the shot, or the `confirm` recount, shows that the page
already has what variation B adds, the test is dropped: take it out of the
report, add "Dropped: <idea>, already there." to the footer and its reason
to `killed` in `candidates.json`, and promote the next candidate if one
qualifies. A "Proposed" mockup that would only outline something already
in "Today" is the sign of this mistake.
