#!/usr/bin/env python3
"""Redesign region boundaries with natural terrain.
Reads world.json seams and modifies area JSON files.
All coordinates in seam definitions are WORLD coordinates.
"""
import json
import os
from collections import defaultdict

PROJECT = "data/areas"
WORLD_FILE = "data/world/world.json"

# Atlas tile references (source_id, atlas_x, atlas_y)
TILE_RIVER = (7, 4, 0)        # river surface, full collision (Ground)
TILE_RIVERBANK = (7, 6, 0)    # stone riverbank (Ground)
TILE_WOODEN_LANDING = (7, 5, 0)  # wooden landing (Ground)

TILE_BROAD_TREE = (4, 0, 0)   # broad shade tree, trunk collision (Ground)
TILE_FLOWERING_TREE = (4, 0, 1)  # flowering shade tree (Ground)

TILE_MOSSY_WALL = (5, 5, 0)   # short mossy wall, solid (Block Details)
TILE_HEDGE = (8, 10, 6)       # hedge (Townscape)
TILE_FLOWERING_HEDGE = (8, 11, 6)  # flowering hedge

TILE_GRASS_CLUMP_A = (0, 0, 3)
TILE_GRASS_CLUMP_B = (0, 1, 3)
TILE_DIRT = (0, 2, 0)
TILE_GRAVEL = (0, 2, 3)
TILE_LEAFY_DIRT = (0, 3, 3)
TILE_SPARSE_GRASS = (0, 1, 6)
TILE_GRASS_SHADOW = (0, 0, 6)

TILE_WALK_PATH = (6, 0, 4)    # walking path (Connected Streets)
TILE_PAVED_ALLEY = (6, 3, 3)  # paved alley

# Seam definitions: all coordinates are WORLD tile coordinates
# edge: [[x1, y1], [x2, y2]] defines the seam line
# crossings_a: world coordinates of passable cells on region A side
# crossings_b: world coordinates of passable cells on region B side
SEAMS = [
    # 1. neighborhood (0,0) <=> cho (48,-3): vertical x=48, y=6-9
    #   after=x=48 (cho), before=x=47 (neighborhood)
    #   crossing at world y=7-8 (bridge)
    {
        "regions": ["neighborhood", "cho"],
        "edge": [[48, 6], [48, 10]],
        "vertical": True,
        "side": [-1, 0],  # LEFT: before = after + [-1, 0]
        "crossings_after": [[48, 7], [48, 8]],   # cho side (bridge)
        "crossings_before": [[47, 7], [47, 8]],  # neighborhood side (bridge)
        "terrain": "river",
    },
    # 2. truong_hoc (-34,0) <=> neighborhood (0,0): vertical x=0, y=6-9
    #   after=x=0 (neighborhood), before=x=-1 (truong_hoc)
    #   crossing at world y=7-8 (path through bamboo)
    {
        "regions": ["truong_hoc", "neighborhood"],
        "edge": [[0, 6], [0, 10]],
        "vertical": True,
        "side": [-1, 0],
        "crossings_after": [[0, 7], [0, 8]],    # neighborhood side
        "crossings_before": [[-1, 7], [-1, 8]],  # truong_hoc side
        "terrain": "bamboo_forest",
    },
    # 3. ngoai_o (0,-28) <=> neighborhood (0,0): horizontal y=0, x=19-22
    #   after=y=0 (neighborhood), before=y=-1 (ngoai_o)
    #   crossing at world x=20-21 (hill path)
    {
        "regions": ["ngoai_o", "neighborhood"],
        "edge": [[19, 0], [23, 0]],
        "vertical": False,
        "side": [0, -1],  # UP: before = after + [0, -1]
        "crossings_after": [[20, 0], [21, 0]],   # neighborhood side
        "crossings_before": [[20, -1], [21, -1]],  # ngoai_o side
        "terrain": "hill",
    },
    # 4. neighborhood (0,0) <=> trung_tam (0,32): horizontal y=32, x=5-8
    #   after=y=32 (trung_tam), before=y=31 (neighborhood)
    #   crossing at x=5-8 (main road continues)
    {
        "regions": ["neighborhood", "trung_tam"],
        "edge": [[5, 32], [9, 32]],
        "vertical": False,
        "side": [0, -1],
        "crossings_after": [[5, 32], [6, 32], [7, 32], [8, 32]],   # trung_tam side
        "crossings_before": [[5, 31], [6, 31], [7, 31], [8, 31]],  # neighborhood side
        "terrain": "road_hedge",
    },
    # 5. canh_dong (-34,-26) <=> truong_hoc (-34,0): horizontal y=0, x=-25 to -21
    #   after=y=0 (truong_hoc), before=y=-1 (canh_dong)
    #   crossing at x=-23
    {
        "regions": ["canh_dong", "truong_hoc"],
        "edge": [[-25, 0], [-21, 0]],
        "vertical": False,
        "side": [0, -1],
        "crossings_after": [[-23, 0]],    # truong_hoc side
        "crossings_before": [[-23, -1]],  # canh_dong side
        "terrain": "rice_field",
    },
    # 6. truong_hoc (-34,0) <=> cong_vien (-34,32): horizontal y=32, x=-15 to -11
    #   after=y=32 (cong_vien), before=y=31 (truong_hoc)
    #   crossing at x=-13
    {
        "regions": ["truong_hoc", "cong_vien"],
        "edge": [[-15, 32], [-11, 32]],
        "vertical": False,
        "side": [0, -1],
        "crossings_after": [[-13, 32]],    # cong_vien side
        "crossings_before": [[-13, 31]],  # truong_hoc side
        "terrain": "school_wall",
    },
    # 7. canh_dong (-34,-26) <=> ngoai_o (0,-28): vertical x=0, y=-13 to -9
    #   after=x=0 (ngoai_o), before=x=-1 (canh_dong)
    #   crossing at y=-11
    {
        "regions": ["canh_dong", "ngoai_o"],
        "edge": [[0, -13], [0, -9]],
        "vertical": True,
        "side": [-1, 0],
        "crossings_after": [[0, -11]],    # ngoai_o side
        "crossings_before": [[-1, -11]],  # canh_dong side
        "terrain": "stream",
    },
    # 8. ngoai_o (0,-28) <=> bo_song (48,-28): vertical x=48, y=-15 to -11
    #   after=x=48 (bo_song), before=x=47 (ngoai_o)
    #   crossing at y=-13
    {
        "regions": ["ngoai_o", "bo_song"],
        "edge": [[48, -15], [48, -11]],
        "vertical": True,
        "side": [-1, 0],
        "crossings_after": [[48, -13]],   # bo_song side
        "crossings_before": [[47, -13]],  # ngoai_o side
        "terrain": "river_bank",
    },
    # 9. bo_song (48,-28) <=> cho (48,-3): horizontal y=-3, x=56-59
    #   after=y=-3 (cho), before=y=-4 (bo_song)
    #   crossing at x=57-58
    {
        "regions": ["bo_song", "cho"],
        "edge": [[56, -3], [60, -3]],
        "vertical": False,
        "side": [0, -1],
        "crossings_after": [[57, -3], [58, -3]],   # cho side
        "crossings_before": [[57, -4], [58, -4]],  # bo_song side
        "terrain": "river_steps",
    },
    # 10. cho (48,-3) <=> ben_xe (48,25): horizontal y=25, x=84-87
    #   after=y=25 (ben_xe), before=y=24 (cho)
    #   crossing at x=84-87
    {
        "regions": ["cho", "ben_xe"],
        "edge": [[84, 25], [88, 25]],
        "vertical": False,
        "side": [0, -1],
        "crossings_after": [[84, 25], [85, 25], [86, 25], [87, 25]],   # ben_xe side
        "crossings_before": [[84, 24], [85, 24], [86, 24], [87, 24]],  # cho side
        "terrain": "road_market",
    },
    # 11. cong_vien (-34,32) <=> trung_tam (0,32): vertical x=0, y=42-45
    #   after=x=0 (trung_tam), before=x=-1 (cong_vien)
    #   crossing at y=42-45
    {
        "regions": ["cong_vien", "trung_tam"],
        "edge": [[0, 42], [0, 46]],
        "vertical": True,
        "side": [-1, 0],  # LEFT: before = after + [-1, 0]
        "crossings_after": [[0, 42], [0, 43], [0, 44], [0, 45]],   # trung_tam side
        "crossings_before": [[-1, 42], [-1, 43], [-1, 44], [-1, 45]],  # cong_vien side
        "terrain": "park_path",
    },
    # 12. trung_tam (0,32) <=> ben_xe (48,25): vertical x=48, y=43-46
    #   after=x=48 (ben_xe), before=x=47 (trung_tam)
    #   crossing at y=43-46
    {
        "regions": ["trung_tam", "ben_xe"],
        "edge": [[48, 43], [48, 47]],
        "vertical": True,
        "side": [-1, 0],
        "crossings_after": [[48, 43], [48, 44], [48, 45], [48, 46]],   # ben_xe side
        "crossings_before": [[47, 43], [47, 44], [47, 45], [47, 46]],  # trung_tam side
        "terrain": "road_station",
    },
    # 13. neighborhood (0,0) <=> trung_tam (0,32) unchartered: horizontal y=32, x=34-35
    #   after=y=32 (trung_tam), before=y=31 (neighborhood)
    #   crossing at x=34-35
    {
        "regions": ["neighborhood", "trung_tam"],
        "edge": [[34, 32], [36, 32]],
        "vertical": False,
        "side": [0, -1],
        "crossings_after": [[34, 32], [35, 32]],   # trung_tam side
        "crossings_before": [[34, 31], [35, 31]],  # neighborhood side
        "terrain": "alley_path",
    },
]


def load_json(path):
    with open(path, "r", encoding="utf-8") as f:
        return json.load(f)


def save_json(path, data):
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")


def world_to_local(world_pos, origin):
    return [world_pos[0] - origin[0], world_pos[1] - origin[1]]


def is_cell_in_region(local_pos, map_size):
    return 0 <= local_pos[0] < map_size["width"] and 0 <= local_pos[1] < map_size["height"]


def get_terrain_tiles(terrain_type):
    """Return (blocking_tiles, transition_tiles, crossing_tiles)."""
    terrain_map = {
        "river": {
            "blocking": [TILE_RIVER],
            "transition": [TILE_RIVERBANK, TILE_GRASS_CLUMP_A, TILE_DIRT],
            "crossing": [TILE_WOODEN_LANDING],
        },
        "bamboo_forest": {
            "blocking": [TILE_BROAD_TREE, TILE_FLOWERING_TREE],
            "transition": [TILE_GRASS_CLUMP_A, TILE_SPARSE_GRASS, TILE_DIRT],
            "crossing": [TILE_WALK_PATH],
        },
        "hill": {
            "blocking": [TILE_MOSSY_WALL, TILE_DIRT],
            "transition": [TILE_GRAVEL, TILE_LEAFY_DIRT, TILE_GRASS_CLUMP_B],
            "crossing": [TILE_WALK_PATH],
        },
        "road_hedge": {
            "blocking": [TILE_HEDGE, TILE_FLOWERING_HEDGE],
            "transition": [TILE_GRASS_CLUMP_A, TILE_DIRT],
            "crossing": [TILE_PAVED_ALLEY],
        },
        "rice_field": {
            "blocking": [TILE_RIVER, TILE_GRASS_CLUMP_A],
            "transition": [TILE_GRASS_CLUMP_B, TILE_DIRT, TILE_SPARSE_GRASS],
            "crossing": [TILE_WALK_PATH],
        },
        "school_wall": {
            "blocking": [TILE_MOSSY_WALL, TILE_HEDGE],
            "transition": [TILE_DIRT, TILE_GRAVEL],
            "crossing": [TILE_PAVED_ALLEY],
        },
        "stream": {
            "blocking": [TILE_RIVER],
            "transition": [TILE_RIVERBANK, TILE_DIRT, TILE_GRASS_CLUMP_A],
            "crossing": [TILE_WOODEN_LANDING],
        },
        "river_bank": {
            "blocking": [TILE_RIVER, TILE_RIVERBANK],
            "transition": [TILE_DIRT, TILE_GRASS_CLUMP_A, TILE_GRAVEL],
            "crossing": [TILE_WOODEN_LANDING],
        },
        "river_steps": {
            "blocking": [TILE_RIVER, TILE_RIVERBANK],
            "transition": [TILE_DIRT, TILE_GRAVEL],
            "crossing": [TILE_PAVED_ALLEY],
        },
        "road_market": {
            "blocking": [TILE_HEDGE, TILE_FLOWERING_HEDGE],
            "transition": [TILE_DIRT, TILE_GRAVEL],
            "crossing": [TILE_PAVED_ALLEY],
        },
        "park_path": {
            "blocking": [TILE_HEDGE, TILE_FLOWERING_HEDGE],
            "transition": [TILE_GRASS_CLUMP_A, TILE_DIRT],
            "crossing": [TILE_PAVED_ALLEY],
        },
        "road_station": {
            "blocking": [TILE_HEDGE, TILE_FLOWERING_HEDGE],
            "transition": [TILE_DIRT, TILE_GRAVEL],
            "crossing": [TILE_PAVED_ALLEY],
        },
        "alley_path": {
            "blocking": [TILE_HEDGE, TILE_MOSSY_WALL],
            "transition": [TILE_DIRT, TILE_GRAVEL],
            "crossing": [TILE_WALK_PATH],
        },
    }
    return terrain_map.get(terrain_type, terrain_map["river"])


def apply_seam_to_region(area_data, region_id, origin, map_size, seam, is_after_side):
    """Apply natural terrain to one region's side of a seam.
    
    is_after_side: True if this region contains the "after" (edge) cells,
                   False if it contains the "before" (offset) cells.
    """
    edge_start = seam["edge"][0]
    edge_end = seam["edge"][1]
    vertical = seam["vertical"]
    side = seam["side"]
    
    # Generate edge cells (after side) and offset cells (before side)
    after_cells = []
    before_cells = []
    if vertical:
        x = edge_start[0]
        for y in range(edge_start[1], edge_end[1]):
            after_cells.append([x, y])
            before_cells.append([x + side[0], y + side[1]])
    else:
        y = edge_start[1]
        for x in range(edge_start[0], edge_end[0]):
            after_cells.append([x, y])
            before_cells.append([x + side[0], y + side[1]])
    
    cells = after_cells if is_after_side else before_cells
    crossings = seam["crossings_after"] if is_after_side else seam["crossings_before"]
    crossing_set = set(tuple(c) for c in crossings)
    
    terrain = get_terrain_tiles(seam["terrain"])
    
    blocking_cells = []
    crossing_cells_list = []
    transition_cells = []
    
    # Determine layer
    blocking_layer = "Ground"
    crossing_layer = "Ground"
    transition_layer = "Ground"
    if seam["terrain"] in ("school_wall", "road_hedge", "park_path", "road_station", "alley_path", "road_market"):
        blocking_layer = "Buildings"
    
    # All seam edge cells must be passable (crossing). Natural terrain goes in
    # transition cells (one cell further into each region).
    tile_idx = 0
    for cell in cells:
        local = world_to_local(cell, origin)
        if not is_cell_in_region(local, map_size):
            continue
        
        crossing_tile = terrain["crossing"][tile_idx % len(terrain["crossing"])]
        crossing_cells_list.append((local, crossing_layer, crossing_tile))
        tile_idx += 1
    
    # Transition tiles: one cell further into the region from each edge cell.
    # Determine perpendicular direction: for vertical seam, check left/right (x).
    # For horizontal seam, check up/down (y). Pick the cell inside this region.
    t_idx = 0
    for cell in cells:
        local = world_to_local(cell, origin)
        if not is_cell_in_region(local, map_size):
            continue
        
        # Find the cell perpendicular to seam that is inside this region
        behind = None
        if vertical:
            # Check left and right (x direction)
            for dx in [-1, 1]:
                candidate = [local[0] + dx, local[1]]
                if is_cell_in_region(candidate, map_size):
                    behind = candidate
                    break
        else:
            # Check up and down (y direction)
            for dy in [-1, 1]:
                candidate = [local[0], local[1] + dy]
                if is_cell_in_region(candidate, map_size):
                    behind = candidate
                    break
        
        if behind is not None:
            transition_tile = terrain["transition"][t_idx % len(terrain["transition"])]
            transition_cells.append((behind, transition_layer, transition_tile))
            t_idx += 1
    
    return [], crossing_cells_list, transition_cells


def main():
    world = load_json(WORLD_FILE)
    regions_def = world["regions"]
    
    # Load all area files
    area_data_map = {}
    for region_id in regions_def:
        path = os.path.join(PROJECT, region_id + ".json")
        if os.path.exists(path):
            area_data_map[region_id] = load_json(path)
        else:
            print(f"WARNING: {path} not found, skipping {region_id}")
    
    # Collect all modifications grouped by (region, layer, source, atlas)
    from collections import defaultdict
    grouped = defaultdict(list)
    
    for seam in SEAMS:
        region_ids = seam["regions"]
        terrain = get_terrain_tiles(seam["terrain"])
        print(f"\nSeam: {region_ids[0]} <-> {region_ids[1]} ({seam['terrain']})")
        
        for i, region_id in enumerate(region_ids):
            if region_id not in area_data_map:
                continue
            
            area_data = area_data_map[region_id]
            origin = regions_def[region_id]["origin"]
            map_size = area_data["map_size"]
            
            # Determine if this region is the "after" side or "before" side
            # Check if the edge cells fall within this region
            edge_start = seam["edge"][0]
            edge_cell_local = world_to_local(edge_start, origin)
            is_after_side = is_cell_in_region(edge_cell_local, map_size)
            
            blocking_cells, crossing_cells_list, transition_cells = apply_seam_to_region(
                area_data, region_id, origin, map_size, seam, is_after_side
            )
            
            side_name = "after" if is_after_side else "before"
            print(f"  {region_id} ({side_name} side): {len(blocking_cells)} blocking, {len(crossing_cells_list)} crossing, {len(transition_cells)} transition")
            
            for local, layer, tile in blocking_cells:
                sx, sy = tile[1], tile[2]
                grouped[(region_id, layer, tile[0], sx, sy)].append(local)
            
            for local, layer, tile in crossing_cells_list:
                sx, sy = tile[1], tile[2]
                grouped[(region_id, layer, tile[0], sx, sy)].append(local)
            
            for local, layer, tile in transition_cells:
                sx, sy = tile[1], tile[2]
                grouped[(region_id, layer, tile[0], sx, sy)].append(local)
    
    # Apply grouped modifications
    for (region_id, layer, source_id, sx, sy), cells in grouped.items():
        area_data = area_data_map[region_id]
        cells = sorted(set(tuple(c) for c in cells))
        cells = [list(c) for c in cells]
        
        # Remove existing cells for this source/atlas in this layer
        new_placements = []
        for placement in area_data["layers"].get(layer, []):
            if placement.get("source_id") == source_id and placement.get("atlas_coords") == [sx, sy]:
                continue
            new_placements.append(placement)
        
        new_placements.append({
            "type": "cells",
            "source_id": source_id,
            "atlas_coords": [sx, sy],
            "cells": cells
        })
        area_data["layers"][layer] = new_placements
    
    # Save all modified area files
    for region_id, area_data in area_data_map.items():
        path = os.path.join(PROJECT, region_id + ".json")
        save_json(path, area_data)
        print(f"\nSaved {path}")
    
    print("\nBoundary redesign complete.")


if __name__ == "__main__":
    main()
