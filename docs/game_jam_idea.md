# Rock & Brock — the full game-jam idea

> **Design-history note:** this documents the original pitch. The current build has replaced
> crank charges with the hold-F power-dial wheel and a stamina economy; see `README.md` for
> the live controls.

**Extracted from:** `slackdump.sqlite` — channel **#hack-a-club** (`C0CKNAD4PSQ`)
**Period covered:** 20 Nov 2026 – 2 Dec 2026
**Volume:** 430 message rows / 421 unique messages, 3 participants
**Attachments:** 26 files are downloaded in `__uploads/` — all the music references, the PSX pack, and the art/palette images

---

## At a glance

- **Final concept:** a 3D room-clearing puzzle-action game where you always bring a person-sized boulder with you — *Portal*-style rooms crossed with a dungeon crawler.
- **Boulder movement:** tile-based, so you can read exactly where it will go from the side you push. The player was meant to move freely, not on the grid.
- **Core promises:** the boulder is a shield, a weapon, a key, a platform, and the solution to every room. Levels were supposed to be impossible without it.
- **Jam:** **Harvest** — a two-week online game jam for teenagers (13–18), hosted by Hack Club with AMD; submissions ran 22 Nov – 5 Dec 2026. The theme named in Slack is **“Bounce Back.”** The team never resolved how the game fits it.
- **Fate:** idea locked on 23 Nov; the repo was never shared; the project was abandoned on 1 Dec with three days left.

---

## 1. Team and roles (agreed 21 Nov)

| Person | Responsibility |
|---|---|
| **Denislav Tsenov** | Music, grid logic, story with Haida; offered to help with backend too. Knew some Unity, was learning Godot/GDScript. |
| **Haida Kashif** | Art, UI, animation, story. Main menu was her first task. Chose illustration over pixel art. |
| **Qazi Azan Khan** | Godot/GDScript, scenes, player movement, scripts, world, and the repo. |

The split was proposed by Denislav and accepted the same day: Haida on art/UI, Qazi on backend/world, Denislav on music plus story with Haida and backend help.

---

## 2. How they got to the boulder

Four ideas were seriously discussed before the boulder won:

1. **Goat Simulator × GTA** (Qazi) — a small sandbox, a gun that bounces people and cars, and overpowered cops with dumb weapons once you cause enough chaos.
2. **Corporate villain manager** (Denislav) — 2D; you run a morally unethical company, cut costs illegally, fire employees who try to expose you, and keep a publicity bar low enough to avoid prison.
3. **Four teenagers / drama-society murder mystery** (Haida) — a multiplayer psychological thriller, first pitched as “Goat Simulator × Daredevil × The Lighthouse,” then developed in a 20-reply thread (details in §6).
4. **Click-to-move puzzle detective/horror** (Haida) — inspired by *Funerama*; simpler and 2D, but it would sacrifice multiplayer.

By 23 Nov the team still had not chosen. Denislav then pitched the boulder game at **09:05**, and by **10:31** it was final:

> “So finalized: we are making the boulder game!”

### The original pitch, verbatim (23 Nov, 09:05)

> Basically its a 3D room clearing game like portal + some enemies (like a dungeon sim) where you have a boulder and you always carry it with you (it's like as big as you). You can use it as shield by going around it and you can move it to smash enemies. The game will have like tiles instead of real physics so its easier to move the boulder and so you know where it will go based on where you push it from. You will also use it for some puzzles and secrets and use it to get to higher places and trigger like some lever that opens a door big enough so that the boulder can come through. The levels will be made impossible to complete without taking the boulder with you and we can (optionally) try add these pixelated 3D graphics. We will also add some upgrades along the way like a remote that can move it 1 tile of your choice and has a cooldown of like 5-10 seconds. You could also add some booster to one of the sides which you can use to remotely push the rock to an enemy and kill it (so you need a strat).

---

## 3. The final idea, broken down

### 3.1 Core fantasy

The game is set in an underworld medieval prison, and the boulder is both your burden and your only tool. Every room is a self-contained level with a checkpoint. The room is designed so that the boulder is mandatory: without it you cannot open the route or reach the exit.

### 3.2 Boulder rules

- It is always with you and is roughly the player's size.
- **Shield:** you position yourself around it so enemies hit the rock instead of you.
- **Weapon:** push it into enemies to smash them.
- **Grid, not physics:** the boulder snaps to tiles; the player was intended to move freely. This makes the boulder's destination readable from the push direction.
- **Puzzle tool:** it triggers levers, opens doors that are only wide enough for the boulder, and acts as a step to reach higher places.
- **Secrets:** some optional routes are boulder-only.
- **Level gating:** the room should be impossible to finish if the boulder is left behind.

### 3.3 Planned upgrades

- **Remote** — moves the boulder one tile of your choice, with a 5–10 second cooldown.
- **Side booster** — a one-side attachment that remotely launches the boulder into an enemy, killing it. This was meant to force positioning strategy rather than letting the player spam the remote.

### 3.4 Structure and mechanics

- Separate rooms, each one a level, each with a checkpoint.
- Levers and switches were explicitly assigned as a mechanics task for Qazi.
- Doors were to be sized around the boulder, not just the player.

### 3.5 Controls (proposed, never settled)

- The boulder moves one tile at a time, either by pushing into it or pressing **E**.
- Denislav wanted the **player** to move freely, not be locked to the tile grid.
- Qazi asked how the boulder follows the player. The question was never properly answered; Denislav only restated the one-tile grid movement.

### 3.6 Setting and story

- Setting: **an underworld medieval prison** (chosen over an undersea prison because underwater assets and gameplay would be harder).
- Denislav's first framing tied the prisoner to **Sisyphus**: a man who escaped and returned for revenge against the gods.
- Haida asked to cut the gods and ancient mythology. Denislav agreed, but no replacement lore was written.
- Visual motifs:
  - an opened prison cell, or a large hole in the wall with metal bars;
  - a window on the side with a red sun-like object;
  - Haida planned two background concepts — one from inside the cell, one from outside.

### 3.7 Art direction

- **Illustration, not pixel art.** Haida chose this partly because “for Bounce Back everyone's gonna do pixelart,” so illustration would stand out.
- Blocky, big defined shapes; cited **Arcane** and **The Arcana** backgrounds as tone references. The posted *Vesuvia* image is the specific Arcana-style target; *Count Lucio* was sent as a character/art touchstone.
- Palette: vibrant, not pastel; several colours rather than one hue; **purple as the accent**. The actual references were a purple ColorHunt palette and the **Dark Faerie Bargain** palette (faerie-fruit orange, opal purple, blood-bargain red, thorn-crown near-black).
- For the prison exterior, Haida sent a dark-cavern image with a glowing red eclipse/sun and a distant throne, and said it needed “the sun and some scary looking building which would be the cell”; Denislav called it “kinda 80% there.”
- A pixelated-3D look was optional; Denislav had the **PSX Mega Pack v3.2.1** asset pack and offered it.
- First deliverable: the main menu. Then at least one background (two concepts were planned, inside and outside the cell), followed by the rest of the art in the same style. Haida said she could animate in 2D or 3D.

### 3.8 Music direction

- Denislav's overall mood: **chill and mysterious**, with fast metal/techno passages at times.
- Haida asked for **soft piano and slow pieces**, and sent a slow *Miraculous Ladybug* cover as a tone reference.
- Denislav sent three demos — *Grieve Mid-Fight*, *War G-Cry*, *Strangler Shredded*, plus a no-bass-echo mix — and a set of older references: *Lipper v2*, *Gang Conflicts*, *Liable for Treason*, *Jango on The Spacerig v2*, *By The Ways*, *Saint Stress*, *Dandelion Fields*, *Techno – Wet Bass*.
- Haida liked *Jango on The Spacerig* and *Lipper* best.

### 3.9 The jam theme: “Bounce Back” (unresolved)

This was the biggest open design question. The ideas floated were:

- the character sometimes bounces on the rock;
- a charged special move that lets you bounce away from trouble (Haida suggested earning enough power first);
- lore about an uprising followed by a Sisyphus-style punishment.

Denislav was unsure (“Idk about the theme”), and no final mechanic or story beat tied the game to “Bounce Back.”

### 3.10 Scope

- Two-week jam.
- Rooms as levels, each with a checkpoint.
- Upgrades were planned additions along the way, not part of the core loop.
- No final room list, enemy roster, or room count was agreed in Slack.

---

## 4. Open threads when the project stopped

1. **Boulder follow** — how does it actually stay with a free-moving player? Qazi asked; never answered.
2. **Grid vs. free movement** — player free, boulder on tiles; the transition between the two was never specified.
3. **E key vs. push-only** — both were proposed; no decision.
4. **Theme fit** — “Bounce Back” had no committed mechanic.
5. **Lore after cutting the gods** — the Sisyphus revenge story was dropped, and nothing replaced it.
6. **Room design** — none were laid out in the channel.
7. **Repo** — Qazi said he would make one; the link was never posted.

---

## 5. What happened (postmortem)

- **20–22 Nov:** team forms; four ideas debated; Qazi and Haida lean multiplayer; Denislav pushes for something finishable in two weeks.
- **23 Nov:** boulder pitch at 09:05; locked at 10:31. Denislav starts music the same day; Qazi starts on scenes and player movement.
- **24–25 Nov:** Haida asks for work, starts the main menu; palette and setting are decided.
- **26 Nov:** Qazi asks how the boulder follows the player; Denislav explains the grid movement and asks for the repo; Qazi goes quiet.
- **27 Nov:** Denislav asks for updates. No reply.
- **1 Dec:** Haida asks whether the project is still happening. Denislav:

> “I think we should give up”
>
> “We have 3 days and haven't probably even started yet”
>
> “For the last 2 days I've slept 30 hours or something”

- Haida says she will still participate: “better something then nothing at all,” and “next one's a must.”
- The failure point was not the idea. It was that the core loop and the shared repo never existed in the first two or three days.

---

## 6. Dropped ideas in detail

### Goat Simulator × GTA (Qazi)

Small open sandbox; the player has a gun that bounces people and cars; chaos draws in overpowered cops with deliberately dumb weapons. Dropped because the open world was too much for two weeks and the tone was too silly for the story-first direction.

### Corporate villain manager (Denislav)

2D. You play a morally unethical corporation manager who cuts costs illegally and boosts profits. Good employees try to catch you and photograph you; you try to fire them. A **publicity bar** must stay low or you go to prison. Win by hitting a milestone or finishing all quests. Dropped as too large and too story-heavy.

### Four teenagers / drama-society murder mystery (Haida)

Multiplayer psychological thriller. Four teenagers are cast in a school play; the lead is supposed to fall at a gunshot, does, and is found dead afterwards. Each player is secretly a killer and must kill the others to save themselves — without the player being told they are the killer.

Thread additions:

- The victim could return as a **ghost** who helps with puzzles, can be seen by other players for a few seconds to guide them, with a 30–60 second cooldown.
- Roles: **1 killer, 2 neutral, 1 ghost**; scale to about 8 players with one killer per 3–4 players.
- Single-player option: you are the killer, the neutrals and ghost are NPCs, or the ghost is cut.
- Haida's revised plot: the victim **stages their own death**. All three others tried to kill them, so each thinks they are the killer. The victim finds out as they snitch on each other. Whoever saves themselves without leaving a trace wins.
- Set in a school, max 8 players, with a written opening and a choice of how to kill “D” and whom to sabotage.

Qazi called it “kind of Among Us but with a better plot,” but also “kind of hard to pull off.” Dropped for technical risk.

### Click-to-move puzzle detective/horror (Haida)

Inspired by *Funerama* (`thibault-rivera.itch.io/funerama`). Easier to build and 2D, but would sacrifice multiplayer. Denislav listed it as one of his two final options; the boulder won.

---

## 7. Later evolution (outside Slack): the 2D “Cranked to 11” version

This is **not** in the Slack export. It comes from the later conversation and is the design the current `rock&brock` repo implements. It exists because the boulder pitch had no strong hook beyond “carry a boulder,” and the later jam's theme — **“Cranked to 11”** — supplied one.

**Hook:** the boulder has a power dial from **1 to 11**. Cranking it changes the physics. Some rooms need a low setting; some need 11. Cranking is both the solution and the way you wreck the room.

**Perspective:** top-down 2D, Godot TileMap. The player moves freely; the boulder snaps to the grid.

| Dial | Behaviour |
|---|---|
| **1–2** | Push one tile at a time. Works as a shield. |
| **3–4** | Slides until it hits something. |
| **5–6** | Smashes cracked walls and weak enemies. |
| **7–8** | Ricochets off walls; bank shots become a puzzle tool. |
| **9–10** | Shockwave on impact: stuns/kills nearby enemies and flips switches. |
| **11** | Unstoppable. Destroys everything in its path, including bridges and levers you may still need. |

**Rules**

- Each room has a crank limit, so you choose where to spend it.
- Going down the dial is free; going up costs a crank charge picked up in the room.
- The final room needs 11, but the route to the exit has to survive it.

**Story:** the same underworld prison, but the boulder is the punishment and someone has bolted an amplifier-style crank to it. You turn the torture device into a weapon. “Escape by turning it up.” No mythology.

**Music:** adaptive layers that stack with the dial — ambient pad at 1, drums around 5, distorted bass/metal at 9–11. Roughly four stems of one track.

**Art:** keep Haida's illustrated style. Needs a background, tileset, boulder with dial states, player, 2–3 enemy types, and menu. Cut animation to idle/walk plus a boulder glow per tier.

**Scope cut:** 6–8 rooms, 3 enemy types, the dial tiers, one boss-style final room. Cut the remote, boosters, and multiplayer.

---

## 8. Source notes

- The export contains **one channel**, `#hack-a-club`, and three users: Denislav Tsenov (`U0BKLQJRSHW`), Haida Kashif (`U0CFJFQ123W`), and Qazi Azan Khan (`U0CFQ1SBLV9`).
- The jam-page screenshot Haida posted on 22 Nov identifies the event as **Harvest** (Hack Club + AMD, 22 Nov – 5 Dec 2026), which matches the “three days left” message on 1 Dec.
- 430 `MESSAGE` rows collapse to **421 unique messages** (overlapping chunks); the transcript used for this document was ordered by Slack timestamp and de-duplicated by `(ts, user, text)`.
- All 26 attachments are present under `__uploads/`; the binary files are not inside the `.sqlite` file itself. They include the PSX pack, the three FLAC demos plus the no-bass-echo mix, the WAV references, several palette/reference images, and the *Vesuvia*, *Count Lucio*, and *The Arcana* art references.
- Quotes above are verbatim from the dump, with spelling left as written.
