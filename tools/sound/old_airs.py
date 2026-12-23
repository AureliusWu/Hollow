"""Manual transcription, in eighths, of the three 1804 tunes used by Hollow.

John Barrow, Travels in China. London, T. Cadell and W. Davies, 1804.
pp. 316 and 318. See docs/SOUND.md for the page images, performance notes
and credit. These are the early printed airs, not modern song versions.
"""
from fractions import Fraction

# Uppercase is octave four, lowercase is octave five. A dash is a rest.
# The early print has two sharps on p.316. On p.318, I has none and II has one.
JASMINE = (
    "B2 B d e g g e", "d2 d e d2 -2",
    "B2 B d e g g e", "d2 d e d2 -2",
    "d2 d2 d2 B d", "e2 e2 d4", "B2 A B d2 B A",
    "G2 G A G4", "B A G B A3 B", "d2 e g d4",
    "A2 B d A B G E", "D4 E2 G2", "A3 B G A G E", "D4 -4",
)
# https://www.gutenberg.org/files/28729/28729-h/images/ipopair1.png
# The first plate on p.318. Each line starts at a system break. Common time.
AIR_I = (
    "d2 c2 d2 e2", "g1/2 g1/2 g1/2 g1/2 g1/2 g1/2 g1/2 g1/2 g2 -2", "e2 d2 e2 a2", "g2 e2 d2 c d",
    "e2 e2 e2 d2", "c1/2 c1/2 c1/2 c1/2 c1/2 c1/2 c1/2 c1/2 c2 -2", "g2 d2 e2 g2", "d2 e2 c2 d2", "B4 A2 G2",
    "A3 e d c B2", "G2 G2 G2 A2", "G4 G4", "A2 A2 A2 c2", "d3 e c3 d",
    "g3 e d3 e", "d3 B A3 B", "G3 A G2 e2", "G4 A2 G2", "e3 a g3 e",
    "d4 d2 -2", "d3 c A3 c", "d2 e2 d2 c2", "c2 G2 -4", "c2 G2 A2 e2", "d6 e2",
    "g4 g2 a2", "g2 a g e2 d2", "c2 c2 -2 e2", "d2 c2 A2 G A", "c2 c2 c2 d e",
    "c8",
)
AIR_II = (
    "G4 d3 e", "d e B2 d2 g a", "B2 A2 B3 e", "d2 e2 G4", "G2 e2 d2 g a",
    "c2 A2 c4", "G2 A2 e2 g a", "d2 d e g2 g e", "d2 g2 e g e d", "c2 A2 c3 e",
    "d2 e2 G4", "G3 A c2 G2", "-2 d2 -2 g2", "e d c2 d2 -2", "e2 g2 d2 e d",
    "c A G4 -2", "d6 g2", "e6 d c1/2 d1/2", "c2 -2 A4", "d2 e2 A2 G2", "G2 - A d2 e2",
    "G2 G2 A2 c2", "c2 -2 d2 e2", "G2 A2 c2 c2", "d2 B2 B2 A2", "G2 d4 g2",
    "g e d2 e4", "G4 -2 G2", "A2 G2 A2 G2", "G4 -4",
)


def events(score):
    scale = {"D": 62, "E": 64, "G": 67, "A": 69, "B": 71, "c": 72,
             "d": 74, "e": 76, "g": 79, "a": 81}
    for bar, measure in enumerate(score):
        elapsed = Fraction(0)
        for token in measure.split():
            length = Fraction(token[1:] or "1")
            if token[0] != "-":
                yield bar, float(elapsed), scale[token[0]], float(length)
            elapsed += length
        assert elapsed == 8, (bar + 1, measure, elapsed)
