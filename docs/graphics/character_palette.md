# Character Palette

The gameplay cast uses the same 1 px dark silhouette, warm highlights, and
compact material colors as the ambient dog, cat, bird, and scooter sprites.
The shared outline is `#29353B`. Shadows and skin tones vary across the cast.

| Character | Top | Accent | Identifier and work pose |
| --- | --- | --- | --- |
| Player | `#EBDBC0` | `#A7544C` | Cream shirt, shoulder bag, four-direction walk |
| Cô Lan | `#DFB36E` | `#985447` | Hair bun, bakery apron, arranges bánh mì in a tray |
| Cô Hoa | `#78A697` | `#BD7956` | Short bob, terracotta apron, handles shop bottles and wipes the counter |
| Bà Sáu | `#987B9D` | `#D1B390` | Gray bun, lilac blouse, sweeps the pavement |
| Bác Tư | `#BCA983` | `#755949` | Tan cap and gray mustache, sits and fans himself |
| Khách hàng | `#568980` | `#9BC1AA` | Green shirt from Cô Lan's clue, checks his watch |
| Cô Mai | `#98AA66` | `#D4B471` | Brimmed hat, sorts vegetables |
| Chú Bảy | `#6994A6` | `#729C9A` | Blue-green cap and apron, handles fish |
| Cô Hạnh | `#C47A77` | `#D8B789` | Tied-back hair, rose blouse, wipes with a cloth |
| Cô Mận | `#D09A63` | `#79A291` | Tied-back hair, amber blouse, green apron, serves the shared chè-and-cake stall |

`tools/generate_neighborhood_cast.py` generates the shared atlas and each
`SpriteFrames` resource from 40×40 pixel cells. The player has a six-frame
walk in each direction. Each NPC has a separate eight-frame work animation
and two idle frames in all four directions. Older prototype sprites remain
in use by the legacy scenes.

## Market visitors

The three visitors have tops in clay pink `#D39A81`, olive `#8F9A62`,
and lavender `#8D839F`. Their shoulder bag, cap, and ponytail distinguish
their silhouettes. `tools/generate_atmosphere_assets.py` draws their
40×40 pixel frames into `cast/market_visitors.png` using the same
outline, directional poses, and six-frame walk as the main cast.
