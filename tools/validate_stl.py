#!/usr/bin/env python3
"""Validate a binary STL file written by VaseDesigner.

Checks, using only the Python standard library:
  * file size matches the facet count in the header
  * every facet normal is a unit vector pointing the same way as the geometry
  * no degenerate (zero area) facet
  * the mesh is watertight: every undirected edge is used by exactly 2 facets
  * the signed volume is positive (winding faces outwards)

Usage:
    python tools/validate_stl.py docs/samples/vase-default.stl
    python tools/validate_stl.py <file.stl> --json

Exit code 0 means PASS, 1 means FAIL, 2 means the file could not be read.
"""

import argparse
import json
import math
import os
import struct
import sys

HEADER_BYTES = 80
COUNT_BYTES = 4
FACET_BYTES = 50
UNIT_TOLERANCE = 1e-3
DEGENERATE_AREA = 1e-9


def read_binary_stl(path):
    size = os.path.getsize(path)
    with open(path, "rb") as handle:
        header = handle.read(HEADER_BYTES)
        if len(header) < HEADER_BYTES:
            raise ValueError("file lebih pendek dari 80 byte header")
        count_bytes = handle.read(COUNT_BYTES)
        if len(count_bytes) < COUNT_BYTES:
            raise ValueError("facet count tidak lengkap")
        facet_count = struct.unpack("<I", count_bytes)[0]
        body = handle.read()
    return header, facet_count, body, size


def parse_facets(body, facet_count):
    expected = facet_count * FACET_BYTES
    if len(body) != expected:
        raise ValueError(
            "ukuran body %d byte, seharusnya %d byte untuk %d facet"
            % (len(body), expected, facet_count)
        )
    facets = []
    for index in range(facet_count):
        chunk = body[index * FACET_BYTES:(index + 1) * FACET_BYTES]
        values = struct.unpack("<12fH", chunk)
        normal = values[0:3]
        v0 = values[3:6]
        v1 = values[6:9]
        v2 = values[9:12]
        attribute = values[12]
        facets.append((normal, v0, v1, v2, attribute))
    return facets


def subtract(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def norm(a):
    return math.sqrt(dot(a, a))


def vertex_key(v):
    # -0.0 and 0.0 compare and hash equally in Python, so exact keys are safe.
    return (v[0] + 0.0, v[1] + 0.0, v[2] + 0.0)


def validate(path):
    report = {
        "file": os.path.abspath(path),
        "pass": False,
        "facet_count": 0,
        "file_size": 0,
        "expected_size": 0,
        "bounds": None,
        "size_mm": None,
        "unique_edges": 0,
        "bad_edges": 0,
        "degenerate": 0,
        "bad_normals": 0,
        "non_finite": 0,
        "volume_mm3": 0.0,
        "problems": [],
    }

    header, facet_count, body, file_size = read_binary_stl(path)
    facets = parse_facets(body, facet_count)

    report["facet_count"] = facet_count
    report["file_size"] = file_size
    report["expected_size"] = HEADER_BYTES + COUNT_BYTES + facet_count * FACET_BYTES

    if file_size != report["expected_size"]:
        report["problems"].append(
            "ukuran file %d byte, seharusnya %d byte" % (file_size, report["expected_size"])
        )
    if facet_count == 0:
        report["problems"].append("file tidak berisi facet")

    edge_use = {}
    volume = 0.0
    min_v = [float("inf")] * 3
    max_v = [float("-inf")] * 3

    for (normal, v0, v1, v2, _attribute) in facets:
        for vertex in (v0, v1, v2):
            for axis in range(3):
                if not math.isfinite(vertex[axis]):
                    report["non_finite"] += 1
                else:
                    min_v[axis] = min(min_v[axis], vertex[axis])
                    max_v[axis] = max(max_v[axis], vertex[axis])

        edge1 = subtract(v1, v0)
        edge2 = subtract(v2, v0)
        face_normal = cross(edge1, edge2)
        area2 = norm(face_normal)

        if area2 / 2.0 < DEGENERATE_AREA:
            report["degenerate"] += 1
        else:
            normal_length = norm(normal)
            if abs(normal_length - 1.0) > UNIT_TOLERANCE:
                report["bad_normals"] += 1
            elif dot(normal, face_normal) < 0.0:
                # Normal points into the solid.
                report["bad_normals"] += 1

        # Signed volume via the divergence theorem.
        volume += dot(v0, cross(v1, v2)) / 6.0

        for start, end in ((v0, v1), (v1, v2), (v2, v0)):
            a = vertex_key(start)
            b = vertex_key(end)
            key = (a, b) if a <= b else (b, a)
            edge_use[key] = edge_use.get(key, 0) + 1

    report["unique_edges"] = len(edge_use)
    report["bad_edges"] = sum(1 for uses in edge_use.values() if uses != 2)
    report["volume_mm3"] = volume
    if facet_count:
        report["bounds"] = {
            "min": [round(min_v[0], 3), round(min_v[1], 3), round(min_v[2], 3)],
            "max": [round(max_v[0], 3), round(max_v[1], 3), round(max_v[2], 3)],
        }
        report["size_mm"] = [
            round(max_v[0] - min_v[0], 3),
            round(max_v[1] - min_v[1], 3),
            round(max_v[2] - min_v[2], 3),
        ]

    if report["non_finite"]:
        report["problems"].append("%d koordinat tidak finite" % report["non_finite"])
    if report["degenerate"]:
        report["problems"].append("%d facet degenerate" % report["degenerate"])
    if report["bad_normals"]:
        report["problems"].append("%d normal tidak unit / arah salah" % report["bad_normals"])
    if report["bad_edges"]:
        report["problems"].append(
            "%d edge tidak dipakai tepat 2 segitiga (mesh tidak watertight)" % report["bad_edges"]
        )
    if volume <= 0.0:
        report["problems"].append(
            "signed volume %0.3f mm^3 tidak positif (winding menghadap ke dalam)" % volume
        )

    report["pass"] = not report["problems"]
    report["header_text"] = header.rstrip(b"\x00 ").decode("ascii", "replace")
    return report


def print_report(report):
    print("STL validator - %s" % report["file"])
    print("  header        : %s" % report["header_text"])
    print("  facet count   : %d" % report["facet_count"])
    print("  file size     : %d byte (harus %d byte)" % (report["file_size"], report["expected_size"]))
    if report["bounds"]:
        print("  bounds min    : %s" % report["bounds"]["min"])
        print("  bounds max    : %s" % report["bounds"]["max"])
        print("  size (mm)     : %.3f x %.3f x %.3f"
              % (report["size_mm"][0], report["size_mm"][1], report["size_mm"][2]))
    print("  unique edges  : %d" % report["unique_edges"])
    print("  bad edges     : %d" % report["bad_edges"])
    print("  degenerate    : %d" % report["degenerate"])
    print("  bad normals   : %d" % report["bad_normals"])
    print("  non-finite    : %d" % report["non_finite"])
    print("  signed volume : %.3f mm^3" % report["volume_mm3"])
    if report["problems"]:
        for problem in report["problems"]:
            print("  PROBLEM: %s" % problem)
        print("RESULT: FAIL")
    else:
        print("RESULT: PASS")


def main(argv):
    parser = argparse.ArgumentParser(description="Validate a binary STL file.")
    parser.add_argument("stl", help="path to the .stl file")
    parser.add_argument("--json", action="store_true", help="print the report as JSON")
    args = parser.parse_args(argv)

    if not os.path.isfile(args.stl):
        print("ERROR: file tidak ditemukan: %s" % args.stl, file=sys.stderr)
        return 2

    try:
        report = validate(args.stl)
    except (ValueError, struct.error) as error:
        print("ERROR: %s" % error, file=sys.stderr)
        return 2

    if args.json:
        print(json.dumps(report, indent=2))
    else:
        print_report(report)
    return 0 if report["pass"] else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
