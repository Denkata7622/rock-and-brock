# Soundtracks

Drop your audio files here. The game loads them at runtime; no code changes are needed.

## Supported formats

**OGG, MP3, and WAV** are read directly by Godot. Use any of these extensions for the
files below.

**FLAC** is not decoded by Godot 4.7. Keep your `.flac` masters here and run:

```bash
python tools/convert_audio.py
```

That helper converts every `.flac` in this folder to `.ogg` (it requires ffmpeg; Windows:
`winget install ffmpeg`). The generated `.ogg` is what the game plays.

## Option A — adaptive stems (recommended)

Add four looping files with the **same length and tempo**. Any supported extension works:

- `stem_1.ogg` / `.mp3` / `.wav` — ambient, always audible
- `stem_2` — fades in at dial 4
- `stem_3` — fades in at dial 7
- `stem_4` — fades in at dial 10

They play together, so keep them in sync in your DAW. The game starts them when the player
presses **Play** (browsers require that first click).

## Option B — one track

If no stems are present, the game uses the first of these that exists:

- `main.*`
- `soundtrack.*`
- `music.*`

for example `main.mp3` or `main.ogg`.

## Notes

- OGG Vorbis is the safest export format for the web build and keeps the file size down.
- Do not rename the base names (`stem_1`, `main`, …); see `scripts/music.gd`.
- Music follows the Master volume in Settings.
