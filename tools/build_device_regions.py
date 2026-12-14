"""Convert Natural Earth admin-1 data into the game's offline region table."""

import argparse
import json
import math
from pathlib import Path

from shapely.geometry import shape

CHINESE_REGIONS = {
    "CN-AH": "安徽省", "CN-BJ": "北京市", "CN-CQ": "重庆市", "CN-FJ": "福建省",
    "CN-GD": "广东省", "CN-GS": "甘肃省", "CN-GX": "广西壮族自治区", "CN-GZ": "贵州省",
    "CN-HA": "河南省", "CN-HB": "湖北省", "CN-HE": "河北省", "CN-HI": "海南省",
    "CN-HL": "黑龙江省", "CN-HN": "湖南省", "CN-JL": "吉林省", "CN-JS": "江苏省",
    "CN-JX": "江西省", "CN-LN": "辽宁省", "CN-NM": "内蒙古自治区", "CN-NX": "宁夏回族自治区",
    "CN-QH": "青海省", "CN-SC": "四川省", "CN-SD": "山东省", "CN-SH": "上海市",
    "CN-SN": "陕西省", "CN-SX": "山西省", "CN-TJ": "天津市", "CN-XJ": "新疆维吾尔自治区",
    "CN-XZ": "西藏自治区", "CN-YN": "云南省", "CN-ZJ": "浙江省",
}


def grid_ring(ring):
    points = []
    for x, y in ring.coords:
        point = (round(x * 1000), round(y * 1000))
        if not points or point != points[-1]:
            points.append(point)
    if points[0] == points[-1]:
        points.pop()
    return [coordinate for point in points for coordinate in point]


def build(source):
    rows = []
    features = json.loads(source.read_text(encoding="utf-8"))["features"]
    for feature in features:
        if not feature["geometry"]:
            continue
        properties = feature["properties"]
        name = CHINESE_REGIONS.get(properties.get("iso_3166_2"), "") or next(
            (value for key in ("name_zh", "name_en", "name")
             if isinstance(value := properties.get(key), str) and value not in ("", "-99")),
            "",
        )
        if not name:
            continue
        area = shape(feature["geometry"]).simplify(0.025, preserve_topology=True)
        if area.is_empty:
            continue
        polygons = area.geoms if area.geom_type == "MultiPolygon" else [area]
        min_x, min_y, max_x, max_y = area.bounds
        bounds = [math.floor(min_x * 1000), math.floor(min_y * 1000),
                  math.ceil(max_x * 1000), math.ceil(max_y * 1000)]
        rings = []
        for polygon in polygons:
            exterior = grid_ring(polygon.exterior)
            if len(exterior) >= 6:
                holes = [ring for interior in polygon.interiors if len(ring := grid_ring(interior)) >= 6]
                rings.append([exterior, *holes])
        if rings:
            rows.append((area.area, [name, bounds, rings]))
    rows.sort(key=lambda entry: entry[0])
    return [entry[1] for entry in rows]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    regions = build(args.source)
    args.output.write_text(json.dumps(regions, ensure_ascii=False, separators=(",", ":")) + "\n",
                           encoding="utf-8")
    print(f"Packed {len(regions)} regions into {args.output.stat().st_size} bytes.")
