#!/usr/bin/env python3
"""Hold the game's words to its voice (AGENTS.md, "The game's voice").

    python tools/text_lint.py [--all]

Reads every entry in hud/i18n.gd and the walks' subtitles in
autoload/game.gd, English, Catalan and Spanish, and lists what breaks a rule
that can be checked by machine:

  SERIAL   a list's last comma before its "and"/"or" (i, o / y, e, o, u)
  BRITISH  a British spelling in the English (colour, grey, centre...)
  LOWER    a line that starts in lower case (a score's word may: "marked! +3")
  LEAD     "lead" where the game says "leash"
  INVERTED a Spanish exclamation or question without its opening mark
  SAME     a Catalan or Spanish line that is the English unchanged
  SPACE    space at either end

Exits 1 when it finds anything (--all lists SAME too, which is often a name
or a sound and so not counted). The words a rule means to allow are in ALLOW.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ENTRY = re.compile(r'^\t"([A-Za-z0-9_]+)": \{"en": "((?:[^"\\]|\\.)*)", "ca": "((?:[^"\\]|\\.)*)", "es": "((?:[^"\\]|\\.)*)"\}')
SUB = re.compile(r'^\t"([a-z]+)": "((?:[^"\\]|\\.)*)",')
BRITISH = re.compile(r"\b(colou?r(?<!color)|colours?|coloured|favou?rite(?<!favorite)|favour|harbour|neighbour\w*|"
                     r"centre|metres?|theatre|grey|organis\w+|realis\w+|recognis\w+|apologis\w+|travell\w+|"
                     r"cancell\w+|programmes?|kerbs?|tyres?|defence|offence|mum|whilst|learnt|spelt|aeroplane)\b", re.I)
LEAD = re.compile(r"\blead\b(?! (?:the|her|him|them|your|you|it|a|us|to|in|out|off|the way))", re.I)
SCORE = re.compile(r"[+-](?:\d+|%d)s?$")
CONJ = {"en": r"(?:and|or)", "ca": r"(?:i|o)", "es": r"(?:y|e|o|u)"}
# keys whose text is a fragment set into other text (a prize goal is
# capitalised by Goals.quest_text, a verb or a control name sits in the prompt
# bar, "the skater" in a sentence): exempt from LOWER
FRAGMENT_KEYS = re.compile(r"^(prize_|verb_|ctl_|carry|w_the_|w_a_|w_an_|walk_free|dare_|w_x_in_)")
# the licences in the credits are quoted as written
QUOTED_KEYS = re.compile(r"^credits_(fonts|engine)")
# words a rule should let through: names, sounds, and set phrases
ALLOW = {
    # sounds are written as the noise is ("plop", "THUMP"): any case
    "LOWER": {"plop", "pfft", "boing", "zzz", "psst", "shh", "hmm", "mm", "tsk", "ksh", "brrr", "x%d", "%s", "%d",
              "squawk", "hup", "quack", "grrr", "splish", "clatter", "ring", "grunt", "squeal", "ploosh", "yipe",
              "oof", "splat", "yank", "creeeak", "coo", "hop", "ding", "whoosh", "whoooosh", "beep", "oompah",
              "sniff", "whirr", "nyeeec", "crunch", "thud", "bonk", "clang", "honk", "woof", "arf", "yip", "bzzz",
              "splash", "splosh", "crack", "pop", "poof", "fwump", "flump", "thwack", "whack", "plip", "drip",
              "click", "clack", "tick", "tock", "rumble", "hiss", "purr", "meow", "miaow", "screech", "skreee",
              "vroom", "brrrm", "toot", "tweet", "chirp", "caw", "gulp", "slurp", "chomp", "munch", "nom", "achoo",
              "ahem", "uh", "um", "oh", "ah", "aw", "ooh", "eek", "yikes", "phew", "whew", "huff", "pant", "snore",
              "rustle", "swish", "swoosh", "zip", "zing", "boom", "bang", "crash", "smash", "snap", "twang",
              "glug", "gurgle", "plink", "plonk", "tap", "thump", "wham", "zap", "ping", "dong", "bong", "clunk",
              "squelch", "splort", "fizz", "sizzle", "crackle", "whirl", "whizz", "whiz", "zoom", "screee",
              "nyeee", "nyec", "ñec", "cric", "crec", "xof", "xip", "xap", "plof", "zas", "pum", "pam", "bum",
              "toc", "tic", "clic", "clac", "ring-ring", "ding-dong", "ñiiic"},
}


def unescape(s: str) -> str:
    return s.replace('\\"', '"').replace("\\n", "\n")


def serial(text: str, lang: str) -> bool:
    # a sentence with a comma before a list's last item, and another comma before that
    for sent in re.split(r"(?<=[.!?:;])\s+|\n", text):
        m = re.search(r",\s+" + CONJ[lang] + r"\s+\S", sent)
        if m and "," in sent[: m.start()]:
            return True
    return False


def lower_start(text: str) -> bool:
    # a line trailing in ("...well.") or a multiplier ("x%d STREAK") is as written
    if text.startswith("...") or text.startswith("…") or re.match(r"x(%d|\d)", text):
        return False
    t = text.lstrip("¡¿\"'(«.-… ")
    if not t or SCORE.search(text.strip()):
        return False
    first = re.match(r"[%{]?\w+", t)
    if first and first.group(0).lower() in ALLOW["LOWER"]:
        return False
    return t[0].isalpha() and t[0].islower()


def pop(key: str, text: str) -> bool:
    # a few words over the world (a sound, an exclamation, a word set into a
    # score): world/pops_layer.gd gives a sound its capital where it is drawn,
    # and the rest are fragments set into other text
    return key.startswith("w_") and len(text.split()) <= 5


def check(key: str, langs: dict, out: list, all_flags: bool) -> None:
    if QUOTED_KEYS.match(key):
        return
    en = langs.get("en", "")
    for lang, text in langs.items():
        where = f"{key} ({lang})"
        if serial(text, lang):
            out.append(("SERIAL", where, text))
        if lower_start(text) and not FRAGMENT_KEYS.match(key) and not pop(key, text):
            out.append(("LOWER", where, text))
        # (two spaces are a gap between columns in a results line; only the ends)
        if text != text.strip():
            out.append(("SPACE", where, text))
        if lang == "en":
            if BRITISH.search(text):
                out.append(("BRITISH", where, text))
            if LEAD.search(text):
                out.append(("LEAD", where, text))
        if lang == "es":
            for mark, opener in (("!", "¡"), ("?", "¿")):
                if mark in text and opener not in text:
                    out.append(("INVERTED", where, text))
        if all_flags and lang != "en" and text == en and re.search(r"[a-z]{4,}", text) and len(text) > 12:
            out.append(("SAME", where, text))


def main() -> int:
    all_flags = "--all" in sys.argv
    out: list = []
    for line in (ROOT / "hud/i18n.gd").read_text(encoding="utf-8").splitlines():
        m = ENTRY.match(line)
        if m:
            check(m.group(1), {"en": unescape(m.group(2)), "ca": unescape(m.group(3)), "es": unescape(m.group(4))},
                  out, all_flags)
    game = (ROOT / "autoload/game.gd").read_text(encoding="utf-8")
    for const, lang in (("LEVEL_SUBTITLES", "en"), ("LEVEL_SUBTITLES_CA", "ca"), ("LEVEL_SUBTITLES_ES", "es")):
        block = re.search(r"^const " + const + r" := \{\n(.*?)^\}", game, re.M | re.S)
        for line in (block.group(1).splitlines() if block else []):
            m = SUB.match(line)
            if m:
                check("subtitle " + m.group(1), {lang: unescape(m.group(2))}, out, all_flags)
    for kind, where, text in out:
        print(f"{kind:8} {where:40} {text}")
    counted = [o for o in out if o[0] != "SAME"]
    print(f"text_lint: {len(counted)} to fix" + (f", {len(out) - len(counted)} unchanged translations" if all_flags else ""),
          file=sys.stderr)
    return 1 if counted else 0


if __name__ == "__main__":
    sys.exit(main())
