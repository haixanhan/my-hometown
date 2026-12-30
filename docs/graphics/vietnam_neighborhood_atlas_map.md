# Vietnam Neighborhood Atlas Map

Tile coordinates are `(column, row)`; each cell is 32x32 pixels.
Ground and Objects are 8 columns by 8 rows; Market is 8 columns by 4 rows.
Cells are listed row-major. The Market atlas uses TileSet source ID 2.

## Ground atlas

- Ground atlas cell (0, 0): grass base. No collision.
- Ground atlas cell (1, 0): grass variation. No collision.
- Ground atlas cell (2, 0): compact dirt. No collision.
- Ground atlas cell (3, 0): compact dirt variation. No collision.
- Ground atlas cell (4, 0): concrete ground. No collision.
- Ground atlas cell (5, 0): concrete variation. No collision.
- Ground atlas cell (6, 0): tiled shop floor. No collision.
- Ground atlas cell (7, 0): tiled shop floor variation. No collision.
- Ground atlas cell (0, 1): asphalt road. No collision.
- Ground atlas cell (1, 1): asphalt road variation. No collision.
- Ground atlas cell (2, 1): asphalt road center. No collision.
- Ground atlas cell (3, 1): road edge top. No collision.
- Ground atlas cell (4, 1): road edge bottom. No collision.
- Ground atlas cell (5, 1): concrete sidewalk. No collision.
- Ground atlas cell (6, 1): sidewalk variation. No collision.
- Ground atlas cell (7, 1): sidewalk curb. No collision.
- Ground atlas cell (0, 2): drainage gutter. No collision.
- Ground atlas cell (1, 2): simple white road marking. No collision.
- Ground atlas cell (2, 2): simple yellow road marking. No collision.
- Ground atlas cell (3, 2): pedestrian crossing fragment A. No collision.
- Ground atlas cell (4, 2): pedestrian crossing fragment B. No collision.
- Ground atlas cell (5, 2): pedestrian crossing fragment C. No collision.
- Ground atlas cell (6, 2): pedestrian crossing fragment D. No collision.
- Ground atlas cell (7, 2): manhole cover. No collision.
- Ground atlas cell (0, 3): grass clump A. No collision.
- Ground atlas cell (1, 3): grass clump B. No collision.
- Ground atlas cell (2, 3): gravel dirt. No collision.
- Ground atlas cell (3, 3): leafy dirt. No collision.
- Ground atlas cell (4, 3): square concrete. No collision.
- Ground atlas cell (5, 3): patched concrete. No collision.
- Ground atlas cell (6, 3): shop tile pattern A. No collision.
- Ground atlas cell (7, 3): shop tile pattern B. No collision.
- Ground atlas cell (0, 4): light asphalt. No collision.
- Ground atlas cell (1, 4): dark asphalt. No collision.
- Ground atlas cell (2, 4): road edge left. No collision.
- Ground atlas cell (3, 4): road edge right. No collision.
- Ground atlas cell (4, 4): road shoulder. No collision.
- Ground atlas cell (5, 4): sidewalk corner. No collision.
- Ground atlas cell (6, 4): cracked sidewalk. No collision.
- Ground atlas cell (7, 4): tile border. No collision.
- Ground atlas cell (0, 5): gutter segment A. No collision.
- Ground atlas cell (1, 5): gutter segment B. No collision.
- Ground atlas cell (2, 5): short white marking. No collision.
- Ground atlas cell (3, 5): long white marking. No collision.
- Ground atlas cell (4, 5): short yellow marking. No collision.
- Ground atlas cell (5, 5): crossing stripe horizontal. No collision.
- Ground atlas cell (6, 5): crossing stripe vertical. No collision.
- Ground atlas cell (7, 5): manhole variation. No collision.
- Ground atlas cell (0, 6): soft grass shadow. No collision.
- Ground atlas cell (1, 6): sparse grass. No collision.
- Ground atlas cell (2, 6): wheel-marked dirt. No collision.
- Ground atlas cell (3, 6): grass-edged dirt. No collision.
- Ground atlas cell (4, 6): light concrete. No collision.
- Ground atlas cell (5, 6): dark concrete. No collision.
- Ground atlas cell (6, 6): light shop tiles. No collision.
- Ground atlas cell (7, 6): dark shop tiles. No collision.
- Ground atlas cell (0, 7): grass corner. No collision.
- Ground atlas cell (1, 7): grass upper border. No collision.
- Ground atlas cell (2, 7): grass lower border. No collision.
- Ground atlas cell (3, 7): dirt corner. No collision.
- Ground atlas cell (4, 7): concrete corner. No collision.
- Ground atlas cell (5, 7): sidewalk corner variation. No collision.
- Ground atlas cell (6, 7): asphalt shoulder variation. No collision.
- Ground atlas cell (7, 7): shop tile border variation. No collision.

## Objects atlas

- Objects atlas cell (0, 0): pale yellow plaster wall; collision: solid prop.
- Objects atlas cell (1, 0): faded blue wall; collision: solid prop.
- Objects atlas cell (2, 0): grey concrete wall; collision: solid prop.
- Objects atlas cell (3, 0): red-brown brick wall; collision: solid prop.
- Objects atlas cell (4, 0): corrugated metal roof; no collision.
- Objects atlas cell (5, 0): blue corrugated metal roof; no collision.
- Objects atlas cell (6, 0): flat rooftop edge left; collision: solid prop.
- Objects atlas cell (7, 0): flat rooftop edge right; collision: solid prop.
- Objects atlas cell (0, 1): tube-house lower facade A; collision: solid prop.
- Objects atlas cell (1, 1): tube-house lower facade B; collision: solid prop.
- Objects atlas cell (2, 1): tube-house upper facade A; collision: solid prop.
- Objects atlas cell (3, 1): tube-house upper facade B; collision: solid prop.
- Objects atlas cell (4, 1): shuttered upper window; collision: solid prop.
- Objects atlas cell (5, 1): window with shade; no collision.
- Objects atlas cell (6, 1): narrow balcony; collision: solid prop.
- Objects atlas cell (7, 1): facade vent block; no collision.
- Objects atlas cell (0, 2): rolling metal shop door; collision: solid prop.
- Objects atlas cell (1, 2): glass shop door; no collision.
- Objects atlas cell (2, 2): door frame left; collision: solid prop.
- Objects atlas cell (3, 2): door frame right; collision: solid prop.
- Objects atlas cell (4, 2): shop counter; collision: solid prop.
- Objects atlas cell (5, 2): striped street-food awning; no collision.
- Objects atlas cell (6, 2): plain street-food awning; no collision.
- Objects atlas cell (7, 2): bakery shopfront window; collision: solid prop.
- Objects atlas cell (0, 3): blue plastic chair; no collision.
- Objects atlas cell (1, 3): red plastic stool; no collision.
- Objects atlas cell (2, 3): small stainless-steel table; collision: solid prop.
- Objects atlas cell (3, 3): tea thermos; no collision.
- Objects atlas cell (4, 3): bread display cart; collision: solid prop.
- Objects atlas cell (5, 3): parked motorbike side-facing; collision: solid prop.
- Objects atlas cell (6, 3): parked motorbike front-facing; collision: solid prop.
- Objects atlas cell (7, 3): outdoor air-conditioning unit; collision: solid prop.
- Objects atlas cell (0, 4): electric meter box; no collision.
- Objects atlas cell (1, 4): utility pole; collision: solid prop.
- Objects atlas cell (2, 4): overhead cable junction; no collision.
- Objects atlas cell (3, 4): street lamp; collision: solid prop.
- Objects atlas cell (4, 4): red plastic crate; collision: solid prop.
- Objects atlas cell (5, 4): bottled-drink crate; collision: solid prop.
- Objects atlas cell (6, 4): trash bin; collision: solid prop.
- Objects atlas cell (7, 4): neighborhood signboard blank; no collision.
- Objects atlas cell (0, 5): small potted plant; no collision.
- Objects atlas cell (1, 5): street tree; collision: solid prop.
- Objects atlas cell (2, 5): young street tree; collision: solid prop.
- Objects atlas cell (3, 5): tree shadow or base; no collision.
- Objects atlas cell (4, 5): shrub; no collision.
- Objects atlas cell (5, 5): banana plant; no collision.
- Objects atlas cell (6, 5): small flower planter; no collision.
- Objects atlas cell (7, 5): compact shop counter; collision: solid prop.
- Objects atlas cell (0, 6): yellow tube-house facade variation; collision: solid prop.
- Objects atlas cell (1, 6): blue tube-house facade variation; collision: solid prop.
- Objects atlas cell (2, 6): brick tube-house facade variation; collision: solid prop.
- Objects atlas cell (3, 6): partially open rolling door; collision: solid prop.
- Objects atlas cell (4, 6): open glass shop door; collision: solid prop.
- Objects atlas cell (5, 6): corrugated roof edge; no collision.
- Objects atlas cell (6, 6): blue roof edge; no collision.
- Objects atlas cell (7, 6): projecting window sill; collision: solid prop.
- Objects atlas cell (0, 7): blue chair variation; no collision.
- Objects atlas cell (1, 7): red stool variation; no collision.
- Objects atlas cell (2, 7): steel table variation; no collision.
- Objects atlas cell (3, 7): motorbike side variation; collision: solid prop.
- Objects atlas cell (4, 7): motorbike front variation; collision: solid prop.
- Objects atlas cell (5, 7): potted plant variation; no collision.
- Objects atlas cell (6, 7): street tree canopy variation; no collision.
- Objects atlas cell (7, 7): blank signboard variation; no collision.

## Market atlas

- Market atlas cell (0, 0): vegetable market stall; collision: solid prop.
- Market atlas cell (1, 0): fish market stall; collision: solid prop.
- Market atlas cell (2, 0): meat market stall; collision: solid prop.
- Market atlas cell (3, 0): vegetable basket; no collision.
- Market atlas cell (4, 0): empty woven basket; no collision.
- Market atlas cell (5, 0): woven tray; no collision.
- Market atlas cell (6, 0): blue wash basin; no collision.
- Market atlas cell (7, 0): steel wash basin; no collision.
- Market atlas cell (0, 1): market weighing scale; collision: solid prop.
- Market atlas cell (1, 1): blue foam cooler; collision: solid prop.
- Market atlas cell (2, 1): red foam cooler; collision: solid prop.
- Market atlas cell (3, 1): handcart; collision: solid prop.
- Market atlas cell (4, 1): red market awning; no collision.
- Market atlas cell (5, 1): blue market awning; no collision.
- Market atlas cell (6, 1): green market awning; no collision.
- Market atlas cell (7, 1): yellow market awning; no collision.
- Market atlas cell (0, 2): ice fish basin; no collision.
- Market atlas cell (1, 2): fish display tray; no collision.
- Market atlas cell (2, 2): meat display tray; no collision.
- Market atlas cell (3, 2): vegetable crate; collision: solid prop.
- Market atlas cell (4, 2): stacked baskets; collision: solid prop.
- Market atlas cell (5, 2): loaded handcart; collision: solid prop.
- Market atlas cell (6, 2): blank market signboard; no collision.
- Market atlas cell (7, 2): empty market counter; collision: solid prop.
- Market atlas cell (0, 3): red striped market awning; no collision.
- Market atlas cell (1, 3): blue striped market awning; no collision.
- Market atlas cell (2, 3): green striped market awning; no collision.
- Market atlas cell (3, 3): yellow striped market awning; no collision.
- Market atlas cell (4, 3): wooden produce tray; no collision.
- Market atlas cell (5, 3): plastic wash tub; no collision.
- Market atlas cell (6, 3): meat hook rack; collision: solid prop.
- Market atlas cell (7, 3): ice cooler box; collision: solid prop.

## Street details atlas (source 3)

- Columns 0–8, rows 0–5: six 3x3 buildings in two rows, with solid footprints.
- Cell (0, 6): animated laundry. (0, 7): animated canvas valance.
- Cell (0, 8): animated bougainvillea. (0, 9): animated wall fan.
- Cells (4, 10) through (7, 10): lamp, drink crate, planter, and drain.
- Row 11: three color variants of the 3-tile market canopy.
- The lamp has a compact post footprint. Crates, planters, and drains in this atlas are decorative.

## Shade trees (source 4)

- Cells (0, 0) and (0, 1): broad and flowering shade trees with four wind frames each.
- Each 64x64 sprite occupies a single 32x32 map cell. Collision and Y sorting are anchored at the trunk.

## Block Details (source 5)

- Cell (0, 0): Bakery delivery crate (decorative).
- Cell (1, 0): Stack of drink cases (solid footprint).
- Cell (2, 0): Stone bench (solid footprint).
- Cell (3, 0): Street tea set (decorative).
- Cell (4, 0): Wall with a drainpipe (solid footprint).
- Cell (5, 0): Short mossy wall (solid footprint).
- Cell (6, 0): Porch plant cluster (decorative).
- Cell (7, 0): Wall-side electrical meter (decorative).
- Cell (0, 1): Market washing basins (decorative).
- Cell (1, 1): Fish ice and foam boxes (solid footprint).
- Cell (2, 1): Side-facing produce stall (solid footprint).
- Cell (3, 1): Long dry-goods counter (solid footprint).
- Cell (4, 1): Folded shop umbrellas (solid footprint).
- Cell (5, 1): Produce sacks (solid footprint).
- Cell (6, 1): Diagonal stacked baskets (decorative).
- Cell (7, 1): Outside hand-wash stand (solid footprint).
- Cell (0, 2): Market gate left pier (solid footprint).
- Cell (1, 2): Market gate beam (decorative).
- Cell (2, 2): Market gate right pier (solid footprint).
- Cell (3, 2): Zebra crossing segment (decorative).
- Cell (4, 2): Wet slate paving (decorative).
- Cell (5, 2): Moss at the base of a wall (decorative).
- Cell (6, 2): Square cobbles with worn edges (decorative).
- Cell (7, 2): Pedestrian direction board (decorative).

## Connected Streets (source 6)

- Rows 0 and 1: curb tiles. Atlas index is a bitmask of road neighbors to the north (1), east (2), south (4), and west (8).
- Cell (0, 2): Unmarked asphalt.
- Cell (1, 2): Asphalt with small patches.
- Cell (2, 2): East-west dashed line.
- Cell (3, 2): North-south dashed line.
- Cell (4, 2): Zebra crossing across an east-west road.
- Cell (5, 2): Zebra crossing across a north-south road.
- Cell (6, 2): Manhole asphalt.
- Cell (7, 2): Plain junction.
- Cell (0, 3): Market aisle.
- Cell (1, 3): Market aisle with a drain.
- Cell (2, 3): Paved entry plaza.
- Cell (3, 3): Paved alley.
- Cell (4, 3): Rounded curb at southeast road corner.
- Cell (5, 3): Rounded curb at northeast road corner.
- Cell (6, 3): Dropped curb facing east.
- Cell (7, 3): Dropped curb facing west.
- Cell (0, 4): Walking path meeting asphalt to the south.
- Cell (1, 4): Left half of asphalt taper into concrete.
- Cell (2, 4): Parking stall left rule.
- Cell (3, 4): Parking stall right rule.
- Cell (4, 4): Parking stall with wheel guide.
- Cell (5, 4): Eastbound stop line.
- Cell (6, 4): Concrete drainage channel.
- Cell (7, 4): Edge of a paved apron.
- Cell (0, 5): Right half of asphalt taper into concrete.
- Cell (1, 5): Dropped curb facing south.
- Cell (2, 5): Dropped curb facing north.
- Cell (3, 5): Loading bay stop and edge markings.
- The navigation_surface custom data marks road, walk, and crossing tiles for the minimap.

## Town Expansion (source 7)

- Cell (0, 0) is the four-frame river surface. Cell (4, 0) is the stone riverbank. Both have full-cell collision on Ground.
- Cells (5, 0) through (7, 0): wooden landing, ripe rice, and young rice.
- Columns 0–3, rows 1–3: the school facade and roof.
- Columns 4–7, rows 1–2: the bus shelter. Columns 0–2, row 4: the parked bus.
- Columns 3–5, row 4: park fountain, flower bed, and field hut.
- Columns 0–5, rows 5–8: the painted school court.
- Cell (0, 9): 3x3 banyan with collision at the trunk. Rows 9–10 also contain reed banks, a vertical bridge, wildflowers and grass tufts.

## Townscape (source 8)
- Row 2, columns 4–5 form the two halves of a dining table. Columns 6–11 form the kitchen counter. Both have collision.

- Row 0 groups of three: cobble, brick, market paving, and earth.
- Row 1 groups of three: grass, concrete, and wet slate.
- Row 2, columns 0–3: road-to-walk joins facing north, east, south, and west.
- Row 3: three three-part awnings for market stalls. Place on Foreground.
- Rows 4–5: courtyard props, market stock, food stands, and plants with y-sort origin 14.
- Rows 6–8: three 3x3 townhouses. Full-cell walls use the existing building footprints.
- Cell (9, 6): tall utility pole. Cells (10, 6) and (11, 6): hedge and flowering hedge. Only their bases collide.

### Collision guidance

Ordinary ground, road paint, gutters, manholes, foliage canopy, low plants, and tree shadow/base tiles do not receive collision. Solid wall and facade tiles, door frames, counters, table, cart, motorbikes, AC unit, utility pole, lamp, crates, bin, and tree trunks use compact collision shapes near their footprint. For tree tiles, do not make the canopy solid; use a trunk-sized rectangle. Market stalls, scales, cooler boxes, vegetable crates, handcarts, and stacked baskets use compact blocking shapes. Baskets, trays, basins, and awnings remain non-solid. The blank market signboard contains no lettering; place a Godot Label over it and use a font with Vietnamese diacritic glyph coverage. Collision configuration is stored in the shared TileSet, not embedded in PNGs.
