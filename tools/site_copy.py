"""The website's copy, from the sources the release checklist already keeps
current, so the site cannot drift from the game or the Store.

Fills every <!-- gen:NAME --> ... <!-- /gen:NAME --> block in all six static
pages (English, Catalan and Spanish landing pages and press kits):

    count        the walk count in words ("Forty-six", "Quaranta-sis", ...), from Game.LEVELS
    walks        the walk names in campaign order, from Game.LEVEL_NAMES
    features     the Store's product features (store/listing.md)
    whatsnew     the Store's "What's new in this version"
    description  the Store's description, one paragraph per <p>
    short        the Store's short description (press kits)
    featurelist  the Store's product features as plain list items (press kits)

    python tools/site_copy.py           rewrites the blocks in place
    python tools/site_copy.py --check   exits 1 if any block is stale
    python tools/site_copy.py --from=DIR
        takes the listing and the walk list from another checkout (the
        released commit) while filling this one's pages

The Pages workflow runs it before every deploy, so the published site always
says what the listing and the game say, whether or not the committed pages
were refreshed. Rerun it locally to preview.
"""

import html
import os
import re
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
SRC = ROOT
sys.path.insert(0, os.path.join(ROOT, "tools"))
import store_listing  # noqa: E402

# each page: (language, blocks it must carry); a missing or unclosed marker fails
PAGES = {
    "site/index.html": ("en", ["features", "whatsnew", "count"]),
    "site/press/index.html": ("en", ["short", "featurelist", "description"]),
    "site/ca/index.html": ("ca", ["features", "whatsnew", "count"]),
    "site/ca/press/index.html": ("ca", ["short", "featurelist", "description"]),
    "site/es/index.html": ("es", ["features", "whatsnew", "count"]),
    "site/es/press/index.html": ("es", ["short", "featurelist", "description"]),
}

ONES = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight",
        "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen",
        "sixteen", "seventeen", "eighteen", "nineteen"]
TENS = ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy",
        "eighty", "ninety"]

CA_ONES = ["zero", "un", "dos", "tres", "quatre", "cinc", "sis", "set", "vuit",
           "nou", "deu", "onze", "dotze", "tretze", "catorze", "quinze", "setze",
           "disset", "divuit", "dinou"]
CA_TENS = ["", "", "vint", "trenta", "quaranta", "cinquanta", "seixanta",
           "setanta", "vuitanta", "noranta"]

ES_LOW = ["cero", "un", "dos", "tres", "cuatro", "cinco", "seis", "siete",
          "ocho", "nueve", "diez", "once", "doce", "trece", "catorce", "quince",
          "dieciséis", "diecisiete", "dieciocho", "diecinueve", "veinte",
          "veintiún", "veintidós", "veintitrés", "veinticuatro", "veinticinco",
          "veintiséis", "veintisiete", "veintiocho", "veintinueve"]
ES_TENS = ["", "", "", "treinta", "cuarenta", "cincuenta", "sesenta",
           "setenta", "ochenta", "noventa"]


def words(n: int, lang: str = "en") -> str:
    if lang == "ca":
        if n < 20:
            w = CA_ONES[n]
        elif n < 30:
            w = "vint" + ("-i-" + CA_ONES[n % 10] if n % 10 else "")
        elif n < 100:
            w = CA_TENS[n // 10] + ("-" + CA_ONES[n % 10] if n % 10 else "")
        else:
            w = str(n)
    elif lang == "es":
        if n < 30:
            w = ES_LOW[n]
        elif n < 100:
            w = ES_TENS[n // 10] + (" y " + ES_LOW[n % 10] if n % 10 else "")
        else:
            w = str(n)
    else:
        if n < 20:
            w = ONES[n]
        elif n < 100:
            w = TENS[n // 10] + ("-" + ONES[n % 10] if n % 10 else "")
        else:
            w = str(n)
    return w[0].upper() + w[1:]


def walks() -> list:
    src = open(os.path.join(SRC, "autoload/game.gd"), encoding="utf-8").read()
    m = re.search(r"^const LEVELS[^=]*=\s*\[(.*?)\]", src, re.S | re.M)
    if not m:
        raise SystemExit("autoload/game.gd has no LEVELS")
    ids = re.findall(r'"([^"]+)"', m.group(1))
    m = re.search(r"^const LEVEL_NAMES := \{(.*?)^\}", src, re.S | re.M)
    if not m:
        raise SystemExit("autoload/game.gd has no LEVEL_NAMES")
    names = dict(re.findall(r'"([^"]+)":\s*"([^"]+)"', m.group(1)))
    missing = [i for i in ids if i not in names]
    if missing:
        raise SystemExit(f"walks without a name in LEVEL_NAMES: {missing}")
    return [names[i] for i in ids]


# 24x24 stroke icons for the "On the walk" feature cards (index-matched to
# store/listing.md's Product features list, same order in EN/CA/ES).
FEATURE_ICONS = [
    ("anim-sway", '<circle cx="12" cy="12" r="4"/><path d="M4 18c2-4 5-6 8-6s6 2 8-6"/>'),
    ("anim-pulse", '<rect x="8" y="3" width="8" height="14" rx="2"/><circle cx="12" cy="14" r="1"/><path d="M5 19c2 2 12 2 14 0"/>'),
    ("anim-bob", '<path d="M12 21s-6-5.5-6-10a6 6 0 1 1 12 0c0 4.5-6 10-6 10z"/><circle cx="12" cy="11" r="2"/>'),
    ("anim-bob", '<circle cx="7" cy="9" r="1.7"/><circle cx="12" cy="7" r="1.7"/><circle cx="17" cy="9" r="1.7"/><path d="M8 16.5c0-2.5 2-4 4-4s4 1.5 4 4c0 1.5-1.5 2.5-4 2.5s-4-1-4-2.5z"/>'),
    ("anim-sway", '<path d="M7 10a2 2 0 1 1 2-2h6a2 2 0 1 1 2 2v4a2 2 0 1 1-2 2H9a2 2 0 1 1-2-2z"/>'),
    ("anim-spin", '<ellipse cx="12" cy="12" rx="8.5" ry="4.5" transform="rotate(-18 12 12)"/><ellipse cx="12" cy="12" rx="4" ry="1.8" transform="rotate(-18 12 12)"/>'),
    ("anim-pulse", '<polygon points="12 3 14.8 8.8 21 9.6 16.5 14 17.6 20.2 12 17.2 6.4 20.2 7.5 14 3 9.6 9.2 8.8"/>'),
    ("anim-float", '<path d="M9 17V6l10-2v11"/><circle cx="7" cy="17" r="2.2"/><circle cx="17" cy="15" r="2.2"/>'),
    ("anim-spin", '<circle cx="12" cy="12" r="2.5"/><path d="M5 12a7 7 0 0 1 12-4.8"/><path d="M19 12a7 7 0 0 1-12 4.8"/>'),
    ("anim-pulse", '<polygon points="13 2 5 13 11 13 10 22 19 11 13 11"/>'),
    ("anim-bob", '<path d="M4 17l2-9 6 4 6-4 2 9z"/><path d="M4 19h16"/>'),
    ("anim-pulse", '<path d="M12 20s-7-4.5-7-9.5A4 4 0 0 1 12 8a4 4 0 0 1 7 2.5C19 15.5 12 20 12 20z"/>'),
    ("anim-sway", '<path d="M3 15c2.5-2.5 5.5-2.5 8 0s5.5 2.5 8 0"/><path d="M3 10c2.5-2.5 5.5-2.5 8 0s5.5 2.5 8 0"/>'),
    ("anim-bob", '<circle cx="8" cy="11" r="3"/><circle cx="16" cy="13" r="3"/><path d="M10.5 13c1.5 1 2 1 3 0"/>'),
    ("anim-float", '<circle cx="9" cy="9" r="3.2"/><path d="M10 17h8a3 3 0 0 0 .5-5.9A4.5 4.5 0 0 0 10 12"/>'),
    ("anim-sway", '<circle cx="12" cy="11" r="6"/><circle cx="12" cy="17" r="2.2"/>'),
    ("anim-spin", '<circle cx="12" cy="12" r="8"/><path d="M4 12h16"/><path d="M12 4a12 12 0 0 1 0 16"/><path d="M12 4a12 12 0 0 0 0 16"/>'),
    ("anim-bob", '<rect x="3" y="8" width="18" height="9" rx="4.5"/><path d="M7 12.5h4M9 10.5v4"/><circle cx="15.5" cy="11.5" r="1"/><circle cx="17.5" cy="13.5" r="1"/>'),
    ("anim-pulse", '<path d="M12 3l7 3v6c0 4.5-3 7.5-7 9-4-1.5-7-4.5-7-9V6z"/><path d="M9 12l2 2 4-4"/>'),
]


def _split_lead(text: str) -> tuple:
    if ":" in text:
        head, tail = text.split(":", 1)
        head = head.strip()
        tail = tail.strip()
        if head and tail and len(head) <= 64:
            return head, tail
    return text, ""


def _feature_item(idx: int, text: str) -> str:
    anim, paths = FEATURE_ICONS[idx % len(FEATURE_ICONS)]
    accent = ("saffron", "turquoise", "magenta")[idx % 3]
    head, tail = _split_lead(text)
    svg = (f'<span class="feat-icon {anim}" aria-hidden="true">'
           f'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" '
           f'stroke-width="2" stroke-linecap="round" stroke-linejoin="round">{paths}</svg></span>')
    if tail:
        body = (f'<span class="feat-copy"><strong class="feat-title">{html.escape(head, quote=False)}</strong>'
                f'<span class="feat-body">{html.escape(tail, quote=False)}</span></span>')
    else:
        body = f'<span class="feat-copy"><strong class="feat-title">{html.escape(head, quote=False)}</strong></span>'
    return f'  <li class="feat-card feat-{accent}">{svg}{body}</li>'


def _plain_feature(text: str) -> str:
    head, tail = _split_lead(text)
    if tail:
        return f"  <li><strong>{html.escape(head, quote=False)}:</strong> {html.escape(tail, quote=False)}</li>"
    return f"  <li>{html.escape(head, quote=False)}</li>"


def _news_item(idx: int, text: str) -> str:
    head, tail = _split_lead(text)
    num = f'<span class="news-num">{idx + 1:02d}</span>'
    if tail:
        body = (f'<span class="news-copy"><strong class="news-title">{html.escape(head, quote=False)}</strong>'
                f'<span class="news-body">{html.escape(tail, quote=False)}</span></span>')
    else:
        body = f'<span class="news-copy"><span class="news-body">{html.escape(head, quote=False)}</span></span>'
    return f'  <li class="news-card">{num}{body}</li>'


def blocks(lang: str = "en") -> dict:
    md = open(os.path.join(SRC, "store/listing.md"), encoding="utf-8").read()
    f = store_listing.fields(md, lang)
    names = walks()
    def e(t):
        return html.escape(t, quote=False)
    news = [ln.lstrip("-* ").strip() for ln in f["ReleaseNotes"].splitlines() if ln.strip()]
    paras = [p.strip() for p in re.split(r"\n\s*\n", f["Description"]) if p.strip()]
    return {
        "count": words(len(names), lang),
        "walks": "\n".join(f"  <li>{e(n)}</li>" for n in names),
        "features": "\n".join(_feature_item(i, x) for i, x in enumerate(f["Features"])),
        "whatsnew": "\n".join(_news_item(i, x) for i, x in enumerate(news)),
        "description": "\n".join(f"  <p>{e(p)}</p>" for p in paras),
        # the press kit's: the Store's short description, and its features as
        # plain lines a writer can copy ("Lead: rest" with the lead in bold)
        "short": e(f["ShortDescription"].strip()),
        "featurelist": "\n".join(_plain_feature(x) for x in f["Features"]),
    }


BLOCK = re.compile(r"(<!-- gen:(\w+) -->)(.*?)(<!-- /gen:\2 -->)", re.S)
OPEN = re.compile(r"<!-- gen:(\w+) -->")
CLOSE = re.compile(r"<!-- /gen:(\w+) -->")


def markers_ok(rel: str, page: str, want: list) -> None:
    opens = OPEN.findall(page)
    closes = CLOSE.findall(page)
    whole = [m.group(2) for m in BLOCK.finditer(page)]
    problems = []
    for name in want:
        if name not in opens:
            problems.append(f"no <!-- gen:{name} --> marker")
    for name in set(opens) | set(closes):
        if opens.count(name) != 1 or closes.count(name) != 1 or whole.count(name) != 1:
            problems.append(f"gen:{name} needs exactly one opening and one closing marker")
    if problems:
        raise SystemExit(f"{rel}: " + "; ".join(sorted(set(problems))))


def fill(page: str, vals: dict) -> str:
    def sub(m):
        name = m.group(2)
        if name not in vals:
            raise SystemExit(f"unknown block gen:{name}")
        v = vals[name]
        # inline when the marker sits inside a line, a block of lines otherwise
        if "\n" in m.group(3) or "\n" in v:
            return f"{m.group(1)}\n{v}\n{m.group(4)}"
        return f"{m.group(1)}{v}{m.group(4)}"
    return BLOCK.sub(sub, page)


def main() -> int:
    global SRC
    check = "--check" in sys.argv[1:]
    for a in sys.argv[1:]:
        if a.startswith("--from="):
            SRC = os.path.abspath(a[len("--from="):])
    by_lang = {lang: blocks(lang) for lang in ("en", "ca", "es")}
    stale = []
    for rel, (lang, want) in PAGES.items():
        p = os.path.join(ROOT, rel)
        with open(p, encoding="utf-8", newline="") as fh:
            old = fh.read()
        markers_ok(rel, old, want)
        new = fill(old, by_lang[lang])
        if new != old:
            stale.append(rel)
            if not check:
                with open(p, "w", encoding="utf-8", newline="") as fh:
                    fh.write(new)
    if check and stale:
        print("stale site copy, run python tools/site_copy.py and commit: " + ", ".join(stale))
        return 1
    print(("stale: " if check else "updated: ") + (", ".join(stale) or "nothing"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
