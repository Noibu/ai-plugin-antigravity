<!-- overlay: vscode — no bundled pdf skill — hand off the HTML file saved in the workspace, not a rendered PDF -->

# Export the report

Build a clean document from the data already in context. The full analysis results are visible earlier in this conversation — use those numbers directly. Show every figure exactly as the board (or report) and answers did, with the same rounding, and use the same readable segment names. Do not call any Noibu tools. Do not re-query.

Leave out any measure that came back empty (no column of dashes, no note that it isn't populated or tracked).

Build the HTML as a clean document. No card chrome, no CSS variables, no dashboard layout. Use plain HTML elements with minimal inline styles.

**Structure** (in order):
1. `<h1>` — domain and date range (e.g. "Segment Analysis — example.com · May 17–Jun 16 2026")
2. **Overview section** — `<h2>Overview</h2>`, the key stats as a sentence, then the three dimension tables as plain `<table>` elements (Devices, Countries, Channels)
3. For each priority finding — `<h2>[Finding type] — [Segment name]</h2>` (e.g. "Campaign Drag — Facebook CPC"), then a short paragraph with the key number and why it matters

**CSS — minimal, no variables.** Keep the white page and dark text exactly as below, so the file reads the same in Antigravity's dark theme, a browser and print:
```html
<style>
  :root { color-scheme: light; }
  html, body { background: #ffffff !important; }
  body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; font-size: 14px; color: #111; padding: 32px; max-width: 800px; margin: 0 auto; }
  h1 { font-size: 20px; font-weight: 600; margin: 0 0 4px; }
  h2 { font-size: 15px; font-weight: 600; margin: 32px 0 8px; border-top: 1px solid #e0e0e0; padding-top: 20px; }
  p { line-height: 1.6; margin: 0 0 12px; color: #444; }
  table { width: 100%; border-collapse: collapse; font-size: 13px; margin-bottom: 16px; }
  th { text-align: left; font-size: 11px; text-transform: uppercase; letter-spacing: 0.05em; color: #666; border-bottom: 1px solid #e0e0e0; padding: 0 12px 6px 0; }
  td { padding: 7px 12px 7px 0; border-bottom: 0.5px solid #f0f0f0; }
  h2 + p { margin-top: 0; }
</style>
```

`page-break-inside: avoid` on each `<h2>` section.

**Handing off the finished document.** Write the finished HTML to the open workspace as `noibu/segment-analysis-[domain]-[date].html` (create the `noibu/` folder if needed) and state that path. If no folder is open, save it as a user-facing artifact in this conversation instead (the `generative_ui` file workflow) and say it's attached here. There's no PDF renderer on this host, so hand off the HTML file itself. Tell the user plainly it's HTML, not a PDF, and that they can open it in a browser and print to PDF (Ctrl/Cmd+P → Save as PDF) if they need that format. Don't claim a PDF was produced.
