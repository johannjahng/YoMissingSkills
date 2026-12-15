# API

Other addons, such as a compatibility addon for a replacement interface, read
YoMissingSkills through the `YoMissingSkills` global. List YoMissingSkills in
their `.toc` file's `## Dependencies` or `## OptionalDeps` so that it loads
first.

## Fields

| Field     | What it holds                                                                          |
| --------- | -------------------------------------------------------------------------------------- |
| `version` | The addon's version, from its `.toc` file.                                             |
| `GROUPS`  | The groups the addon fills, in the order the game lists them (see below).              |
| `L`       | The addon's words in the client's language, such as `L.SECONDARY_HEAD` and `L.COST`.   |

Each group in `GROUPS` is a table:

- `key`: `"secondary"`, `"weapons"`, or `"armor"`.
- `category`: the game's skill line category, which is the `skillID` of the
  group's header in `C_SkillInfo.GetSkillLineInfo`.
- `lines`: a set of skill line IDs that only that group holds, to find a group
  whose header reads otherwise.

## Functions

### `GetMissing(group)`

Returns a list of entries, one for each skill of the group that the character
can learn but has not, in the order the addon lists them. Each entry is a table:

- `key`: a stable name, such as `"axe1"`, `"dualwield"`, `"plate"`, `"fishing"`,
  or `"riding"`.
- `group`: the group's key.
- `kind`: who teaches it: `"master"` (weapon masters), `"class"` (the class
  trainer), `"trainer"` (that skill's trainers), or `"riding"`.
- `name`: its name in the client's language.
- `level`: the level it can be learned from, or `nil` for any level.
- `cost`: its base price in copper, or `nil` if unknown.

### `GetStatus(entry)`

Returns three values:

1. `"ready"` (learnable now), `"level"` (needs a higher level), or `"open"` (no
   level to reach).
2. A word or two for a list, such as "Learnable" or "Level 20".
3. A sentence for a detail pane.

### `GetTeachers(entry)`

Returns a table:

- `heading`: what to call the teachers, such as "Weapon masters".
- `cost`: the base price in copper, or `nil`.
- `places`: the trainers to visit, nearest first where the addon knows the
  distance. Each has `name`, `map` (a `uiMapID`), `x` and `y` (percent of the
  map), and, where they apply, `side` (the faction, for a player of neither
  side) and `tag` (such as "your race").
- `notes`: sentences to show under the places.
- `total`: how many trainers QuestieDB knows of, for secondary skills.

The trainers come from QuestieDB. Without it, `places` is empty and a note
says so. The first call for a secondary skill looks through QuestieDB's NPCs
once, which takes a moment.

### `MapName(map, fallback)`

Returns the map's name in the client's language, or `fallback`.

### `Money(copper)`

Returns the amount as the game writes money, with coin icons.

### `Mark(place)`

Sets a waypoint to one of `GetTeachers`' places, through TomTom when it is
installed or the game's map pin otherwise, and says so in the chat. Returns
whether it worked.

## Example

```lua
local Yo = YoMissingSkills
for _, group in ipairs(Yo.GROUPS) do
    for _, entry in ipairs(Yo.GetMissing(group.key)) do
        local status, short = Yo.GetStatus(entry)
        print(group.key, entry.name, short)
    end
end
```

[Back to the README](../README.md)
