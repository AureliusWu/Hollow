"""Build the two UI font subsets from verified Google Fonts source blobs.
Run python tools/subset_fonts.py FOLDER_WITH_SOURCE_FILES (requires fontTools).
This is an offline asset-authoring step, not needed by the game or CI.
"""
from hashlib import sha1
from pathlib import Path
from sys import argv

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = Path(__file__).resolve().parents[1]
DEST = ROOT / 'assets' / 'fonts'
SOURCES = (
    ('notosanssc', 'HuaishengSans', 450, 'fb0637bafbcd804fe32152370a1225990745b4bc', '1c9f43281b8f216c5461fe9ac729afbade7724e4'),
    ('notoserifsc', 'HuaishengSerif', 650, 'eab063faf229160a52d3760f5555150e4eb9e5bf', '94d1bf7b52481343e2983fb7751e8b7abe1ea07b'),
)


def verified(path, digest):
    content = path.read_bytes()
    if sha1(b'blob %d\0' % len(content) + content).hexdigest() != digest:
        raise ValueError(f'Expected original Google Fonts blob for {path}')
    return content


def build(directory):
    DEST.mkdir(parents=True, exist_ok=True)
    # GB2312 plus all characters in the interface, including punctuation and arrows.
    text = ''.join(chr(i) for i in range(32, 127))
    text += ''.join(bytes((a, b)).decode('gb2312', errors='ignore')
                    for a in range(0xA1, 0xF8) for b in range(0xA1, 0xFF))
    text += '✓◎◉○●□■─×＋－—“”‘’《》『』…·▲▼◆◇◀▶←→↑↓↗▸°≈©•'
    for path in sorted((ROOT / 'scripts').rglob('*.gd')):
        text += path.read_text(encoding='utf-8')
    for name, family, weight, blob, terms in SOURCES:
        source = directory / (name + '.ttf')
        verified(source, blob)
        (DEST / (family + '-OFL.txt')).write_bytes(verified(directory / (name + '-OFL.txt'), terms))
        font = TTFont(source, recalcTimestamp=False)
        opts = subset.Options()
        opts.layout_features = ['kern', 'locl', 'palt', 'liga']
        opts.name_IDs = ['*']
        opts.name_languages = ['*']
        opts.hinting = False
        s = subset.Subsetter(options=opts)
        s.populate(text=text)
        s.subset(font)
        instantiateVariableFont(font, {'wght': weight}, inplace=True)
        for entry in font['name'].names:
            if entry.nameID in (1, 3, 4, 6, 16, 21, 25):
                entry.string = family.encode(entry.getEncoding())
            if entry.nameID in (2, 17, 22):
                entry.string = 'Regular'.encode(entry.getEncoding())
        font.save(DEST / (family + '.ttf'))
        print(f'{family}: {len(font.getBestCmap())} codepoints')


if __name__ == '__main__':
    build(Path(argv[1]))
