#!/usr/bin/env python3
"""
Fetches permissively licensed (CC0 / Public Domain / CC-BY / CC-BY-SA) real
photographs from Wikimedia Commons / Wikipedia for every species in
`lib/data/seed/plant_encyclopedia.dart`, center-crops them to 512x512 WebP,
and writes attribution records to `assets/plants/CREDITS.md`.
"""

from __future__ import annotations

import html
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ENCYCLOPEDIA_PATH = ROOT / "lib" / "data" / "seed" / "plant_encyclopedia.dart"
OUT_DIR = ROOT / "assets" / "plants"
CREDITS_PATH = OUT_DIR / "CREDITS.md"
MANIFEST_JSON = OUT_DIR / ".fetch_metadata.json"

USER_AGENT = "LeafiaBotanicalApp/1.0 (https://github.com/Dr-Lepic/Leafia; offline-reference-photos)"

REJECT_TITLE_TOKENS = (
    "map",
    "range",
    "distribution",
    "herbarium",
    "specimen",
    "illustration",
    "drawing",
    "sketch",
    "diagram",
    "sturm",
    "köhler",
    "kohler",
    "curtis",
    "plate",
    "stamp",
    "coin",
    "logo",
    "icon",
    "pollen",
    "microscop",
    "cross_section",
    "cross-section",
    "anatom",
    "MHNT",
    "Kew_",
    "Botanical_Magazine",
    "Flora_von_Deutschland",
    "Blanco",
    "book",
    "engraving",
    "woodcut",
    "painting",
    "watercolor",
    "flag",
    "coat_of_arms",
    "signature",
    "portrait",
    "house",
    "building",
    "garden_plan",
    "disease",
    "pest",
    "aphid",
    "mealybug",
    "fungus",
    "rot",
    "dead",
    "dried",
    "seed_pod",
    "seeds",
)

ALLOWED_LICENSE_PREFIXES = (
    "cc0",
    "public domain",
    "pd",
    "cc by",
    "cc-by",
    "gfdl",
    "attribution",
    "wtfpl",
    "fal",
)

# Custom search hints for cultivars or tricky common names so photos match
# the exact cultivar/houseplant look users recognize.
CUSTOM_QUERIES: dict[str, list[str]] = {
    "marble_queen_pothos": ["Epipremnum aureum Marble Queen", "Marble Queen pothos"],
    "neon_pothos": ["Epipremnum aureum Neon", "Neon pothos"],
    "njoy_pothos": ["Epipremnum aureum N'Joy", "Epipremnum aureum Njoy"],
    "satin_pothos": ["Scindapsus pictus Argyraeus", "Scindapsus pictus"],
    "cebu_blue_pothos": ["Epipremnum pinnatum Cebu Blue", "Epipremnum pinnatum"],
    "manjula_pothos": ["Epipremnum aureum Manjula", "Epipremnum aureum Happy Leaf"],
    "raven_zz": ["Zamioculcas zamiifolia Raven", "Zamioculcas zamiifolia black"],
    "pink_princess_philodendron": ["Philodendron erubescens Pink Princess", "Philodendron Pink Princess"],
    "birkin_philodendron": ["Philodendron Birkin", "Philodendron rojo congo birkin"],
    "brasil_philodendron": ["Philodendron hederaceum Brasil", "Philodendron Brasil"],
    "monstera_thai_constellation": ["Monstera deliciosa Thai Constellation", "Monstera deliciosa variegata"],
    "monstera_peru": ["Monstera karstenianum", "Monstera sp. Peru"],
    "monstera_siltepecana": ["Monstera siltepecana"],
    "pinstripe_calathea": ["Goeppertia ornata", "Calathea ornata"],
    "rattlesnake_plant": ["Goeppertia insignis", "Calathea lancifolia"],
    "medallion_calathea": ["Goeppertia veitchiana", "Calathea medallion", "Calathea veitchiana"],
    "orbifolia_calathea": ["Goeppertia orbifolia", "Calathea orbifolia"],
    "white_fusion_calathea": ["Goeppertia lietzei", "Calathea white fusion", "Calathea lietzei"],
    "peacock_plant": ["Goeppertia makoyana", "Calathea makoyana"],
    "prayer_plant": ["Maranta leuconeura erythroneura", "Maranta leuconeura"],
    "lemon_lime_maranta": ["Maranta leuconeura Lemon Lime", "Maranta leuconeura kerchoveana"],
    "stromanthe_triostar": ["Stromanthe thalia Triostar", "Stromanthe sanguinea"],
    "ctenanthe_burle_marxii": ["Ctenanthe burle-marxii", "Ctenanthe"],
    "rubber_plant": ["Ficus elastica"],
    "ruby_rubber_plant": ["Ficus elastica Tineke", "Ficus elastica Ruby", "Ficus elastica variegata"],
    "fiddle_leaf_fig": ["Ficus lyrata"],
    "audrey_ficus": ["Ficus benghalensis", "Ficus benghalensis Audrey"],
    "weeping_fig": ["Ficus benjamina"],
    "creeping_fig": ["Ficus pumila"],
    "string_of_pearls": ["Curio rowleyanus", "Senecio rowleyanus"],
    "string_of_hearts": ["Ceropegia woodii"],
    "string_of_bananas": ["Curio radicans", "Senecio radicans"],
    "string_of_turtles": ["Peperomia prostrata"],
    "watermelon_peperomia": ["Peperomia argyreia"],
    "ripple_peperomia": ["Peperomia caperata"],
    "baby_rubber_plant": ["Peperomia obtusifolia"],
    "chinese_money_plant": ["Pilea peperomioides"],
    "aluminum_plant": ["Pilea cadierei"],
    "friendship_plant": ["Pilea involucrata"],
    "polka_dot_plant": ["Hypoestes phyllostachya"],
    "nerve_plant": ["Fittonia albivenis"],
    "inch_plant": ["Tradescantia zebrina"],
    "nanouk_tradescantia": ["Tradescantia nanouk", "Tradescantia albiflora"],
    "purple_heart": ["Tradescantia pallida"],
    "syngonium_arrowhead": ["Syngonium podophyllum"],
    "pink_syngonium": ["Syngonium podophyllum Neon Robusta", "Syngonium pink"],
    "alocasia_polly": ["Alocasia amazonica", "Alocasia Polly"],
    "alocasia_frydek": ["Alocasia micholitziana", "Alocasia Frydek"],
    "alocasia_dragon_scale": ["Alocasia baginda", "Alocasia Dragon Scale"],
    "alocasia_black_velvet": ["Alocasia reginula", "Alocasia Black Velvet"],
    "alocasia_zebrina": ["Alocasia zebrina"],
    "anthurium_clarinervium": ["Anthurium clarinervium"],
    "anthurium_flamingo": ["Anthurium andraeanum"],
    "aglaonema_silver_bay": ["Aglaonema Silver Bay", "Aglaonema commutatum"],
    "aglaonema_red_siam": ["Aglaonema Siam Aurora", "Aglaonema red"],
    "dieffenbachia_camille": ["Dieffenbachia seguine", "Dieffenbachia Camille"],
    "cast_iron_plant": ["Aspidistra elatior"],
    "parlor_palm": ["Chamaedorea elegans"],
    "areca_palm": ["Dypsis lutescens", "Chrysalidocarpus lutescens"],
    "kentia_palm": ["Howea forsteriana"],
    "majesty_palm": ["Ravenea rivularis"],
    "ponytail_palm": ["Beaucarnea recurvata"],
    "bird_of_paradise": ["Strelitzia nicolai", "Strelitzia reginae"],
    "money_tree": ["Pachira aquatica"],
    "corn_plant": ["Dracaena fragrans"],
    "dragon_tree": ["Dracaena marginata", "Dracaena reflexa"],
    "lucky_bamboo": ["Dracaena sanderiana"],
    "whale_fin_sansevieria": ["Dracaena masoniana", "Sansevieria masoniana"],
    "cylindrical_snake_plant": ["Dracaena angolensis", "Sansevieria cylindrica"],
    "moonshine_snake_plant": ["Dracaena trifasciata Moonshine", "Sansevieria Moonshine"],
    "boston_fern": ["Nephrolepis exaltata"],
    "maidenhair_fern": ["Adiantum raddianum", "Adiantum capillus-veneris"],
    "birds_nest_fern": ["Asplenium nidus"],
    "staghorn_fern": ["Platycerium bifurcatum"],
    "blue_star_fern": ["Phlebodium aureum"],
    "asparagus_fern": ["Asparagus setaceus"],
    "hoya_carnosa": ["Hoya carnosa"],
    "hoya_krimson_queen": ["Hoya carnosa Tricolor", "Hoya carnosa variegata"],
    "hoya_kerrii": ["Hoya kerrii"],
    "hoya_linearis": ["Hoya linearis"],
    "hoya_australis": ["Hoya australis"],
    "christmas_cactus": ["Schlumbergera truncata", "Schlumbergera"],
    "bunny_ears_cactus": ["Opuntia microdasys"],
    "burros_tail": ["Sedum morganianum"],
    "echeveria_elegans": ["Echeveria elegans"],
    "zebra_haworthia": ["Haworthiopsis attenuata", "Haworthia fasciata"],
    "aloe_vera": ["Aloe vera"],
    "panda_plant": ["Kalanchoe tomentosa"],
    "flaming_katy": ["Kalanchoe blossfeldiana"],
    "african_violet": ["Streptocarpus ionanthus", "Saintpaulia ionantha"],
    "moth_orchid": ["Phalaenopsis aphrodite", "Phalaenopsis"],
    "bromeliad_guzmania": ["Guzmania lingulata"],
    "air_plant": ["Tillandsia ionantha"],
    "english_ivy": ["Hedera helix"],
    "lipstick_plant": ["Aeschynanthus radicans"],
    "goldfish_plant": ["Nematanthus gregarius", "Nematanthus"],
    "rex_begonia": ["Begonia rex"],
    "polka_dot_begonia": ["Begonia maculata"],
    "croton_petra": ["Codiaeum variegatum"],
    "schefflera_arboricola": ["Heptapleurum arboricola", "Schefflera arboricola"],
    "norfolk_island_pine": ["Araucaria heterophylla"],
    "coffee_plant": ["Coffea arabica houseplant", "Coffea arabica"],
    "oxalis_triangularis": ["Oxalis triangularis"],
    "sensitive_plant": ["Mimosa pudica"],
    "rosemary_potted": ["Salvia rosmarinus", "Rosmarinus officinalis"],
    "basil_sweet": ["Ocimum basilicum"],
    "mint_potted": ["Mentha spicata"],
    "caladium_bicolor": ["Caladium bicolor"],
    "coleus_potted": ["Coleus scutellarioides", "Solenostemon scutellarioides"],
    "bougainvillea_potted": ["Bougainvillea spectabilis", "Bougainvillea glabra"],
    "hibiscus_rosa": ["Hibiscus rosa-sinensis"],
    "jasmine_arabian": ["Jasminum sambac"],
}


def _extract_dart_str(block: str, field: str) -> str:
    m = re.search(rf"{field}:\s*(?:'((?:\\'|[^'])*)'|\"((?:\\\"|[^\"])*)\")", block)
    if not m:
        raise ValueError(f"Missing field {field}")
    val = m.group(1) if m.group(1) is not None else m.group(2)
    return val.replace("\\'", "'").replace('\\"', '"')


def parse_species() -> list[dict[str, str]]:
    text = ENCYCLOPEDIA_PATH.read_text(encoding="utf-8")
    blocks = re.findall(r"PlantEncyclopediaEntry\((.*?)\n    \),", text, re.S)
    entries = []
    for block in blocks:
        entries.append(
            {
                "speciesKey": _extract_dart_str(block, "speciesKey"),
                "commonName": _extract_dart_str(block, "commonName"),
                "speciesName": _extract_dart_str(block, "speciesName"),
                "genus": _extract_dart_str(block, "genus"),
            }
        )
    return entries


def http_get_json(url: str, retries: int = 3) -> dict | None:
    for attempt in range(retries):
        req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        try:
            with urllib.request.urlopen(req, timeout=20) as resp:
                return json.loads(resp.read().decode("utf-8"))
        except urllib.error.HTTPError as err:
            if err.code == 404:
                return None
            if err.code in (429, 500, 502, 503, 504):
                time.sleep(1.5 * (attempt + 1))
                continue
            return None
        except Exception:
            time.sleep(1.0 * (attempt + 1))
    return None


def http_download(url: str, dest: Path, retries: int = 3) -> bool:
    for attempt in range(retries):
        req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        try:
            with urllib.request.urlopen(req, timeout=30) as resp:
                data = resp.read()
                if len(data) < 2048:
                    return False
                dest.write_bytes(data)
                return True
        except urllib.error.HTTPError as err:
            if err.code in (429, 500, 502, 503, 504):
                time.sleep(2.0 * (attempt + 1))
                continue
            return False
        except Exception:
            time.sleep(1.2 * (attempt + 1))
    return False


def strip_html(raw: str) -> str:
    cleaned = re.sub(r"<[^>]+>", "", raw or "")
    cleaned = html.unescape(cleaned)
    return re.sub(r"\s+", " ", cleaned).strip()


def is_clean_photo_title(title: str) -> bool:
    lower = title.lower()
    if not (
        lower.endswith(".jpg")
        or lower.endswith(".jpeg")
        or lower.endswith(".png")
    ):
        return False
    for token in REJECT_TITLE_TOKENS:
        if token.lower() in lower:
            return False
    return True


def is_allowed_license(license_short: str) -> bool:
    lower = license_short.strip().lower()
    if not lower:
        return False
    if "non-free" in lower or "fair use" in lower or "all rights" in lower:
        return False
    return any(lower.startswith(prefix) for prefix in ALLOWED_LICENSE_PREFIXES)


def score_candidate(info: dict, title: str) -> float | None:
    if not is_clean_photo_title(title):
        return None
    mime = (info.get("mime") or "").lower()
    if mime not in ("image/jpeg", "image/png"):
        return None
    w = info.get("width") or 0
    h = info.get("height") or 0
    if w < 400 or h < 400:
        return None
    aspect = w / h
    if aspect < 0.5 or aspect > 2.0:
        return None
    meta = info.get("extmetadata") or {}
    lic = strip_html((meta.get("LicenseShortName") or {}).get("value", ""))
    if not is_allowed_license(lic):
        return None
    thumb = info.get("thumburl") or info.get("url")
    if not thumb:
        return None

    # Prefer square-ish, photographic, potted/foliage shots.
    score = 100.0 - abs(1.0 - aspect) * 25.0
    lower_title = title.lower()
    if any(k in lower_title for k in ("pot", "houseplant", "indoor", "leaf", "leaves", "foliage", "plant")):
        score += 12.0
    if mime == "image/jpeg":
        score += 6.0
    if "cc0" in lic.lower() or "public domain" in lic.lower():
        score += 5.0
    return score


def search_commons(query: str) -> dict | None:
    params = urllib.parse.urlencode(
        {
            "action": "query",
            "format": "json",
            "generator": "search",
            "gsrnamespace": "6",
            "gsrlimit": "12",
            "gsrsearch": f"{query} filetype:bitmap",
            "prop": "imageinfo",
            "iiprop": "url|size|mime|extmetadata",
            "iiurlwidth": "800",
        }
    )
    data = http_get_json(f"https://commons.wikimedia.org/w/api.php?{params}")
    pages = (data or {}).get("query", {}).get("pages", {})
    if not pages:
        return None

    best = None
    best_score = -999.0
    for page in pages.values():
        title = page.get("title", "")
        infos = page.get("imageinfo") or []
        if not infos:
            continue
        info = infos[0]
        score = score_candidate(info, title)
        if score is None:
            continue
        # Slightly prefer higher-ranked search hits.
        rank_bonus = max(0, 12 - (page.get("index") or 12)) * 1.5
        total = score + rank_bonus
        if total > best_score:
            best_score = total
            meta = info.get("extmetadata") or {}
            best = {
                "title": title,
                "thumbUrl": info.get("thumburl") or info.get("url"),
                "pageUrl": info.get("descriptionurl")
                or f"https://commons.wikimedia.org/wiki/{urllib.parse.quote(title)}",
                "license": strip_html(
                    (meta.get("LicenseShortName") or {}).get("value", "CC")
                ),
                "author": strip_html(
                    (meta.get("Artist") or {}).get("value", "Wikimedia Commons contributor")
                )[:120],
            }
    return best


def fetch_wikipedia_image(page_title: str) -> dict | None:
    encoded = urllib.parse.quote(page_title.replace(" ", "_"))
    summary = http_get_json(
        f"https://en.wikipedia.org/api/rest_v1/page/summary/{encoded}"
    )
    if not summary:
        return None
    orig = (summary.get("originalimage") or {}).get("source")
    if not orig:
        return None
    # Strip query params (?utm_source=...) before extracting the Commons filename.
    filename = urllib.parse.unquote(urllib.parse.urlparse(orig).path.split("/")[-1])
    if not is_clean_photo_title(filename):
        return None
    params = urllib.parse.urlencode(
        {
            "action": "query",
            "format": "json",
            "titles": f"File:{filename}",
            "prop": "imageinfo",
            "iiprop": "url|size|mime|extmetadata",
            "iiurlwidth": "800",
        }
    )
    data = http_get_json(f"https://commons.wikimedia.org/w/api.php?{params}")
    pages = (data or {}).get("query", {}).get("pages", {})
    for page in pages.values():
        infos = page.get("imageinfo") or []
        if not infos:
            continue
        info = infos[0]
        title = page.get("title", f"File:{filename}")
        if score_candidate(info, title) is None:
            continue
        meta = info.get("extmetadata") or {}
        return {
            "title": title,
            "thumbUrl": info.get("thumburl") or info.get("url"),
            "pageUrl": info.get("descriptionurl")
            or f"https://commons.wikimedia.org/wiki/{urllib.parse.quote(title)}",
            "license": strip_html(
                (meta.get("LicenseShortName") or {}).get("value", "CC")
            ),
            "author": strip_html(
                (meta.get("Artist") or {}).get("value", "Wikimedia Commons contributor")
            )[:120],
            "sourceName": "Wikimedia Commons",
        }
    return None


def fetch_inaturalist_photo(taxon_query: str) -> dict | None:
    params = urllib.parse.urlencode(
        {
            "taxon_name": taxon_query,
            "photo_license": "cc0,cc-by,cc-by-sa",
            "quality_grade": "research",
            "photos": "true",
            "per_page": "6",
            "order_by": "votes",
        }
    )
    data = http_get_json(f"https://api.inaturalist.org/v1/observations?{params}")
    results = (data or {}).get("results") or []
    for obs in results:
        obs_url = obs.get("uri") or f"https://www.inaturalist.org/observations/{obs.get('id')}"
        for photo in obs.get("photos") or []:
            lic = (photo.get("license_code") or "").lower()
            if lic not in ("cc0", "cc-by", "cc-by-sa", "pd"):
                continue
            dims = photo.get("original_dimensions") or {}
            w = dims.get("width") or 0
            h = dims.get("height") or 0
            if w and h:
                if w < 400 or h < 400:
                    continue
                aspect = w / h
                if aspect < 0.5 or aspect > 2.0:
                    continue
            raw_url = photo.get("url") or ""
            if not raw_url:
                continue
            # Request large (1024px) or medium (500px) image from iNaturalist CDN.
            large_url = raw_url.replace("/square.", "/large.")
            attribution = strip_html(
                photo.get("attribution") or "iNaturalist observer"
            )[:120]
            return {
                "title": f"iNaturalist-{photo.get('id')}",
                "thumbUrl": large_url,
                "pageUrl": obs_url,
                "license": lic.upper(),
                "author": attribution,
                "sourceName": "iNaturalist",
            }
    return None


def convert_to_square_webp(raw_path: Path, out_webp: Path) -> bool:
    with tempfile.TemporaryDirectory() as tmpdir:
        png_path = Path(tmpdir) / "source.png"
        # Normalize to PNG via macOS sips so cwebp always receives clean RGB/RGBA.
        r1 = subprocess.run(
            ["sips", "-s", "format", "png", str(raw_path), "--out", str(png_path)],
            capture_output=True,
            text=True,
        )
        if r1.returncode != 0 or not png_path.exists():
            return False

        dims = subprocess.run(
            ["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(png_path)],
            capture_output=True,
            text=True,
        )
        w_m = re.search(r"pixelWidth:\s*(\d+)", dims.stdout)
        h_m = re.search(r"pixelHeight:\s*(\d+)", dims.stdout)
        if not w_m or not h_m:
            return False
        w, h = int(w_m.group(1)), int(h_m.group(1))
        side = min(w, h)
        x = (w - side) // 2
        y = (h - side) // 2

        r2 = subprocess.run(
            [
                "cwebp",
                "-quiet",
                "-q",
                "78",
                "-m",
                "6",
                "-crop",
                str(x),
                str(y),
                str(side),
                str(side),
                "-resize",
                "512",
                "512",
                str(png_path),
                "-o",
                str(out_webp),
            ],
            capture_output=True,
            text=True,
        )
        return r2.returncode == 0 and out_webp.exists() and out_webp.stat().st_size > 2048


def resolve_candidate(entry: dict[str, str]) -> dict | None:
    key = entry["speciesKey"]
    common = entry["commonName"]
    sci = entry["speciesName"]
    genus = entry["genus"]
    binomial = " ".join(sci.split()[:2])

    # 1. Explicit cultivar / custom hints: Wikipedia summary first, then Commons.
    if key in CUSTOM_QUERIES:
        for q in CUSTOM_QUERIES[key]:
            hit = fetch_wikipedia_image(q)
            if hit:
                return hit
            hit = search_commons(q)
            if hit:
                return hit

    # 2. Wikipedia article summary for scientific name, binomial, and common name.
    for title in (sci, binomial, common):
        hit = fetch_wikipedia_image(title)
        if hit:
            return hit

    # 3. iNaturalist open-licensed research-grade living plant photographs.
    for q in (binomial, sci, genus):
        hit = fetch_inaturalist_photo(q)
        if hit:
            return hit

    # 4. Wikimedia Commons fallback search.
    for q in (sci, binomial, common, genus):
        hit = search_commons(q)
        if hit:
            return hit

    return None


def write_credits(entries: list[dict[str, str]], metadata: dict[str, dict]) -> None:
    lines = [
        "# Leafia Bundled Plant Reference Photo Credits",
        "",
        "All bundled species reference photos in `assets/plants/*.webp` are sourced from "
        "Wikimedia Commons under permissive open licenses (Public Domain / CC0 / CC BY / CC BY-SA / GFDL) "
        "and resized to `512×512` WebP for 100% offline use in Leafia.",
        "",
        "| Species | Asset | Author / Attribution | License | Source |",
        "|---|---|---|---|---|",
    ]
    for entry in entries:
        key = entry["speciesKey"]
        meta = metadata.get(key)
        if not meta:
            continue
        author = meta["author"].replace("|", "\\|")
        lic = meta["license"].replace("|", "\\|")
        url = meta["pageUrl"]
        source_name = meta.get("sourceName", "Wikimedia Commons")
        lines.append(
            f"| {entry['commonName']} (*{entry['speciesName']}*) | `{key}.webp` | {author} | {lic} | [{source_name}]({url}) |"
        )
    lines.append("")
    CREDITS_PATH.write_text("\n".join(lines), encoding="utf-8")


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    entries = parse_species()
    print(f"Parsed {len(entries)} encyclopedia species.")

    metadata: dict[str, dict] = {}
    if MANIFEST_JSON.exists():
        try:
            metadata = json.loads(MANIFEST_JSON.read_text(encoding="utf-8"))
        except Exception:
            metadata = {}

    failed: list[str] = []
    for idx, entry in enumerate(entries, start=1):
        key = entry["speciesKey"]
        out_webp = OUT_DIR / f"{key}.webp"
        if out_webp.exists() and out_webp.stat().st_size > 2048 and key in metadata:
            print(f"[{idx:03d}/{len(entries)}] SKIP {key} (cached)")
            continue

        candidate = resolve_candidate(entry)
        if not candidate:
            print(f"[{idx:03d}/{len(entries)}] MISS {key} ({entry['commonName']} / {entry['speciesName']})")
            failed.append(key)
            continue

        with tempfile.TemporaryDirectory() as tmpdir:
            raw_path = Path(tmpdir) / "raw.img"
            ok = http_download(candidate["thumbUrl"], raw_path)
            if ok:
                ok = convert_to_square_webp(raw_path, out_webp)

        if not ok:
            print(f"[{idx:03d}/{len(entries)}] FAIL {key} (download/convert failed: {candidate['title']})")
            failed.append(key)
            continue

        metadata[key] = candidate
        MANIFEST_JSON.write_text(json.dumps(metadata, indent=2), encoding="utf-8")
        kb = out_webp.stat().st_size / 1024
        print(f"[{idx:03d}/{len(entries)}] OK   {key} ({kb:.1f} KB, {candidate['license']})")
        time.sleep(0.15)

    write_credits(entries, metadata)
    total_kb = sum(p.stat().st_size for p in OUT_DIR.glob("*.webp")) / 1024
    print(f"\nDone: {len(entries) - len(failed)}/{len(entries)} fetched. Total size: {total_kb/1024:.2f} MB.")
    if failed:
        print("Failed keys:", ", ".join(failed))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
