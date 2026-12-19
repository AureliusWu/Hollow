# Embedded Simplified Chinese fonts

Both families are modified subsets of the Google Fonts distribution. Their names in this game are HuaishengSans and HuaishengSerif. They retain the SIL Open Font License 1.1. The font licenses are separate from the code license. No fonts are copied from the Windows installation.

| Font in this build | Source | License | Weight |
| --- | --- | --- | ---: |
| HuaishengSans | [Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc) | [OFL / original copyright](HuaishengSans-OFL.txt) | 450 |
| HuaishengSerif | [Noto Serif SC](https://github.com/google/fonts/tree/main/ofl/notoserifsc) | [OFL / original copyright](HuaishengSerif-OFL.txt) | 650 |

`tools/subset_fonts.py` validates the original Git blob hashes of the variable fonts and license notices. It selects the game's text and GB2312 repertoire, fixes the weights, removes hinting, and changes the family names. To regenerate, save the four source files as `notosanssc.ttf`, `notosanssc-OFL.txt`, `notoserifsc.ttf`, and `notoserifsc-OFL.txt` in an external directory and pass that directory to the tool. The game and CI use the committed subsets directly.
