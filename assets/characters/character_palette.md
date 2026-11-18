# Character Palette

Original prototype sprites for a present-day Vietnamese neighborhood life RPG.
Each character uses a compact, named palette with hard pixel edges and a
transparent background. Outlines use dark color rather than pure black.

## Player

| Name | Hex | Use |
| --- | --- | --- |
| outline | `#263245` | Silhouette and facial details |
| skin | `#D99C78` | Face and hands |
| skin_shadow | `#A96E58` | Small skin shadow pixels |
| hair | `#49382F` | Hair |
| hair_highlight | `#73523E` | Hair highlight |
| cloth | `#FFF1D6` | Light shirt |
| cloth_shadow | `#D7C9A7` | Shirt detail |
| accent | `#A95049` | Shoulder bag |
| accent_shadow | `#7C3A39` | Bag outline |
| pants | `#33435B` | Dark trousers |
| pants_shadow | `#233044` | Trouser shadow |
| shoes | `#342F3A` | Shoes |

## Cô Lan

| Name | Hex | Use |
| --- | --- | --- |
| outline | `#46332F` | Silhouette and facial details |
| skin | `#D5A17E` | Face and hands |
| skin_shadow | `#A8725C` | Small skin shadow pixels |
| hair | `#3C2E2B` | Hair |
| hair_highlight | `#6B4A3C` | Hair highlight |
| cloth | `#E7BE62` | Everyday shirt |
| cloth_shadow | `#B88D47` | Shirt detail |
| accent | `#A44F43` | Practical apron |
| accent_shadow | `#773B38` | Apron outline |
| pants | `#684A3E` | Trousers |
| pants_shadow | `#493732` | Trouser shadow |
| shoes | `#392F31` | Shoes |

## Khách hàng

| Name | Hex | Use |
| --- | --- | --- |
| outline | `#263844` | Silhouette and facial details |
| skin | `#D7A587` | Face and hands |
| skin_shadow | `#A97660` | Small skin shadow pixels |
| hair | `#3A302E` | Hair |
| hair_highlight | `#5D4A3F` | Hair highlight |
| cloth | `#357F82` | Teal everyday top |
| cloth_shadow | `#235D65` | Top detail |
| accent | `#67A2A0` | Collar and shirt detail |
| accent_shadow | `#3C7777` | Shirt outline detail |
| pants | `#46515C` | Dark trousers |
| pants_shadow | `#303B45` | Trouser shadow |
| shoes | `#30363A` | Shoes |

The generator in `tools/generate_character_sprites.py` draws on integer pixel
coordinates with no filtering or gradients. Each sheet is four 32×32 frames
wide by four frames high, ordered down, left, right, and up.
