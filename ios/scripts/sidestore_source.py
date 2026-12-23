#!/usr/bin/env python3
"""Write the SideStore/AltStore source (source.json) for a new build of «Книжный квест».

The newest build goes first; older entries from the previous source are kept (up to KEEP), so SideStore can
offer the update and the release history matches the GitHub releases that are still there.
"""

import argparse
import json
from pathlib import Path

KEEP = 10
BUNDLE_ID = "app.readingquest.ios"
DESCRIPTION = (
    "Игровой дневник чтения: записывай прочитанные книги и авторов, получай опыт, уровни, недельные квесты, "
    "серию, редкость авторов и медали."
)


def build_source(previous: dict, *, repo: str, version: str, build: str, date: str, url: str, size: int,
                 notes: str) -> dict:
    icon = f"https://raw.githubusercontent.com/{repo}/main/ios/ReadingQuest/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
    entry = {
        "version": version,
        "buildVersion": build,
        "date": date,
        "localizedDescription": notes,
        "downloadURL": url,
        "size": size,
        "minOSVersion": "17.0",
    }
    old = [
        v
        for app in previous.get("apps", [])
        if app.get("bundleIdentifier") == BUNDLE_ID
        for v in app.get("versions", [])
        if v.get("buildVersion") != build
    ]
    versions = [entry, *old][:KEEP]
    return {
        "name": "Книжный квест",
        "identifier": "app.readingquest.source",
        "subtitle": "Сборки из репозитория",
        "website": f"https://github.com/{repo}",
        "iconURL": icon,
        "tintColor": "7C5CFF",
        "apps": [
            {
                "name": "Книжный квест",
                "bundleIdentifier": BUNDLE_ID,
                "developerName": repo.split("/")[0],
                "subtitle": "Игровой дневник чтения",
                "localizedDescription": DESCRIPTION,
                "iconURL": icon,
                "tintColor": "7C5CFF",
                "category": "lifestyle",
                "screenshots": [],
                "versions": versions,
                # Legacy fields for older SideStore/AltStore clients: the newest version.
                "version": version,
                "versionDate": date,
                "versionDescription": notes,
                "downloadURL": url,
                "size": size,
                "appPermissions": {"entitlements": [], "privacy": {}},
            }
        ],
        "news": [],
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--previous", type=Path, help="previous source.json (may be missing)")
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--repo", required=True, help="owner/name")
    parser.add_argument("--version", required=True)
    parser.add_argument("--build", required=True)
    parser.add_argument("--date", required=True, help="ISO 8601")
    parser.add_argument("--url", required=True, help="download URL of the .ipa")
    parser.add_argument("--ipa", type=Path, required=True, help="the .ipa, for its size")
    parser.add_argument("--notes", default="")
    args = parser.parse_args()

    previous = {}
    if args.previous and args.previous.is_file():
        try:
            previous = json.loads(args.previous.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            previous = {}
    source = build_source(previous, repo=args.repo, version=args.version, build=args.build, date=args.date,
                          url=args.url, size=args.ipa.stat().st_size, notes=args.notes)
    args.out.write_text(json.dumps(source, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
