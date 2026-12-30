"""Compile region-local walking routes from clear tile centres, no runtime path queries."""
import argparse
import base64
import json
from collections import deque
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]/"data/world"
CHUNKS = ROOT/"chunks"
# Activity sites have paired spots along their first segment. Other routes follow pavements.
PATHS = {
    "neighborhood": [
        ("neighbors", (5,12),(4,9),(4,6)), ("walk",(5,10),(5,18),(8,18),(8,12)),
        ("stall",(8,9),(8,6),(6,6)), ("walk",(14,19),(8,19),(8,22),(11,22)),
        ("walk",(1,22),(12,22)), ("neighbors",(14,22),(22,22),(22,18)),
        ("walk",(14,13),(19,13),(19,18),(22,18),(22,10)), ("walk",(22,9),(30,9)),
        ("walk",(27,14),(27,19),(25,19)), ("stall",(32,19),(36,18),(39,18)),
        ("walk",(34,9),(35,9),(35,6)), ("walk",(40,9),(47,9)),
        ("walk",(37,22),(39,22),(39,19)), ("neighbors",(31,26),(38,26),(36,30)),
        ("walk",(8,30),(8,22),(5,22),(5,30))],
    "cho": [
        ("walk",(2,12),(8,12),(8,16)), ("neighbors",(2,6),(7,6),(7,2)),
        ("walk",(15,2),(16,6),(23,6)), ("walk",(30,4),(29,10),(22,10)),
        ("stall",(33,11),(40,11),(43,13)), ("walk",(44,14),(38,14),(38,19)),
        ("walk",(37,26),(37,21),(32,19)), ("walk",(6,16),(6,20),(14,20)),
        ("neighbors",(15,18),(23,18),(27,19)), ("walk",(5,25),(4,21),(10,21)),
        ("walk",(20,14),(25,14),(25,19)), ("stall",(37,3),(43,3))],
    "truong_hoc": [
        ("pupils",(13,6),(19,6),(19,9),(19,17)), ("walk",(28,6),(20,6),(12,6)),
        ("pupils",(3,9),(12,9),(18,9)), ("walk",(9,1),(9,6),(3,6)),
        ("pupils",(7,10),(7,14),(14,14),(14,20)), ("stall",(19,15),(19,23),(13,24)),
        ("walk",(23,9),(32,9)), ("pupils",(22,10),(22,16)),
        ("gate",(22,22),(22,18)), ("yard",(25,23),(30,23)), ("yard",(30,25),(25,25)),
        ("pupils",(22,24),(22,30)), ("walk",(18,25),(19,30))],
    "cong_vien": [
        ("runner",(20,1),(20,8),(20,9)), ("walk",(22,1),(22,9),(19,9)),
        ("neighbors",(11,10),(11,11),(14,11)), ("runner",(26,10),(32,10)),
        ("walk",(23,13),(32,13)), ("play",(11,14),(16,14)), ("play",(21,17),(25,17)),
        ("runner",(7,8),(7,3),(12,3)), ("relax",(17,6),(14,6)),
        ("relax",(25,8),(28,8)), ("play",(3,17),(9,17)), ("runner",(12,19),(20,19),(22,22)),
        ("relax",(26,20),(31,20))],
    "trung_tam": [
        ("walk",(1,10),(5,10),(5,2)), ("walk",(8,1),(8,10),(17,10)),
        ("office",(10,8),(19,8)), ("office",(13,13),(18,13),(18,10),(26,10)),
        ("walk",(1,13),(8,13),(8,14)), ("neighbors",(20,13),(28,13)),
        ("stall",(27,15),(24,15),(24,18)), ("office",(29,5),(30,10)),
        ("walk",(35,1),(36,8),(45,9)), ("office",(32,11),(32,13),(40,13)),
        ("walk",(28,17),(30,17),(31,21))],
    "ben_xe": [
        ("luggage",(37,1),(37,6),(33,6),(33,11)), ("office",(33,5),(33,9)),
        ("luggage",(1,18),(8,18),(8,14),(14,14)), ("walk",(10,18),(21,18)),
        ("luggage",(21,18),(30,18)), ("walk",(1,20),(12,20)), ("luggage",(9,21),(22,21)),
        ("stall",(21,22),(32,22)), ("luggage",(15,26),(24,26),(32,26)),
        ("office",(36,27),(37,21))],
    "canh_dong": [
        ("farmer",(10,24),(10,16),(17,16)), ("farmer",(12,13),(21,13),(25,13)),
        ("walk",(22,16),(32,16)), ("farmer",(13,14),(17,14),(21,14)),
        ("farmer",(19,16),(23,16))],
    "ngoai_o": [
        ("farmer",(5,10),(15,10),(15,15)), ("walk",(22,3),(22,13)),
        ("walk",(1,15),(13,15)), ("farmer",(2,22),(8,22),(8,18)),
        ("walk",(19,19),(19,26)), ("neighbors",(29,16),(39,16),(41,20)),
        ("farmer",(28,21),(35,21)), ("walk",(33,13),(44,13))],
    "bo_song": [
        ("walk",(9,24),(9,16),(16,16)), ("neighbors",(1,13),(11,13)),
        ("runner",(1,16),(9,16)), ("walk",(5,9),(8,9),(8,10)),
        ("relax",(30,15),(35,15)), ("river",(36,16),(40,16)),
        ("walk",(12,9),(19,9),(18,12)), ("runner",(25,14),(26,16))]
}


def compile_routes():
    data = json.loads((CHUNKS/"index.json").read_text(encoding="utf8"))
    surface = base64.b64decode(data["minimap"])
    ox,oy = map(int,data["bounds"]["origin"])
    width = int(data["bounds"]["size"][0])
    blocked = set()
    for entry in data["chunks"]:
        chunk = json.loads((CHUNKS/entry["file"]).read_text(encoding="utf8"))
        u,v = chunk["origin_tile"]
        for layer in ("Buildings","Props"):
            for x,y,*_ in chunk["layers"].get(layer,[]):
                blocked.add((x+u,y+v))
    result = {}
    for region,routes in PATHS.items():
        meta = data["regions"][region]
        sx,sy = map(int,meta["origin"])
        w,h = map(int,meta["size"])
        rows = []
        for role,*stops in routes:
            paths = {2,4}
            if region=="cong_vien" or role=="river":
                paths.add(1)
            cells = {(x,y) for x in range(w) for y in range(h)
                     if surface[(y+sy-oy)*width+x+sx-ox] in paths and (x+sx,y+sy) not in blocked}
            def nearest(p):
                return min(cells,key=lambda q: ((q[0]-p[0])**2+(q[1]-p[1])**2,q))
            route = [nearest(stops[0])]
            for stop in stops[1:]:
                dest = nearest(stop)
                queue = deque([route[-1]])
                parent = {route[-1]:None}
                while queue and dest not in parent:
                    x,y = queue.popleft()
                    for q in ((x+1,y),(x-1,y),(x,y-1),(x,y+1)):
                        if q in cells and q not in parent:
                            parent[q]=(x,y)
                            queue.append(q)
                if dest not in parent:
                    raise ValueError((region,role,stops,dest))
                tail = []
                while dest != route[-1]:
                    tail.append(dest)
                    dest = parent[dest]
                route.extend(reversed(tail))
            assert len(route)>1
            xy = [[x*32+16,y*32+16] for x,y in route]
            crosses = [i for i,(x,y) in enumerate(route)
                       if surface[(y+sy-oy)*width+x+sx-ox]==4]
            if 0 in crosses or len(route)-1 in crosses:
                raise ValueError((region,role,"cannot pause on a crossing",stops))
            rows.append(dict(role=role,points=xy,crossings=crosses))
        result[region]=rows
    return result


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check",action="store_true")
    routes=compile_routes()
    path=ROOT/"pedestrian_routes.json"
    body="{\n"+",\n".join('  "' + key + '": [\n    ' + ",\n    ".join(json.dumps(row,separators=(",",":")) for row in rows) + "\n  ]" for key,rows in routes.items())+"\n}\n"
    if parser.parse_args().check:
        assert path.read_text(encoding="utf8")==body, "Stale walking routes"
    else:
        path.write_text(body,encoding="utf8",newline="\n")
    print(sum(map(len,routes.values())),"routes in",len(routes),"regions")
