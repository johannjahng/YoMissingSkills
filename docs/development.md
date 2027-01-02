# Development

## Tooling

- World of Warcraft: Forever, client 1.60.x (`## Interface: 16001`), to try
  the addon. The game runs Lua 5.1.
- [LuaJIT](https://luajit.org/) 2.1, or Lua 5.1, to run the tests.
- [uv](https://docs.astral.sh/uv/), to run rumdl.
- [QuestieDB](https://github.com/Questie/QuestieDB) in the game, for the
  trainers. Its API is documented in its `Types/` folder; the addon asks for
  contract 6 through `GetLibQuestieDB`.
- The game's own interface code, to read how the Skills page works: the
  `forever` branch of
  [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source/tree/forever),
  mainly `Interface/AddOns/Blizzard_UIPanels_Game/Camelot/SkillsFrame.lua` and
  `CharacterFrame.lua`.

To try a checkout in the game, link it into the game's addon folder with a
directory junction, then `/reload` in the game after each change:

```powershell
$addons = "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns"
New-Item -ItemType Junction -Path "$addons\YoMissingSkills" -Target "<checkout>"
```

## Build and Test Commands

| Task            | Command                     |
| --------------- | --------------------------- |
| Run the tests   | `luajit tests/run.lua`      |
| Format Markdown | `uvx rumdl@0.4.2 fmt .`     |
| Lint Markdown   | `uvx rumdl@0.4.2 check .`   |

The addon needs no build. The CurseForge packager zips it as `.pkgmeta`
describes, leaving out the files that only development needs.

## Testing Instructions

- `tests/run.lua` loads the addon's files in the order the `.toc` file lists
  them, against a stand-in for the game written after the game's
  `SkillsFrame.lua`: its list, its detail pane, `C_SkillInfo`, the spell and map
  APIs, and QuestieDB. It checks the rows, the pane, the waypoints, the
  API, and every language.
- Add a test with every change of behaviour. When the game's Skills page
  changes, change the stand-in to match it first.
- Check each thing once. Repeat a check for another class, race or language
  only when the addon does something different there.
- The tests do not replace the game. Before a release, try the Skills page with
  a few classes and levels, with and without QuestieDB, and with the detail
  pane open and closed.

## Security Considerations

- Taint: the game's interface code runs secure, and an addon's code taints what
  it touches. Change nothing of the game's: hook its functions afterwards
  (`hooksecurefunc`, `HookScript`, the ScrollBox's callbacks), and never
  replace its functions or scripts. Never call a protected function. After a
  change to the hooks, check in the game that clicking skills in combat brings
  no "Interface action blocked" message.
- Secret values: the game can return values that addons may not read. Pass a
  value from the game through `plain()` in `Core.lua` before comparing it or
  doing arithmetic with it.
- QuestieDB holds every NPC of the game. Read it only when a pane needs it, and
  each NPC only once. To go through all of its NPCs, read the stored rows with
  `GetRaw`, so as not to fill QuestieDB's cache with all of them.

## Code Style

- Do not add unnecessary comments; follow the Linux kernel's practice. Explain
  what a change does and why in the commit message, not in comments. Comment
  only where the code truly needs it, such as an odd-looking workaround that
  someone could break while refactoring without knowing why it is there.
- Indent with four spaces. Keep everything local or in the addon's private
  table; `YoMissingSkills` is the only global.
- Check that a game function exists before calling it
  (`type(C_Map.GetMapInfo) == "function"`). WoW: Forever's client differs from
  both Classic and the current game.
- Keep `Core.lua` free of frames, so that other addons can show its data their
  own way.

### Logging

Keep each log message short: a label, not a sentence.

- Start every message with a lowercase letter and do not end it with a period.
  Write `device not responding`, not `The device was not responding.`
- Exception: keep the original casing of a first word that is an acronym
  (`GPIO`, `UART`, `I2C`, `SPI`), an identifier, or a proper noun such as a
  brand name (`Linux`).

The addon keeps no log. Its chat messages are for players, so they are
sentences, written in `Locales.lua` like every other word it shows.

### Languages

- Write every word the addon shows in `Locales.lua`: English first, then each
  client language (`deDE`, `esES`, `esMX`, `frFR`, `itIT`, `koKR`, `ptBR`,
  `ruRU`, `zhTW`, `zhCN`). English is the fallback.
- Give every language every key, with the same placeholders in the same order
  as English. The tests check both.
- Give each language a `## Notes-<locale>` line in the `.toc` file, and a
  `## Title-<locale>` line where the name is translated.
- Take names from the game where it has them: maps (`C_Map.GetMapInfo`),
  classes (`UnitClass`), and skills (the spell's name). NPC names come from
  QuestieDB, in the client's language where it has one.

## Workflow

- Make changes only in a git worktree of your own, never in the main checkout.
  Several AI sessions may work in the same file system at once, and their edits
  to a shared checkout would collide. Create a worktree with
  `git worktree add .agents/worktrees/<branch> -b <branch> origin/main`, work
  and commit there, and remove it with `git worktree remove` once the branch is
  merged. The repository's `.gitignore` excludes `/.agents/worktrees/`, so
  worktrees never show up as untracked files; keep that entry.
- Never commit directly to the default branch; create a feature branch instead
  (see [Branches](#branches)).
- Run the tests before committing: `luajit tests/run.lua`.
- Run the formatters before committing: `uvx rumdl@0.4.2 fmt .` for
  Markdown, then `uvx rumdl@0.4.2 check .` for what it cannot fix itself.
  rumdl uses its default rules unless the repository root contains a
  configuration file (`.rumdl.toml`, `rumdl.toml`, or a `[tool.rumdl]` section
  in `pyproject.toml`); add one to customize the rules.
- rumdl is pinned to 0.4.2, its latest release when the project started. A new
  version can format the same files differently, so that an unpinned run would
  reformat files nobody changed. Bump the version only on purpose, in a commit
  of its own that also holds the reformatted files.
- Run formatters only over the files this repository owns, never over vendored
  code such as Git submodules or third-party directories. Exclude those paths
  in the formatter's configuration, such as `exclude` in `.rumdl.toml`, so
  that a plain run leaves them alone.

### Commits

- Write commit messages in the Conventional Commits format, using types such
  as `feat`, `fix`, `docs`, `chore`, and `refactor`. Other types are allowed
  when none of these fits. For guidance on writing good messages, see
  [Git commit message](https://github.com/joelparkerhenderson/git-commit-message)
  and [How to Write a Git Commit Message](https://cbea.ms/git-commit/).
- The first commit of the repository is an empty `chore: add placeholder`
  commit on the default branch. Keep it empty and never rewrite it. Every
  branch starts from it or from a later commit on the default branch.

### Branches

- Do not use a forward slash in a branch name; the slash already separates the
  remote name from the branch name, as in `origin/main`.
- Name feature branches `<type>-<description>`, where `<type>` is a
  Conventional Commits type, for example `docs-readme`.
- Prefix branches that are meant for pull requests with `pr-`, for example
  `pr-feat-flash-skip` or `pr-fix-crash-on-boot`. The prefix makes it easy to
  find and delete pull request branches that were left behind after merging.

### Pull Requests

- If the pull request belongs to a ticket in an issue tracker such as Jira,
  start the title with the ticket ID followed by a short summary, for example
  `FW-1000 Add WROVER support`, so that the tracker can link the pull request
  to the ticket. Separate multiple IDs with spaces, as in
  `FW-1000 FW-1001 Add WROVER support`, but a pull request that spans several
  tickets is usually a sign that it should be split; prefer one ticket per pull
  request.
- Pull request titles do not use the Conventional Commits format; the commit
  messages inside the pull request still do.
- Request reviews from the code owners listed in `CODEOWNERS`, excluding
  yourself if you are the author.

### Releases

- When a change alters what the CurseForge page says, update
  [CurseForge Listing](curseforge.md) in the same change, and paste its
  description into the project's settings on CurseForge after the release.
- The version is `## Version` in `YoMissingSkills.toc`, and nowhere else; the
  addon reads it from there at run time. To release, change it and commit that
  as `chore: release <version>`, as the last commit of its branch. Tag the
  release `v<version>`, such as `v0.3.0`.
- Make the tag with `git tag -a` (the packager reads annotated tags) and push
  it. That runs `.github/workflows/release.yml`: the
  [BigWigs packager](https://github.com/BigWigsMods/packager) builds the zip as
  `.pkgmeta` says, uploads it to the CurseForge project that
  `## X-Curse-Project-ID` in `YoMissingSkills.toc` names, and attaches it to a
  GitHub release of the tag. It needs the repository secret `CF_API_TOKEN`, a
  CurseForge API token. A tag with `alpha` or `beta` in it uploads an alpha or
  beta file. The packager writes the commits since the previous tag as the
  changelog; replace the GitHub release's notes with the ones below.
- Put the changelog in the release itself, such as a GitHub release, so that
  whoever downloads a version reads what changed in it on the same page.
- List the changes since the previous release, grouped by kind, such as
  Fixed, Added, Changed, and Documentation. Describe each change by what it
  means for the people who use the project, not by its commits, and link the
  pull request it came in.
- End the notes with a link that compares the previous release with this one,
  such as `https://github.com/<owner>/<repo>/compare/v1.0.1...v1.0.2`.
- Attach what the release ships, such as built programs, and say which
  systems each file is for. For this addon, that is the zip the CurseForge
  packager builds, for the WoW: Forever client.

[Back to the README](../README.md)
