# Agent Instructions

Read [`docs/development.md`](docs/development.md) before you change anything.
It describes the tooling, how to build and test, and the conventions for code,
commits, branches, and pull requests.

## Project Overview

YoMissingSkills is an addon for World of Warcraft: Forever (client 1.60.x,
Interface 16001). It adds the skills a character can still learn (weapon
skills, dual wield, armor, secondary skills, and riding) to the game's own
Skills page, and says who teaches each one, where, from what level, and for how
much. It is for players. Other addons read its data through the
`YoMissingSkills` global, described in [API](docs/api.md).

## File Structure

- `YoMissingSkills.toc`: the manifest: the title and notes in each language,
  the version, and the order the files load in.
- `Locales.lua`: every word the addon shows, in English and in each client
  language.
- `Data.lua`: the game's rules: who can learn what, from what level, for how
  much, and which trainer teaches it. Who the trainers are and where they stand
  come from QuestieDB at run time (see [Design Rules](docs/design-rules.md)).
- `Core.lua`: what the character is missing and who teaches it, with no frames.
  It defines the `YoMissingSkills` global.
- `SkillsFrame.lua`: the rows and the detail pane on the game's Skills page.
- `tests/run.lua`: the offline tests, with a stand-in for the game.
- `docs/`: the documents that the README lists.
- `.pkgmeta`: how the CurseForge packager builds the release zip.
- `.github/workflows/release.yml`: packages and uploads a release when a tag is
  pushed (see [Development](docs/development.md#releases)).

### What Not to Touch

- Do not edit vendored code, such as Git submodules and third-party
  directories. Change it upstream and update the pinned version instead.
- Do not copy code, art, or layouts from addons whose licenses forbid it, such
  as Daylight UI and DaylightMogul. Read other addons for facts only, and credit
  them in [Credits](docs/credits.md).
- Do not change what the `YoMissingSkills` global's functions take or return
  without updating [API](docs/api.md): other addons depend on them.

## Design Rules

The agreed design rules live in `docs/design-rules.md`. Follow them, and do not
change them without asking.

## Documentation

`README.md` is the entry point. Keep it brief so that readers see at a glance
what the project is for. Besides a short description, include only what helps
with that: the project's logo, badges such as the build status, and a
screenshot if the program has a graphical interface.

Put everything else in documents under `docs/`:

- `docs/development.md`: the development environment, how to build and test,
  and the conventions to follow.
- `docs/usage.md`: how to use the project.
- `docs/design-rules.md`: the agreed design rules.
- Any other subject gets a document of its own, such as `docs/wiring.md` or
  `docs/configuration.md`.

`README.md` is also the index of these documents. It holds a table with one row
per document, which links to the document and says in one line what it covers.
Update the table whenever a document is added, renamed, or removed.

End every document under `docs/` with a link back to the README:

```markdown
[Back to the README](../README.md)
```
