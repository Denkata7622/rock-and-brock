# Soundtracks

Drop your audio files here. The game loads them at runtime; no code changes are needed.

## Option A — adaptive stems (recommended)

Add four looping OGG files with the **same length and tempo**:

- `stem_1.ogg` — ambient, always audible
- `stem_2.ogg` — fades in at dial 4
- `stem_3.ogg` — fades in at dial 7
- `stem_4.ogg` — fades in at dial 10

They play together, so keep them in sync in your DAW. The game starts them when the player
presses **Play** (browsers require that first click).

## Option B — one track

If no stems are present, the game falls back to a single looping `main.ogg`.

## Notes

- OGG Vorbis is the safest export format for the web build and keeps the file size down.
- Do not rename the files; the paths are in `scripts/music.gd`.
- Music follows the Master volume in Settings.
