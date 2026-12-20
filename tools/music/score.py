"""Beeautiful score. Each row is a chord and four beats of sixteenth notes.

'-' holds the previous note, '.' is a rest. Each section has eight bars.
The first note of a chord is the bass; the other four form its voicing.
"""

from dataclasses import dataclass


CHORDS = {
    "D":   "D2 A3 D4 F#4 A4",    "D7":  "D2 A3 C4 F#4 A4",
    "Dm":  "D2 A3 C4 F4 A4",     "C":   "C2 G3 C4 E4 G4",
    "C#7": "C#2 G#3 B3 C#4 F4",  "C#m": "C#2 G#3 B3 C#4 E4",
    "B":   "B1 F#3 B3 D#4 F#4",  "B7":  "B1 A3 B3 D#4 F#4",
    "Bm":  "B1 A3 B3 D4 F#4",    "A":   "A1 A3 C#4 E4 A4",
    "A7":  "A1 G3 A3 C#4 E4",    "Am":  "A1 G3 C4 E4 A4",
    "G":   "G1 G3 B3 D4 A4",     "G#m": "G#1 G#3 B3 D#4 F#4",
    "F#m": "F#1 F#3 A3 C#4 E4",
    "F":   "F2 A3 C4 F4 A4",     "Em":  "E2 G3 B3 D4 E4",
    "E":   "E2 G#3 B3 E4 G#4",   "E7":  "E2 G#3 B3 D4 E4",
}


@dataclass
class Song:
    title: str
    seconds: float
    form: str
    lead: str
    bass: str       # root, fifth, octave
    kicks: tuple
    chords: tuple   # offbeat accents
    arpeggio: str   # voicing indices
    melody: str


MEADOW = Song("Clover Meadow", 60, "ABCA", "reed",
    "r--.o.f-r-.fo-f.", (0, 6, 8, 11), (2, 6, 10, 14), "0.12.3.2",
    """
D    F#5 - E5 D5   A4 - . A4   B4 - D5 -    E5 - - .
A    C#5 - - -     . E5 F#5 -  E5 - C#5 -   A4 - - .
Bm   F#5 - E5 D5   B4 - . B4   D5 - E5 -    F#5 - - A5
G    G5 - - -      D5 - B4 -   A4 - - -     . . B4 C#5
D    D5 - A4 -     F#5 - - E5  D5 - F#5 -   A5 - - .
F#m  G#5 - F#5 -   E5 - - -    . C#5 E5 -   F#5 - - .
G    B4 - - D5     E5 - G5 -   F#5 - E5 -   D5 - - B4
A7   C#5 - - -     E5 - - -    A4 - . A4    B4 C#5 D5 E5

G    G5 - - -      . D5 E5 -   G5 - - A5    B5 - A5 -
A    E5 - - -      C#5 - E5 -  A5 - - -     . . F#5 E5
F#m  C#5 - E5 -    F#5 - - A5  G#5 - - -    E5 - C#5 -
Bm   D5 - - -      B4 - D5 E5  F#5 - - -    F#5 - E5 -
Em   G5 - - E5     B4 - . D5   E5 - - G5    B5 - - .
A    A5 - E5 -     C#5 - E5 -  F#5 - E5 -   C#5 - - -
D    D5 - - -      A4 - - -    F#4 - A4 -   D5 - - E5
D7   F#5 - - -     - - . A5    F#5 - D5 -   C5 - - .

G    B4 - - -      . . D5 -    A4 - - -     G4 - A4 -
F#m  C#5 - - -     . . E5 -    C#5 - A4 -   F#4 - - .
Em   G4 - B4 -     D5 - - E5   G5 - - -     . . F#5 E5
Bm   D5 - - -      - - . D5    B4 - - -     . . A4 B4
G    D5 - - B4     G4 - - A4   B4 - - D5    E5 - - .
D    F#5 - - -     A4 - D5 -   F#5 - - -    E5 - D5 -
Em   E5 - - B4     G5 - - E5   B5 - - G5    E5 - B4 -
A7   A4 - - -      . . E5 -    C#5 - - -    A4 B4 C#5 E5
""")


POND = Song("Lily Pond", 64, "ABCB", "mallet",
    "r--.f.or-.f.r-o.", (0, 3, 7, 10), (3, 7, 10, 15), "2..3.10.",
    """
Am   . . E5 -      A5 - G5 E5  . C5 - -    . . B4 C5
D7   . . F#5 -     E5 - D5 A4  . C5 - -    A4 - . .
Am   . . E5 -      A5 - G5 E5  . C5 - E5   G5 - . E5
D7   F#5 - - .     D5 - . A4   . . C5 -    D5 - - .
G    B4 - - D5     . . A4 B4   D5 - - .    G5 - F#5 -
Em   E5 - . B4     . . G4 A4   B4 - - .    D5 - E5 -
Am   . . C5 E5     G5 - - .    E5 - . C5   B4 - A4 -
E7   G#4 - B4 -    D5 - - .    E5 - . B4   . . E5 D5

C    G5 - E5 -     . . C5 -    G4 - . A4   C5 - D5 -
D    F#5 - D5 -    . . A4 -    F#4 - . A4  D5 - E5 -
Bm   F#5 - - A5    . F#5 - D5  B4 - - .    . . A4 B4
Em   G5 - - -      . . E5 -    D5 - . B4   E5 - - .
Am   E5 - C5 B4    A4 - . E5   G5 - - .    A5 - . G5
D7   F#5 - - .     D5 - . C5   A4 - . D5   F#5 - E5 -
G    D5 - - -      . . G4 A4   B4 - . D5   G5 - . D5
E7   B4 - - G#4    . . B4 -    D5 - - .    . . B4 G#4

Dm   A4 - - -      F4 - . A4   C5 - . D5   F5 - - .
Am   E5 - - -      . . C5 -    A4 - . G4   E4 - - .
F    F4 - - A4     . C5 - .    E5 - . C5   A4 - . G4
C    G4 - - -      . . C5 -    D5 - E5 -   G5 - - .
Dm   F5 - . A5     . . F5 E5   D5 - . A4   F4 - A4 -
Em   G4 - . B4     . . D5 E5   G5 - . B5   G5 - E5 -
Am   A5 - - E5     . . C5 -    B4 - . A4   G4 - - .
D7   F#4 - - A4    . C5 - D5   F#5 - - .   . . A5 F#5
""")


HIVE = Song("Amber Hive", 72, "AABCBA", "brass",
    "r.rro.r.f.rrf.o.", (0, 2, 6, 8, 10, 14), (0, 3, 6, 10, 12), "01232123",
    """
Em   E4 E4 . B4    E5 - - .    D5 E5 . B4   G4 - A4 -
C    G4 - . C5     E5 - - G5   E5 - D5 -    C5 - B4 -
Em   E4 E4 . B4    E5 - - .    D5 E5 . G5   B5 - G5 -
B7   F#5 - - -     . . D#5 -   B4 - - .     A4 B4 D#5 F#5
Em   E5 - . B4     G5 - E5 -   B4 - . G4    E4 - . .
F    F4 - . C5     A4 - F4 -   C5 - . F5    A5 - G5 -
C    E5 - - C5     G5 - - E5   D5 - - C5    G4 - B4 -
B7   D#5 - - -     B4 - - -    . B4 D#5 F#5 A5 - F#5 -

C    G5 - - -      - E5 D5 C5  G4 - - C5    E5 - G5 -
D    A5 - - -      - F#5 E5 D5 A4 - - D5    F#5 - A5 -
Bm   F#5 - B4 -    D5 - - F#5  B5 - - -     A5 - F#5 -
Em   G5 - - -      E5 - - .    B4 B4 . D5   E5 - F#5 -
Am   A5 - - E5     C5 - - A4   G4 A4 . C5   E5 - - .
Em   G5 - - E5     B4 - - G4   E4 G4 . B4   D5 - - .
F    F5 - - -      . . A5 -    G5 F5 E5 D5  C5 - A4 -
B    B4 - - -      - - . .     D#5 - F#5 -  B5 - A5 -

Em   E4 - - -      . B4 - -    . G4 - -     . D5 - -
F    F4 - - -      . C5 - -    . A4 - -     . E5 - -
Em   E4 - - -      . B4 - -    . D5 - -     . G5 - -
Am   A4 - - -      - - . .     E5 - C5 -    A4 - - .
C    C5 - - -      E5 - - -    G5 - - -     E5 - D5 -
D    D5 - - -      F#5 - - -   A5 - - -     F#5 - E5 -
Em   E5 - B4 G4    E5 - B4 G4  G5 - E5 B4   B5 - G5 E5
B7   D#5 - B4 -    A4 - F#4 -  D#4 - - -    . . B4 D#5
""")


GROVE = Song("Moonlit Grove", 64, "ABCAB", "flute",
    "r-----f-o--.f---", (0, 6, 11), (2, 10), "01232101",
    """
F#m  C#5 - - -     A4 - C#5 -  E5 - - -     - - C#5 B4
D    A4 - - -      - - . F#4   A4 - D5 -    E5 - - .
A    C#5 - - -     E5 - A5 -   G#5 - - -    E5 - C#5 -
E    B4 - - -      - - - -     . . G#4 B4   E5 - - .
F#m  C#5 - - -     A4 - C#5 -  E5 - - -     F#5 - A5 -
D    F#5 - - -     - - E5 D5   A4 - - -     . . A4 B4
Bm   D5 - - -      B4 - D5 -   F#5 - - -    E5 - D5 -
C#7  C#5 - - -     - - - -     G#4 - - -    B4 - C#5 -

D    A5 - - -      F#5 - E5 -  D5 - - -     A4 - D5 -
E    B5 - - -      G#5 - F#5 - E5 - - -     B4 - E5 -
C#m  G#5 - - -     E5 - C#5 -  B4 - - -     . . B4 C#5
F#m  A4 - - -      - - C#5 E5  F#5 - - -    - - . .
Bm   F#5 - - -     D5 - A4 -   B4 - - D5    F#5 - A5 -
E    G#5 - - -     E5 - B4 -   G#4 - - B4   E5 - F#5 -
A    E5 - - C#5    A4 - - -    C#5 - - E5   A5 - - -
C#7  G#5 - - -     - - . .     F5 - C#5 -   B4 - G#4 -

F#m  F#4 - - -     - - - -     . . C#5 -    A4 - - .
C#m  E4 - - -      - - - -     . . B4 -     G#4 - - .
D    D4 - - -      F#4 - A4 -  D5 - - -     E5 - F#5 -
A    E5 - - -      - - C#5 -   A4 - - -     - - . .
Bm   B4 - - -      D5 - F#5 -  A5 - - -     F#5 - - -
F#m  E5 - - -      C#5 - A4 -  F#4 - - -    A4 - - -
G#m  B4 - D#5 -    F#5 - - -   G#5 - - -    F#5 - D#5 -
C#7  C#5 - - -     - - . .     B4 - - -     G#4 - B4 -
""")


# Luna answers the Grove's C#–A–C#–E phrase at twice the speed.
LUNA = Song("Queen Luna", 43.52, "ABCA", "strings",
    "r-o-r-ffr-o-f-ff", (0, 3, 6, 8, 10, 11, 14), (2, 6, 9, 14), "03210231",
    """
F#m  C#5 - A4 C#5  E5 - C#5 B4 A4 - C#5 -   F#5 - G#5 -
D    A5 - - -      F#5 E5 D5 A4 F#4 - A4 -   D5 - E5 -
E    B4 - G#4 B4   E5 - G#5 -  B5 - G#5 -   F#5 E5 B4 G#4
C#7  F5 - - -      C#5 - - -   G#4 B4 C#5 F5 G#5 - - .
F#m  C#5 - A4 C#5  E5 - C#5 B4 A4 - C#5 -   F#5 - A5 -
D    F#5 - - -     D5 A4 F#4 A4 D5 - F#5 -   A5 - F#5 -
Bm   B4 D5 F#5 A5  B5 - A5 -   F#5 - D5 -   B4 - F#4 -
C#7  G#4 - B4 -    C#5 - - .   F5 G#5 B5 G#5 F5 - C#5 -

D    F#5 - - -     A5 - E5 -   D5 - - A4    D5 E5 F#5 A5
E    G#5 - - -     B5 - F#5 -  E5 - - B4    E5 F#5 G#5 B5
C#m  G#5 - E5 -    C#5 - G#4 - B4 C#5 E5 G#5 B5 - G#5 -
F#m  A5 - - -      F#5 - - -   E5 - - C#5   F#5 - - .
Bm   D5 - - F#5    B5 - - A5   F#5 - - D5   B4 - F#4 -
A    C#5 - - E5    A5 - - G#5  E5 - - C#5   A4 - E4 -
G#m  G#4 B4 D#5 F#5 G#5 - - -  B5 - G#5 -   F#5 - D#5 -
C#7  C#5 - - -     - - . .     G#4 - B4 -   C#5 - F5 -

F#m  A4 - - -      C#5 - - -   F#5 - - -    - - E5 -
E    G#4 - - -     B4 - - -    E5 - - -     - - D5 -
D    F#4 - - -     A4 - - -    D5 - - -     - - C#5 -
C#7  F4 - - -      G#4 - - -   C#5 - - -    B4 - G#4 -
Bm   B4 - F#4 -    D5 - B4 -   F#5 - D5 -   A5 - F#5 -
F#m  C#5 - A4 -    E5 - C#5 -  A5 - E5 -    F#5 - C#5 -
D    D5 F#5 A5 F#5 D5 A4 F#4 A4 D5 F#5 A5 F#5 D5 E5 F#5 A5
C#7  G#5 - - -     F5 - C#5 -  B4 - - -     . . G#4 B4
""")
