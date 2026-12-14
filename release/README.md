# Releasing WowDict

WowDict ships as 11 projects on CurseForge (which also serves WowAce and the CurseForge app) and, optionally, Wago:

- **WowDict**: the addon, the slang glossary and the WoW name index for every client language.
- **WowDict: Any → \<language\>** (10 projects): everything that translates *into* that language. This is the general dictionaries plus the WoW names in that language. Spanish covers both esES and esMX.

A player installs **WowDict** plus the project for the language they want to read. Each language project lists WowDict as a required dependency, so the CurseForge app installs it automatically.

`release/projects.json` is the list of projects. `tools/release_stage.py` assigns every built pack to exactly one project from its TOC (`X-WowDict-Pack`, `X-WowDict-Target`). The release workflow then packages each project with the BigWigs packager.

## One-time setup

1. **Create the projects.** Go to the [CurseForge author console](https://authors.curseforge.com/) → *Create Project* → *World of Warcraft* → *Addons*, and repeat for each entry in `projects.json`:
   - **Name / summary:** `name` and `summary` from `projects.json`.
   - **Slug:** `slug`. Language projects declare a dependency on `wowdict`; if that slug is taken and the main project gets another, change the main project's `slug` in `projects.json` to match.
   - **License:** WowDict: MIT. Language projects: *Creative Commons Attribution-ShareAlike 4.0*, because they contain Wiktionary, CC-CEDICT and HanDeDict data.
   - **Categories:** Tooltip, Miscellaneous (or Chat & Communication).
   - **Description:** WowDict: the English README. Language projects: the template below.
   - **Logo:** the same icon for all projects keeps them recognisable as one family.

   New projects are reviewed by CurseForge moderation before they become public; uploads work in the meantime.

2. **Record the project IDs.** Each project's *About Project* box shows its project ID. Put it in `curse` in `projects.json`. For [Wago](https://addons.wago.io/developers), create the same projects and put their IDs in `wago`. A project with an empty ID is still packaged and attached to the GitHub release, just not uploaded there.

3. **Add API tokens** as repository secrets (Settings → Secrets and variables → Actions):
   - `CF_API_KEY`: from [CurseForge API tokens](https://authors.curseforge.com/account/api-tokens).
   - `WAGO_API_TOKEN`: from your Wago developer settings.

## Releasing

Push a tag: `git tag v1.0.0 && git push origin v1.0.0`. The *Package* workflow:
- builds every pack and the font;
- stages each project in its own throwaway git repository (the packager only ships files git tracks, and our data is generated);
- runs the packager once per project;
- attaches all 11 zips to the GitHub release.

Running the workflow by hand (*Run workflow*) builds everything and keeps the zips as a workflow artifact without uploading anywhere.

To check the split locally: `uv run tools/release_stage.py --out .stage` and look at `.stage/<slug>/.pkgmeta`.

## Description template for language projects

Replace the language in the first line, and write that line in the project's language:

```markdown
**Translate World of Warcraft text from any client language into German.**

This is a dictionary pack for [WowDict](https://www.curseforge.com/wow/addons/wowdict): install WowDict too (the CurseForge app does it automatically), then choose Deutsch as the translation language in WowDict's settings.

Contains:
- Official German names of items, spells, NPCs, zones and factions (game data)
- General dictionaries into German: HanDeDict (Chinese → German) and Wiktionary (other languages → German)

Dictionary data: Wiktionary, CC-CEDICT and HanDeDict, CC BY-SA. WoW names: Blizzard Entertainment.
```
