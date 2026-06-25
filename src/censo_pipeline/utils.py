from __future__ import annotations

import re
import unicodedata
from collections import Counter
from typing import Iterable, List


_IDENTIFIER_RE = re.compile(r"[^a-z0-9_]+")


def normalize_identifier(value: str) -> str:
    """Convert a raw CSV column name to a safe PostgreSQL identifier."""
    value = unicodedata.normalize("NFKD", value).encode("ascii", "ignore").decode()
    value = value.strip().lower()
    value = _IDENTIFIER_RE.sub("_", value)
    value = re.sub(r"_+", "_", value).strip("_")
    if not value:
        value = "column"
    if value[0].isdigit():
        value = f"c_{value}"
    return value


def deduplicate_identifiers(values: Iterable[str]) -> List[str]:
    """Normalize and make identifiers unique while preserving order."""
    seen: Counter[str] = Counter()
    result: list[str] = []
    for value in values:
        normalized = normalize_identifier(value)
        seen[normalized] += 1
        if seen[normalized] == 1:
            result.append(normalized)
        else:
            result.append(f"{normalized}_{seen[normalized]}")
    return result


def quote_ident(identifier: str) -> str:
    """Quote a safe PostgreSQL identifier defensively."""
    return '"' + identifier.replace('"', '""') + '"'
