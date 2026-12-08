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
