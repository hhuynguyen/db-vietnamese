@CLAUDE.md

# Agent instructions

## Skills

Project skills live in `.agents/skills/<name>/SKILL.md` (the cross-agent location).
`.claude/skills/` holds directory junctions to the same folders, for Claude Code.

Before a task that matches a skill below, read that skill's `SKILL.md` and follow it.
Paths inside a skill (`scripts/`, `references/`, `data/`, `assets/`) are relative to that skill's folder.

| Skill | Use for |
|---|---|
| `design-taste-frontend` | Building, redesigning or polishing websites and landing pages so they do not look generic. Needs Node 22+ and Chrome/Edge. Source: github.com/Leonxlnx/taste-skill |
| `ui-ux-pro-max` | UI/UX decisions: styles, palettes, font pairings, UX guidelines, charts, stack-specific UI. Search tool: `python scripts/search.py "<query>" --domain <domain>`. Source: github.com/nextlevelbuilder/ui-ux-pro-max-skill |
| `design-system` | Design tokens, token validation, slide generation (from ui-ux-pro-max-skill) |
| `ui-styling` | Tailwind config and shadcn/ui components (from ui-ux-pro-max-skill) |
| `design` | Logo, icon and corporate identity work (from ui-ux-pro-max-skill) |
| `brand` | Brand colors, brand context, asset validation (from ui-ux-pro-max-skill) |
| `banner-design` | Banners and ad creatives (from ui-ux-pro-max-skill) |
| `slides` | Presentation decks (from ui-ux-pro-max-skill) |
| `aso-strategist` | App Store / Google Play listing optimization: keywords, title, screenshots, reviews, A/B tests, localization |

## Updating the downloaded skills

Re-clone the source repo and copy again:
- taste-skill: `skills/taste-skill/` -> `.agents/skills/design-taste-frontend/`
- ui-ux-pro-max-skill: `.claude/skills/*` -> `.agents/skills/*`

## Use Graphify before grep

This repository is indexed by Graphify: a code graph over its call, dependency, and test structure, exposed through a connected Graphify MCP server. Before reaching for grep or reading files, use the Graphify tools your MCP client lists (their exact names and descriptions are in the server's tool list) for what the graph knows and a text search does not:

- find where a symbol, function, or class is defined (instead of grepping for it)
- understand how something works, or where a behavior is handled
- find who calls a function, or what it calls
- see what a change affects (its blast radius) and which tests cover it
- map a file's dependencies and dependents

Fall back to grep or file reads only for what the graph does not model: literal string or comment matches, non-indexed files, or reading a file you have already located. If no Graphify tools are listed, check the MCP server connection.
<!-- graphify-rules-end -->
