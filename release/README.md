# Releasing WowDict

WowDict ships as 11 projects on CurseForge (which also serves WowAce and the CurseForge app):

- [WowDict](https://www.curseforge.com/wow/addons/wowdict): the addon, the slang glossary and the WoW name index for every client language.
- **WowDict: Any → \<language\>** (10 projects): everything that translates *into* that language. Spanish covers both esES and esMX. Each requires WowDict, so the CurseForge app installs both.

`release/projects.json` lists the projects with their CurseForge IDs (and Wago IDs, once those exist). `tools/release_stage.py` assigns every built pack to exactly one project from its TOC (`X-WowDict-Pack`, `X-WowDict-Target`), and the release workflow packages each project with the BigWigs packager.

## Setup

Add repository secrets (Settings → Secrets and variables → Actions):
- `CF_API_KEY`: from [CurseForge API tokens](https://authors.curseforge.com/account/api-tokens).
- `WAGO_API_TOKEN` (optional): from your Wago developer settings, plus the `wago` IDs in `projects.json`.

## Releasing

Push a tag, e.g. `git tag v1.0.0 && git push origin v1.0.0`. The *Package* workflow:
- builds every pack and the font;
- commits each project into a throwaway git repository, because the packager only ships files git tracks and our data is generated;
- packages and uploads each project;
- attaches all 11 zips to the GitHub release.

Running the workflow by hand builds everything and keeps the zips as a workflow artifact, without uploading.

To check the split locally: `uv run tools/release_stage.py --out .stage` and look at `.stage/<slug>/.pkgmeta`.
