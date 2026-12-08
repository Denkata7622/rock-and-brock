"""Build the revised Rock & Brock Lore Bible from the original draft.

Reads the draft DOCX (kept outside the repo), applies the locked naming
(Brock = the man, Rock = the boulder, Rock Jr. = the pebble, Lithos = the Titan),
rewrites the paragraphs that depended on the old names, and appends the new
dialogue / room-map / names sections.

    python tools/build_lore_bible.py "<path to the original .docx>"
"""

import os
import sys

from docx import Document
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)

from generate_levels import LEVELS, PA_LINES  # noqa: E402

DEFAULT_SRC = r"C:\Users\denis\Downloads\ROCK & BROCK Lore Bible.docx"
OUT = os.path.join(ROOT, "docs", "ROCK_AND_BROCK_Lore_Bible.docx")

TITLE_INDEX = 0          # "ROCK & BROCK: Lore Bible" keeps the old spelling on purpose
ROCK_JR_HEADING = 43     # "Rock Jr. ('Rock' for short)" -> Junior
NAME_INDEX = 31          # the protagonist's "Name." paragraph
STONE_NAME_INDEX = 39    # the boulder's "Name." paragraph
NOTE_AFTER_INDEX = 1     # the naming note goes right after the working-title line

NAME_TEXT = (
    "Name. Brock is what the ledger calls him, and after ten thousand years of wardens "
    "saying it, it is the only name he can still reach. He is not sure it was ever his. "
    "When he finally named the Stone he had one word left that meant anything, so he gave "
    "it away. The secret ending recovers the name he actually arrived with."
)

STONE_NAME_TEXT = (
    " Brock named him around the thousandth year, mostly to hear a voice, any voice. "
    "\u201cRock\u201d is what came out. He had one word left and he spent it on the Stone."
)

NAMING_NOTE = (
    "Naming, locked. The man is Brock. The boulder is Rock. The pebble is Rock Jr., called "
    "Junior. The title is the cast list: Rock & Brock. The Titan who was sentenced to be "
    "stone is Lithos."
)

ROCK_JR_HEADING_TEXT = "Rock Jr. (\u201cJunior\u201d for short)"

REWRITES = {NAME_INDEX: NAME_TEXT, 43: ROCK_JR_HEADING_TEXT}

# tiny wording repairs for phrases that read oddly after the rename
POST_FIXES = {
    "ends in scribbles.": "tally ends in scribbles.",
}

# rules that changed in the build and must not contradict the bible
RULE_REWRITES = {
    "Grab (hold Q)": (
        "Grab (hold Q) at any dial: dragging the Stone by hand is the Crank's free gear and "
        "costs nothing. Only a push is charged, and the Dial is what it charges for."
    ),
}

# paragraphs to flatten when a name is split across runs
FLATTEN = {NAME_INDEX}


def replace_in_paragraph(paragraph, old, new):
    for run in paragraph.runs:
        if old in run.text:
            run.text = run.text.replace(old, new)


def rewrite_paragraph(paragraph, text):
    """Keep the first run's formatting, replace the paragraph's wording."""
    runs = paragraph.runs
    if not runs:
        paragraph.add_run(text)
        return
    runs[0].text = text
    for extra in runs[1:]:
        extra.text = ""


def apply_naming(document):
    # "Brokos" -> "Lithos" first so the Brock pass cannot touch it.
    for paragraph in document.paragraphs:
        replace_in_paragraph(paragraph, "Brokos", "Lithos")
        replace_in_paragraph(paragraph, "Susipus", "[[MC]]")
    for index, paragraph in enumerate(document.paragraphs):
        if index in (TITLE_INDEX, ROCK_JR_HEADING):
            continue
        replace_in_paragraph(paragraph, "Brock", "Rock")
    for paragraph in document.paragraphs:
        replace_in_paragraph(paragraph, "[[MC]]", "Brock")

    for index, text in REWRITES.items():
        rewrite_paragraph(document.paragraphs[index], text)
    # the Stone's "Name." paragraph has a bold "Name." lead-in run: only rewrite the body
    document.paragraphs[STONE_NAME_INDEX].runs[1].text = STONE_NAME_TEXT

    # small wording repairs the bulk rename left behind
    for old, new in POST_FIXES.items():
        for paragraph in document.paragraphs:
            replace_in_paragraph(paragraph, old, new)

    for prefix, text in RULE_REWRITES.items():
        for paragraph in document.paragraphs:
            if not paragraph.text.startswith(prefix):
                continue
            runs = paragraph.runs
            if len(runs) >= 2:
                # the bold lead-in is the rule title; replace the wording after it
                runs[0].text = prefix
                runs[1].text = text[len(prefix):]
                for extra in runs[2:]:
                    extra.text = ""
            else:
                rewrite_paragraph(paragraph, text)


def add_naming_note(document):
    anchor = document.paragraphs[2]
    paragraph = anchor.insert_paragraph_before()
    run = paragraph.add_run(NAMING_NOTE)
    run.italic = True
    run.font.size = Pt(10)


def add_table(document, rows, widths=None):
    table = document.add_table(rows=len(rows), cols=len(rows[0]))
    try:
        table.style = "Table Grid"
    except KeyError:
        pass
    table.autofit = widths is None
    for r, row in enumerate(rows):
        for c, value in enumerate(row):
            cell = table.cell(r, c)
            cell.text = ""
            paragraph = cell.paragraphs[0]
            run = paragraph.add_run(str(value))
            run.font.size = Pt(9)
            run.bold = r == 0
    if widths:
        for index, width in enumerate(widths):
            table.columns[index].width = Inches(width)
        for row in table.rows:
            for cell, width in zip(row.cells, widths):
                cell.width = Inches(width)

    # a table that runs over a page break keeps its header row and never splits a row
    header_tr = table.rows[0]._tr
    tr_pr = header_tr.get_or_add_trPr()
    header_flag = OxmlElement("w:tblHeader")
    header_flag.set(qn("w:val"), "true")
    tr_pr.append(header_flag)
    for row in table.rows:
        row_props = row._tr.get_or_add_trPr()
        row_props.append(OxmlElement("w:cantSplit"))
    return table


def add_spacer(document):
    document.add_paragraph()


def note_ids():
    """note_id -> level file, in the order the generator assigns them."""
    index = 1
    mapping = {}
    for level in LEVELS:
        for ob in level["objects"]:
            if ob["t"] == "note":
                mapping[f"L{level['file']}N{index}"] = level["file"]
                index += 1
    return mapping


CHAPTERS = {
    "01": "1, The Cell",
    "02": "1, The Cell",
    "03": "2, The Long Row",
    "04": "3, The Quarry of Echoes",
    "05": "4, The Guard Post",
    "06": "3, The Quarry of Echoes",
    "07": "4/5, below the Archive",
    "08": "5, The Archive of Weights",
    "09": "6, threshold of the Choir",
    "10": "5, the Archive strongroom",
    "11": "6, The Choir Hall",
    "12": "6, THE FURNACE",
}


def add_names_section(document):
    document.add_paragraph("11. Names, and why", style="Heading 2")
    document.add_paragraph(
        "The title is the cast list. Rock is the boulder, Brock is the man, and the game is "
        "the two of them plus Rock Jr. The wardens never say either name; the only "
        "characters who use them are Brock and the subtitles."
    )
    add_spacer(document)
    add_table(document, [
        ("Role", "Name", "Rules", "Also called"),
        ("Player character", "Brock", "The man from the Hill, quarry foreman in life. Name on the ledger.",
         "Stone Operator (the gods' PA)"),
        ("The boulder", "Rock", "Never speaks. Rumbles, heats, sulks, refuses delivery.",
         "The Stone (formal), the boulder"),
        ("The pebble", "Rock Jr.", "Clicks only, subtitled. Crack since The Flick.",
         "Junior, the pebble"),
        ("The Titan inside the Stone", "Lithos", "The first prisoner, sentenced to be stone.",
         "The Unmoved (murals only)"),
    ], widths=(1.4, 0.9, 2.7, 1.5))
    closing = document.add_paragraph(
        "Do not let the names collide: Rock is a thing, Brock is a person. If a line could be "
        "read either way, cut it. Brock says \u201cRock\u201d out loud exactly once in the game, "
        "in the final cutscene, and never when it is funny."
    )
    closing.runs[0].italic = True


def add_room_map(document):
    document.add_paragraph("12. Rooms as built", style="Heading 2")
    document.add_paragraph(
        "The bible is written as seven chapters. The jam build ships twelve rooms; the map "
        "below keeps the two documents honest about each other. Chapter 7 (the Gallery, "
        "Aevum) is designed but not built yet."
    )
    note_map = note_ids()
    chapter_of = {}
    for note_id, level_file in note_map.items():
        chapter_of.setdefault(level_file, []).append(note_id)

    rows = [("Level", "Room title", "Bible chapter", "Dial cap", "Notes")]
    for level in LEVELS:
        rows.append((
            f"level_{level['file']}",
            level["title"],
            CHAPTERS[level["file"]],
            level["max_dial"],
            ", ".join(chapter_of.get(level["file"], [])),
        ))
    add_table(document, rows, widths=(0.95, 1.15, 1.5, 0.6, 1.3))
    add_spacer(document)


def add_dialogue_section(document):
    document.add_paragraph("13. Dialogue", style="Heading 2")
    document.add_paragraph(
        "Four rules cover everything spoken in the game. The gods talk through the Works PA "
        "and never listen. Brock talks in five words or fewer. Rock Jr. clicks and the "
        "subtitles translate. Rock does not talk at all, which is the whole point."
    )

    document.add_paragraph("The PA on entering each room", style="Heading 3")
    document.add_paragraph(
        "These lines are in the level scenes already, as pa_speaker and pa_line. They show "
        "as a subtitle for a few seconds when the room opens, and they are the only place "
        "the gods address Brock directly."
    )
    rows = [("Room", "Speaker", "Line")]
    for level in LEVELS:
        speaker, line = PA_LINES.get(level["file"], ("", ""))
        rows.append((level["title"], speaker, line))
    add_table(document, rows, widths=(1.25, 0.9, 4.35))
    include_room_source = document.add_paragraph(
        "Source of truth for these lines: PA_LINES in tools/generate_levels.py. Each level "
        "scene carries them as pa_speaker and pa_line."
    )
    include_room_source.runs[0].italic = True
    add_spacer(document)

    document.add_paragraph("Rock Jr., subtitle key", style="Heading 3")
    add_table(document, [
        ("Clicks", "Means", "When it is used"),
        ("tk-tk", "yes / here / look down", "agreeing, pointing out a hint"),
        ("tk-tk-tk", "no / stop / behind you", "refusing, warning"),
        ("tk\u2019 \u2014 tk-tk-tk!", "hot, let go, it will not let go of you", "the Dial is too high"),
        ("tk-tk-tk-tk-tk (rattle)", "run, now", "a boss, a furnace pipe, a Hound charge"),
        ("one slow click, twice", "he is listening / it is all right", "stills, unspoken forgiveness"),
        ("tk-tk. tk-tk-tk. get up.", "restart", "after every death"),
    ])
    add_spacer(document)

    document.add_paragraph("Boss barks", style="Heading 3")
    add_table(document, [
        ("Who", "When", "Line"),
        ("Ixalune / THE FURNACE", "phase 1", "Please do not strike the housing. The housing is the mountain."),
        ("Ixalune / THE FURNACE", "phase 2", "You are overheating. This is a feature."),
        ("Ixalune / THE FURNACE", "phase 3", "I am the apology. Turn me up."),
        ("Ixalune / THE FURNACE", "death", "Thank you for your visit. Mind the heat."),
        ("Aevum", "phase 1", "I have not moved in ten thousand years. Do you know why? Nothing has ever asked me to."),
        ("Aevum", "every reset to 4", "There. Four. As it was."),
        ("Aevum", "final phase", "You are asking."),
        ("Veyra (PA)", "any unauthorised room", "Attention, Stone Operator. You are in an unauthorised room. Please remain calm. This will not help."),
        ("Orsk", "the Guard Room", "You have mud on the carpet."),
    ])
    add_spacer(document)

    document.add_paragraph("Lines kept for later", style="Heading 3")
    for line in [
        "Veyra (PA), the Board: \u201cYour odds have changed. Your sentence has not.\u201d",
        "Veyra (PA), the Archive: \u201cRecords of your crime are available on request. Requests are not.\u201d",
        "Orsk, the Archive murals: \u201cYou were not the first to look at that wall.\u201d",
        "Aevum, as the Governor snaps: \u201cOh. So it does.\u201d",
        "Rock, in the final cutscene, one long low note \u2014 the first sound he has ever made on purpose.",
    ]:
        document.add_paragraph("\u2014 " + line)


def main() -> None:
    src = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_SRC
    document = Document(src)

    apply_naming(document)
    add_naming_note(document)

    add_spacer(document)
    add_names_section(document)
    add_spacer(document)
    add_room_map(document)
    add_dialogue_section(document)

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    document.save(OUT)
    print("saved", OUT)


if __name__ == "__main__":
    main()
