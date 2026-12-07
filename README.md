# Noibu for Google Antigravity

Ask Antigravity about your store using your Noibu data: what's broken and how to fix it, where shoppers drop off in checkout, which products and segments underperform, accessibility issues, and A/B test ideas. Answers come back as cards and reports in the conversation, with clickable follow-up questions.

**Status:** beta (1.0.0-beta.2), tested in the Antigravity app on macOS.

## Install

You need **Node.js 18 or newer** (the Noibu connection runs through it). Check with `node --version` in Terminal; if it's missing, install it from [nodejs.org](https://nodejs.org).

### Option 1: ask Antigravity (no Terminal)

Open a new conversation in Antigravity and paste:

```
Install the Antigravity plugin from https://github.com/Noibu/ai-plugin-antigravity: clone it into ~/.gemini/config/plugins/noibu (replace that folder if it exists). When it's done, tell me to start a new conversation and run /setup-noibu.
```

### Option 2: one command

If you have the Antigravity CLI (`agy`):

```bash
agy plugin install https://github.com/Noibu/ai-plugin-antigravity
```

Or with git only:

```bash
git clone --depth 1 https://github.com/Noibu/ai-plugin-antigravity ~/.gemini/config/plugins/noibu
```

### After installing: run `/setup-noibu` first

1. Start a **new conversation** (a conversation only sees plugins that were installed when it started). **Noibu** appears under **Customizations** (top left) > Plugins.
2. Type `/setup-noibu`. It walks you through signing in to Noibu with the account you use at console.noibu.com, picks your store, and checks that Noibu is receiving data from it.
3. When it says you're connected, try: `/store-pulse yourstore.com`

**To check the connection yourself:** open **Customizations** (top left) > **Noibu** > **MCP** tab. The **mcp** server should show a green dot and a tool count, like "59 tools enabled".

## Skills

| Skill | What it does |
| --- | --- |
| `/setup-noibu` | **Run this first.** Signs you in to Noibu, picks your store and checks data is flowing. |
| `/store-pulse` | Your store's last 24 hours at a glance, with follow-ups. Can be scheduled. |
| `/tech-diagnosis` | The errors and Core Web Vitals issues costing you shoppers, with the fix. |
| `/checkout-analysis` | Where shoppers drop off in checkout and why. |
| `/product-analysis` | Products, collections and types that underperform. |
| `/segment-analysis` | Channels, devices and countries that convert best and worst. |
| `/accessibility-audit` | A WCAG 2.1 AA audit of your top pages, run by Noibu. |
| `/ab-testing` | A/B test ideas from your data, checked on your live site, with previews. |
| `/build-business-context` | A context file about your business that makes every answer sharper. |

## Update

Run the same install command again (Option 1 replaces the folder; with git, run `git -C ~/.gemini/config/plugins/noibu pull`). Start a new conversation afterwards.

## Troubleshooting

- **Noibu tools don't load:** run `/setup-noibu` in a new conversation. If that doesn't connect, open **Customizations** (top left) > **Noibu** > **MCP** tab. If the **mcp** server has no green dot or tool count, restart it from its ⋮ menu. Check that `node --version` works in Terminal.
- **Sign-in window doesn't open:** restart the server as above; the sign-in starts again.
- **Two Noibu plugins:** remove any older copy (for example a test plugin) from `~/.gemini/config/plugins/`. Antigravity keeps only one plugin per name.

## Versions

Every update to this repo gets a new version number automatically, and [CHANGELOG.md](CHANGELOG.md) lists what changed. To get the latest, see **Update** above.

## License

MIT. See [LICENSE](LICENSE).

## Support

Contact your Noibu Solutions Engineer or Customer Success Manager.
