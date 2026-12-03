"""Generate the Dart/TypeScript image catalogs and the credits doc.

Source of truth: tools/heritage_images.json. That file is written by the
one-off uploader that pushes the curated Wikimedia Commons photos to Convex.
Re-run this script after adding or replacing an entry:

    python tools/generate_heritage_images.py
"""

from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MANIFEST = ROOT / "tools" / "heritage_images.json"
DART_OUT = ROOT / "lib" / "core" / "data" / "heritage_images.dart"
TS_OUT = ROOT / "server" / "src" / "common" / "data" / "heritage-images.ts"
CREDITS_OUT = ROOT / "docs" / "image-credits.md"

# Production database ids, in seed order. The id is the primary fallback key so
# images still resolve when the UI language changes the displayed name.
IDS = {
    "patan": 1,
    "kathmandu": 2,
    "bhaktapur": 3,
    "swayambhunath": 4,
    "boudhanath": 5,
    "pashupatinath": 6,
    "changu": 7,
    "indra-jatra": 1,
    "dashain": 2,
    "shivapuri": 1,
    "nagarkot": 2,
    "poon-hill": 3,
    "langtang": 4,
    "abc": 5,
    "ebc": 6,
}

KIND_NAMES = {
    "site": "site",
    "event": "event",
    "trek": "trek",
    "gem": "gem",
}


def load_images() -> list[dict]:
    data = json.loads(MANIFEST.read_text(encoding="utf-8"))
    return data["images"]


def dart_map(entries: list[dict], key_type: str) -> str:
    lines = []
    for entry in entries:
        key = IDS[entry["key"]] if key_type == "int" else entry["match"][0]
        if key_type == "int":
            lines.append(f"  {key}: '{entry['url']}',")
        else:
            lines.append(f"  {dart_string(key)}: '{entry['url']}',")
    return "\n".join(lines)


def dart_string(value: str) -> str:
    return "'" + value.replace("\\", "\\\\").replace("'", "\\'") + "'"


def ts_string(value: str) -> str:
    return "'" + value.replace("\\", "\\\\").replace("'", "\\'") + "'"


def write_dart(images: list[dict]) -> None:
    def by_kind(kind: str) -> list[dict]:
        return [image for image in images if image["kind"] == kind]

    sites = by_kind("site")
    events = by_kind("event")
    treks = by_kind("trek")
    gems = by_kind("gem")

    source = f"""// GENERATED FILE - do not edit by hand.
// Source: tools/heritage_images.json
// Regenerate: python tools/generate_heritage_images.py
//
// These are the curated fallback photos for seeded heritage content. The API
// stores the same Convex URLs in the database once photos are uploaded, so the
// network value always wins; these maps only fill rows that have no photo yet.

abstract final class HeritageImages {{
  static const Map<int, String> _siteById = {{
{dart_map(sites, "int")}
  }};

  static const Map<int, String> _eventById = {{
{dart_map(events, "int")}
  }};

  static const Map<int, String> _trekById = {{
{dart_map(treks, "int")}
  }};

  static const Map<String, String> _siteByName = {{
{dart_map(sites, "str")}
  }};

  static const Map<String, String> _eventByName = {{
{dart_map(events, "str")}
  }};

  static const Map<String, String> _trekByName = {{
{dart_map(treks, "str")}
  }};

  static const Map<String, String> _gemByCategory = {{
{dart_map(gems, "str")}
  }};

  static String? forSiteId(int id) => _siteById[id];

  static String? forEventId(int id) => _eventById[id];

  static String? forTrekId(int id) => _trekById[id];

  static String? forSiteName(String name) => _lookup(_siteByName, name);

  static String? forEventName(String name) => _lookup(_eventByName, name);

  static String? forTrekName(String name) => _lookup(_trekByName, name);

  static String? forGemCategory(String category) =>
      _gemByCategory[category.trim().toLowerCase()];

  static String? _lookup(Map<String, String> table, String name) {{
    final wanted = _normalize(name);
    if (wanted.isEmpty) return null;
    for (final entry in table.entries) {{
      if (_normalize(entry.key) == wanted) return entry.value;
    }}
    return null;
  }}

  static String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
}}
"""
    DART_OUT.parent.mkdir(parents=True, exist_ok=True)
    DART_OUT.write_text(source, encoding="utf-8")

    def ts_map(entries: list[dict]) -> str:
        lines = []
        for entry in entries:
            lines.append(f"  {ts_string(entry['match'][0])}: {ts_string(entry['url'])},")
        return "\n".join(lines)

    ts = f"""// GENERATED FILE - do not edit by hand.
// Source: tools/heritage_images.json
// Regenerate: python tools/generate_heritage_images.py

const SITE_IMAGES: Record<string, string> = {{
{ts_map(sites)}
}};

const EVENT_IMAGES: Record<string, string> = {{
{ts_map(events)}
}};

const TREK_IMAGES: Record<string, string> = {{
{ts_map(treks)}
}};

export function heritageImageForSite(name: string): string | null {{
  return SITE_IMAGES[name] ?? null;
}}

export function heritageImageForEvent(name: string): string | null {{
  return EVENT_IMAGES[name] ?? null;
}}

export function heritageImageForTrek(name: string): string | null {{
  return TREK_IMAGES[name] ?? null;
}}
"""
    TS_OUT.parent.mkdir(parents=True, exist_ok=True)
    TS_OUT.write_text(ts, encoding="utf-8")


def write_credits(images: list[dict]) -> None:
    kind_labels = {
        "site": "Heritage sites",
        "event": "Festivals",
        "trek": "Trekking routes",
        "gem": "Hidden-gem category fallbacks",
    }
    lines = [
        "# Image credits",
        "",
        "All photos below are hosted in Convex file storage and served over HTTPS.",
        "They were downloaded from Wikimedia Commons and resized for mobile use.",
        "",
        "Most are licensed under Creative Commons Attribution-ShareAlike (CC BY-SA),",
        "which requires attribution and share-alike when the photo is reused. Keep this",
        "file with the project when you redistribute the app. If a source page is",
        "offline, the file name in the table still identifies the original.",
        "",
    ]
    for kind, label in kind_labels.items():
        entries = [image for image in images if image["kind"] == kind]
        if not entries:
            continue
        lines.extend([f"## {label}", "", "| Used for | Photo | Author | License | Source |", "| --- | --- | --- | --- | --- |"])
        for entry in entries:
            used_for = ", ".join(entry["match"])
            title = entry["title"].replace("|", "\\|")
            author = (entry["author"] or "Unknown").replace("|", "\\|")
            license_name = entry["license"] or "See source"
            source = entry["source"] or ""
            lines.append(f"| {used_for} | {title} | {author} | {license_name} | [Commons]({source}) |")
        lines.append("")
    CREDITS_OUT.parent.mkdir(parents=True, exist_ok=True)
    CREDITS_OUT.write_text("\n".join(lines), encoding="utf-8")


def main() -> None:
    images = load_images()
    write_dart(images)
    write_credits(images)
    print(f"Wrote {DART_OUT}")
    print(f"Wrote {TS_OUT}")
    print(f"Wrote {CREDITS_OUT}")


if __name__ == "__main__":
    main()
