# Noibu for Google Antigravity

Ask Antigravity about your store using your Noibu data: what's broken and how to fix it, where shoppers drop off in checkout, which products and segments underperform, accessibility issues, and A/B test ideas. Answers come back as cards and reports in the conversation, with clickable follow-up questions.

**Status:** beta (1.0.0-beta.1), tested in the Antigravity app on macOS.

## Install

You need **Node.js 18 or newer** (the Noibu connection runs through it). Check with `node --version` in Terminal; if it's missing, install it from [nodejs.org](https://nodejs.org).

### Option 1: ask Antigravity (no Terminal)

Open a new conversation in Antigravity and paste:

```
Install the Antigravity plugin from https://github.com/gl8-noibu/ai-plugin-antigravity: clone it into ~/.gemini/config/plugins/noibu (replace that folder if it exists), then tell me when it's done.
```

### Option 2: one command

If you have the Antigravity CLI (`agy`):

```bash
agy plugin install https://github.com/gl8-noibu/ai-plugin-antigravity
```

Or with git only:

```bash
git clone --depth 1 https://github.com/gl8-noibu/ai-plugin-antigravity ~/.gemini/config/plugins/noibu
```

### After installing

1. Start a new conversation. **Noibu** appears under Customizations > Plugins.
2. The first time a Noibu skill runs, your browser opens to sign in to Noibu. Sign in with the account you use at console.noibu.com.
3. Try: `/store-pulse yourstore.com`

## Skills

| Skill | What it does |
| --- | --- |
| `/store-pulse` | Your store's last 24 hours at a glance, with follow-ups. Can be scheduled. |
| `/tech-diagnosis` | The errors and Core Web Vitals issues costing you shoppers, with the fix. |
| `/checkout-analysis` | Where shoppers drop off in checkout and why. |
| `/product-analysis` | Products, collections and types that underperform. |
| `/segment-analysis` | Channels, devices and countries that convert best and worst. |
| `/accessibility-audit` | A WCAG 2.1 AA audit of your top pages, run by Noibu. |
| `/ab-test-opportunity-finder` | A/B test ideas from your data, checked on your live site, with previews. |
| `/build-business-context` | A context file about your business that makes every answer sharper. |

## Update

Run the same install command again (Option 1 replaces the folder; with git, run `git -C ~/.gemini/config/plugins/noibu pull`). Start a new conversation afterwards.

## Troubleshooting

- **Noibu tools don't load:** open Customizations > Plugins > Noibu > MCP and restart the server (⋮ on its row). Check that `node --version` works in Terminal.
- **Sign-in window doesn't open:** restart the server as above; the sign-in starts again.
- **Two Noibu plugins:** remove any older copy (for example a test plugin) from `~/.gemini/config/plugins/`. Antigravity keeps only one plugin per name.

## License

MIT. See [LICENSE](LICENSE).

## Support

Contact your Noibu Solutions Engineer or Customer Success Manager.
