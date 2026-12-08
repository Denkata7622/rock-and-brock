"""One-off content pass: write the 17 in-game lore notes (Rock & Brock, final naming).

Notes are keyed by the note_id used in scenes/levels/level_XX.tscn. Re-running
just rewrites the same text.
"""

import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

NOTES = {
    "L01N1": (
        "The wall is tallied to the ceiling. The last row stops halfway and turns into a "
        "scribble, as if the arm gave out. Carved low, where a kneeling man's hand would "
        "rest: a woman with a bowl of soup."
    ),
    "L02N2": (
        "Scratched into the stone beside a hand-shaped burn: 'If the rock glows white, "
        "let go. It will not let go of you.'"
    ),
    "L03N3": (
        "A nameplate, polished by ten thousand thumbs: CELL 7,203 \u2014 OCCUPIED. The door "
        "hangs open. Inside there is nothing but a floor worn in a perfect circle and three "
        "pebbles in a row, each with the same chipped corner as the one in his pocket."
    ),
    "L03N4": (
        "A child's drawing of a sun, done in red chalk. Someone has since corrected it in "
        "grey: a lamp, not a sun. Beside it, the number 4, underlined twice."
    ),
    "L04N5": (
        "Requisition, Workshop, third bell: eleven cranks, one socket each. In the margin, "
        "in a foreman's hand: 'Masonry is cheap. Nothing above five. If it breaks, we "
        "deserved it.'"
    ),
    "L05N6": (
        "EMPLOYEE OF THE EON, says the poster. Under it, a warden's locker: a spare iron "
        "mask, a spoon filed to a point, a letter to a sister he stopped writing to. Down "
        "the corridor, a warden hesitates before the swing."
    ),
    "L06N7": (
        "The Pit repeats. A prisoner runs the same ten steps, dies in the same corner, and "
        "begins again. He does not look tired. He looks like he is being polite."
    ),
    "L07N8": (
        "Three corridors, tallied at the mouth. The first says PUSH. The second says DON'T. "
        "The third says nothing, and its tally ends in a spiral."
    ),
    "L07N9": (
        "Marginalia in the Archive's copy of the Works charter: 'The amplifier was never "
        "part of the punishment. It was the apology for it.'"
    ),
    "L07N10": (
        "A warning painted over three older warnings: 'Do not crank past ten. Past ten the "
        "room is not empty. It is only quiet.'"
    ),
    "L08N11": (
        "A letter never sent: 'I can hear the Furnace breathe at night. When it breathes "
        "out, the water in my cup leans towards the door.'"
    ),
    "L08N12": (
        "A floor plan of the Works, lifted from a warden's boot. One room is inked out, "
        "scratched out, and inked out again. The room after it is drawn as a stair."
    ),
    "L09N13": (
        "A brass key tag. The number has been scraped off. On the back, in a child's hand: "
        "'this one goes up'."
    ),
    "L10N14": (
        "Two words, four hundred times, gouged into the inside of the vault door: TURN IT. "
        "No two of them are the same handwriting."
    ),
    "L10N15": (
        "A confession, unsigned: 'I fed the machine. It only ever asked for eleven and I "
        "only ever gave it four. It died of patience.'"
    ),
    "L11N16": (
        "A note in a child's hand, pinned to the Gauntlet's last wall: 'The rock is warm. "
        "That means it is listening. Talk to it, but never about the top.'"
    ),
    "L12N17": (
        "The last page of Ixalune's ledger: 'Engine at eleven. Governor: none. Staff: gone. "
        "If you are reading this, the door behind you is locked and the one in front of you "
        "is open.'"
    ),
}


def main() -> None:
    for note_id, text in NOTES.items():
        path = os.path.join(ROOT, "lore", note_id + ".txt")
        if not os.path.exists(path):
            print("missing note file:", path)
            continue
        with open(path, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(text + "\n")
    print("wrote %d lore notes" % len(NOTES))


if __name__ == "__main__":
    main()
