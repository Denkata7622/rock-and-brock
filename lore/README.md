# Lore notes

Each file here is one collectible note. The filename is the note ID used by the level scene
(for example `L06N7.txt` is the note with `note_id = "L06N7"`).

- Edit the text in these files freely; the game loads them when the note is collected.
- Picking one up opens a full-page reading overlay and pauses the game. The Journal (`L`)
  lists collected notes as clickable cards that open the same overlay.
- Keep the filename unchanged, or update the matching `note_id` in the level scene.
- Blank lines and leading/trailing whitespace are trimmed.
- Missing files fall back to a blank-page placeholder.

Re-running `tools/generate_levels.py` creates missing note files but does **not** overwrite
files that already exist.
