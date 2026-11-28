import logging
import re
import xml.etree.ElementTree as ET
from pathlib import Path

log = logging.getLogger("import")

CAMPAIGN_FILE = "campaigns.json"
CAMPAIGN_FORMAT = 1
CAMPAIGN_GLOB = "Campaign/*/*.xml"
SKIPPED_PREFIX = "homecity"
LOAD_FOLDERS = ["art/ui/load_screen/", "art/ui/singleplayer/"]


def _child(element, tag):
    tag = tag.lower()
    for child in element:
        if child.tag.lower() == tag:
            return child
    return None


def _text(element, tag, default=""):
    child = _child(element, tag)
    return (child.text or "").strip() if child is not None and child.text else default


def _localized(element, strings, tag):
    string_id = _text(element, tag + "StringID")
    return strings.get(string_id) or _text(element, tag)


def read(root, strings, texture, known_maps):
    campaigns = []
    for path in sorted(Path(root).glob(CAMPAIGN_GLOB)):
        if path.name.lower().startswith(SKIPPED_PREFIX):
            continue
        try:
            document = ET.fromstring(re.sub(r"^﻿", "", path.read_text(encoding="utf-8", errors="replace")))
        except ET.ParseError as error:
            log.warning("campaign %s skipped: %s", path.name, error)
            continue
        nodes = []
        for node in document:
            if node.tag.lower() != "campaignnode":
                continue
            filename = _text(node, "Filename").replace("\\", "/")
            key = filename.rsplit("/", 1)[-1].lower()
            image = _text(node, "LoadImage")
            nodes.append({
                "map": key,
                "title": _localized(node, strings, "DisplayName") or key,
                "act": int(_text(node, "Act", "1") or 1),
                "cinematic": _text(node, "Cinematic", "0") == "1",
                "visible": _text(node, "Visible", "1") != "0",
                "converted": key in known_maps,
                "story": strings.get(_text(node, "LoadTextID")) or "",
                "image": texture(image) if image else None,
                "no_home_city": _text(node, "NoHCAccess", "0") == "1",
            })
        if not nodes:
            continue
        campaigns.append({"id": path.stem.lower(), "title": _localized(document, strings, "DisplayName") or path.stem,
                          "rollover": _localized(document, strings, "Rollover"), "folder": path.parent.name, "nodes": nodes})
    log.info("campaign %d campaigns, %d scenarios", len(campaigns), sum(len(entry["nodes"]) for entry in campaigns))
    return {"format": CAMPAIGN_FORMAT, "campaigns": campaigns}
