#!/usr/bin/env python3
"""Fast offline validator for Sakeenah data files, plists, assets, and basic Swift hygiene."""
import json
import os
import plistlib
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "Sakeenah" / "Resources" / "Data"


def fail(msg: str) -> None:
    print(f"ERROR: {msg}", file=sys.stderr)
    sys.exit(1)


def validate_json_data() -> None:
    manifest_path = DATA_DIR / "categories.json"
    if not manifest_path.is_file():
        fail(f"Missing {manifest_path}")

    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    categories = manifest.get("categories", [])
    if len(categories) < 5:
        fail("Expected at least 5 Adhkar categories")

    seen_cat_ids = set()
    seen_item_ids = set()
    total_items = 0

    for cat in categories:
        for req in ("id", "title", "subtitle", "icon", "colorHex", "fileName"):
            if not cat.get(req):
                fail(f"Category missing required field '{req}': {cat}")
        if cat["id"] in seen_cat_ids:
            fail(f"Duplicate category id: {cat['id']}")
        seen_cat_ids.add(cat["id"])

        items_path = DATA_DIR / f"{cat['fileName']}.json"
        if not items_path.is_file():
            fail(f"Missing category dataset file: {items_path}")

        items = json.loads(items_path.read_text(encoding="utf-8"))
        if not isinstance(items, list) or not items:
            fail(f"Category file must be a non-empty list: {items_path}")

        for item in items:
            for req in ("id", "title", "text", "count", "virtue", "source", "referenceLabel", "isQuran"):
                if req not in item:
                    fail(f"Item in {items_path.name} missing '{req}': {item}")
            if item["id"] in seen_item_ids:
                fail(f"Duplicate dhikr item id: {item['id']}")
            seen_item_ids.add(item["id"])
            if not isinstance(item["count"], int) or item["count"] < 1:
                fail(f"Invalid repetition count for {item['id']}: {item['count']}")
            if not isinstance(item["isQuran"], bool):
                fail(f"isQuran must be boolean for {item['id']}")
            if not item["text"].strip():
                fail(f"Empty text for {item['id']}")
            total_items += 1

    print(f"OK: {len(categories)} categories, {total_items} Adhkar items validated.")

    asma_path = DATA_DIR / "asmaul_husna.json"
    asma = json.loads(asma_path.read_text(encoding="utf-8"))
    if len(asma) != 99:
        fail(f"Expected exactly 99 Names of Allah, got {len(asma)}")
    ids = [entry["id"] for entry in asma]
    if ids != list(range(1, 100)):
        fail("asmaul_husna.json IDs must be sequential 1..99")
    for entry in asma:
        if not entry.get("name", "").strip() or not entry.get("meaning", "").strip():
            fail(f"Empty name/meaning in asmaul_husna.json: {entry}")
    print("OK: 99 Names of Allah validated.")


def validate_plists() -> None:
    for rel in ("Config/Info.plist", "Config/Widget-Info.plist"):
        p = ROOT / rel
        if not p.is_file():
            fail(f"Missing plist: {p}")
        with p.open("rb") as f:
            data = plistlib.load(f)
        if not isinstance(data, dict) or "CFBundleIdentifier" not in data:
            fail(f"Invalid plist structure: {p}")
    print("OK: Info.plist files valid XML property lists.")


def validate_app_icon() -> None:
    icon = ROOT / "Sakeenah" / "Resources" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon.png"
    if not icon.is_file():
        fail(f"Missing AppIcon: {icon}")
    raw = icon.read_bytes()
    if raw[:8] != b"\x89PNG\r\n\x1a\n":
        fail("AppIcon.png is not a valid PNG")
    width, height, bit_depth, color_type = struct.unpack(">IIBB", raw[16:26])
    if (width, height) != (1024, 1024):
        fail(f"AppIcon.png must be 1024x1024, got {width}x{height}")
    # PNG color_type 2 == RGB (no alpha channel — required by App Store Connect)
    if color_type != 2:
        fail(f"AppIcon.png must be RGB without alpha (color_type=2), got {color_type}")
    print(f"OK: AppIcon.png is {width}x{height} RGB ({len(raw)} bytes, no alpha).")


def validate_swift_braces_and_assets() -> None:
    swift_files = list(ROOT.glob("Sakeenah/**/*.swift")) + list(ROOT.glob("Shared/**/*.swift")) + list(ROOT.glob("SakeenahWidget/**/*.swift")) + list(ROOT.glob("SakeenahTests/**/*.swift"))
    if not swift_files:
        fail("No Swift source files found")

    main_count = 0
    for sf in swift_files:
        text = sf.read_text(encoding="utf-8")
        # Lightweight delimiter sanity check (ignoring strings and comments)
        in_str = False
        in_line_comment = False
        in_block_comment = False
        escape = False
        stack = []
        i = 0
        n = len(text)
        while i < n:
            ch = text[i]
            nxt = text[i + 1] if i + 1 < n else ""
            if in_line_comment:
                if ch == "\n":
                    in_line_comment = False
            elif in_block_comment:
                if ch == "*" and nxt == "/":
                    in_block_comment = False
                    i += 1
            elif in_str:
                if escape:
                    escape = False
                elif ch == "\\":
                    escape = True
                elif ch == '"':
                    in_str = False
            else:
                if ch == "/" and nxt == "/":
                    in_line_comment = True
                    i += 1
                elif ch == "/" and nxt == "*":
                    in_block_comment = True
                    i += 1
                elif ch == '"':
                    in_str = True
                elif ch in "{([":
                    stack.append(ch)
                elif ch in "})]":
                    pairs = {"}": "{", ")": "(", "]": "["}
                    if not stack or stack[-1] != pairs[ch]:
                        fail(f"Unbalanced delimiter '{ch}' in {sf.relative_to(ROOT)} near index {i}")
                    stack.pop()
            i += 1
        if stack:
            fail(f"Unclosed delimiters {stack} in {sf.relative_to(ROOT)}")
        if "@main" in text:
            main_count += 1

    if main_count != 2:
        fail(f"Expected exactly 2 @main entry points (app + widget), found {main_count}")

    for asset_json in ROOT.glob("**/*.xcassets/**/Contents.json"):
        json.loads(asset_json.read_text(encoding="utf-8"))

    print(f"OK: {len(swift_files)} Swift files balanced and 2 @main entry points verified.")


def main() -> None:
    validate_json_data()
    validate_plists()
    validate_app_icon()
    validate_swift_braces_and_assets()
    print("ALL CHECKS PASSED.")


if __name__ == "__main__":
    main()
