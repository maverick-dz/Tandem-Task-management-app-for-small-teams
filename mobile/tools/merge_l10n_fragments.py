#!/usr/bin/env python3
"""Additively merge tools/l10n_fragments/*.json into lib/l10n/app_{en,fr,ar}.arb.

Run from mobile/:   python3 tools/merge_l10n_fragments.py [auth teams alerts common]
- Only adds keys. A key that already exists with different text aborts the run.
- Keeps keys alphabetical ('@key' entry right after its key), 2-space indent,
  UTF-8 without escaping, and the file's existing line endings (CRLF or LF).
- Then run `flutter gen-l10n` and commit the regenerated app_localizations*.dart.
"""

import json, sys, pathlib

root = pathlib.Path(__file__).resolve().parent
frag_dir = root / "l10n_fragments"
arb_dir = root.parent / "lib" / "l10n"
names = sys.argv[1:] or ["common", "auth", "teams", "alerts"]


def dump(d, crlf):
    text = json.dumps(d, ensure_ascii=False, indent=2)
    if crlf:
        text = text.replace("\n", "\r\n")
        return text + "\r\n"
    return text + "\n"


for lang in ("en", "fr", "ar"):
    path = arb_dir / f"app_{lang}.arb"
    raw = path.read_bytes().decode("utf-8")
    crlf = "\r\n" in raw
    data = json.loads(raw)
    added = 0
    for name in names:
        frag = json.loads((frag_dir / f"{name}.json").read_text(encoding="utf-8"))[lang]
        for k, v in frag.items():
            if k in data:
                if data[k] != v:
                    sys.exit(
                        f"CONFLICT in app_{lang}.arb: {k} already exists with different content"
                    )
                continue
            data[k] = v
            added += 1
    head = {k: data[k] for k in data if k.startswith("@@")}
    body = {}
    keys = sorted(k for k in data if not k.startswith("@"))
    for k in keys:
        body[k] = data[k]
        if "@" + k in data:
            body["@" + k] = data["@" + k]
    path.write_bytes(dump({**head, **body}, crlf).encode("utf-8"))
    print(f"app_{lang}.arb: +{added} entries")
