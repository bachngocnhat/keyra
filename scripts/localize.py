#!/usr/bin/env python3
"""Keyra translations.

  scripts/localize.py extract   lists every L("…") text in Sources as Localization/keys.json
  scripts/localize.py build     turns Localization/<language>.json into Sources/KeyraCore/Translations/*.swift
  scripts/localize.py check     reports missing keys and placeholders that do not match

Keys are the Vietnamese text, with each \\(value) written as {0}, {1}…
"""
import glob, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LANGUAGES = {"en": "en", "zh-Hans": "zhHans", "es": "es", "hi": "hi", "ar": "ar", "fr": "fr", "pt": "pt", "ru": "ru", "ja": "ja", "de": "de"}


def literals(source):
    """Yields (start, end, body) for each top-level string literal, skipping comments."""
    i, n = 0, len(source)
    while i < n:
        if source.startswith("//", i):
            i = source.find("\n", i)
            i = n if i < 0 else i
        elif source.startswith("/*", i):
            i = source.find("*/", i) + 2
        elif source.startswith('"""', i) or source.startswith('#"', i):
            # Multi-line and raw strings are never UI text here; skip them whole.
            close = '"""' if source.startswith('"""', i) else '"#'
            if source.startswith('#"""', i):
                close = '"""#'
            j = source.find(close, i + (4 if close == '"""#' else 3 if close == '"""' else 2))
            i = j + len(close)
        elif source[i] == '"':
            end = string_end(source, i)
            yield i, end, source[i + 1:end - 1]
            i = end
        else:
            i += 1


def string_end(source, start):
    """Index after the closing quote of the literal starting at `start`, following \\( … ) nesting."""
    i = start + 1
    while True:
        c = source[i]
        if c == "\\" and source[i + 1] == "(":
            i = interpolation_end(source, i + 2)
        elif c == "\\":
            i += 2
        elif c == '"':
            return i + 1
        else:
            i += 1


def interpolation_end(source, i):
    depth = 1
    while depth:
        c = source[i]
        if c == '"':
            i = string_end(source, i)
            continue
        depth += {"(": 1, ")": -1}.get(c, 0)
        i += 1
    return i


def key_of(body):
    """The lookup key: interpolations become {0}, {1}…, escapes are resolved."""
    out, count, i = [], 0, 0
    while i < len(body):
        if body.startswith("\\(", i):
            j = interpolation_end(body, i + 2)
            out.append("{%d}" % count)
            count += 1
            i = j
        elif body[i] == "\\":
            out.append({"n": "\n", "t": "\t", '"': '"', "\\": "\\"}.get(body[i + 1], body[i + 1]))
            i += 2
        else:
            out.append(body[i])
            i += 1
    return "".join(out)


def sources():
    return [f for f in sorted(glob.glob(os.path.join(ROOT, "Sources/**/*.swift"), recursive=True)) if "/Translations/" not in f]


def extract():
    keys = {}
    call = re.compile(r"(?:\bL\(|\bLKey\(|Stat\(title: )$")
    for path in sources():
        text = open(path, encoding="utf-8").read()
        for start, _, body in literals(text):
            if call.search(text[max(0, start - 14):start]):
                keys.setdefault(key_of(body), os.path.relpath(path, ROOT))
    os.makedirs(os.path.join(ROOT, "Localization"), exist_ok=True)
    with open(os.path.join(ROOT, "Localization/keys.json"), "w", encoding="utf-8") as file:
        json.dump(dict(sorted(keys.items())), file, ensure_ascii=False, indent=1)
    print(f"{len(keys)} keys")


def placeholders(text):
    return sorted(re.findall(r"\{\d+\}", text))


def check():
    keys = json.load(open(os.path.join(ROOT, "Localization/keys.json"), encoding="utf-8"))
    ok = True
    for code in LANGUAGES:
        path = os.path.join(ROOT, f"Localization/{code}.json")
        table = json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
        missing = [k for k in keys if not table.get(k)]
        wrong = [k for k in keys if table.get(k) and placeholders(k) != placeholders(table[k])]
        if missing or wrong:
            ok = False
            print(f"{code}: {len(missing)} missing, {len(wrong)} with other placeholders")
            for k in (missing + wrong)[:8]:
                print("   ", repr(k))
    print("all complete" if ok else "")
    return ok


def build():
    keys = json.load(open(os.path.join(ROOT, "Localization/keys.json"), encoding="utf-8"))
    for code, name in LANGUAGES.items():
        path = os.path.join(ROOT, f"Localization/{code}.json")
        table = json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
        lines = []
        for key in keys:
            value = table.get(key)
            if not value:
                continue
            esc = lambda s: s.replace("\n", "\\n").replace("\t", " ")
            line = f"{esc(key)}\t{esc(value)}"
            assert '"""#' not in line
            lines.append(line)
        out = f"// Generated by scripts/localize.py build from Localization/{code}.json. Do not edit.\n"
        out += f"extension Localization {{\n    static let {name} = #\"\"\"\n" + "\n".join(lines) + "\n\"\"\"#\n}\n"
        with open(os.path.join(ROOT, f"Sources/KeyraCore/Translations/{name}.swift"), "w", encoding="utf-8") as file:
            file.write(out)
    print("built", len(LANGUAGES), "tables")


if __name__ == "__main__":
    {"extract": extract, "build": build, "check": check}[sys.argv[1]]()
