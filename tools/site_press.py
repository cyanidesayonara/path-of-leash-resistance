#!/usr/bin/env python3
"""The press kit, in English, Catalan and Spanish, from one template.

Writes site/press/index.html, site/ca/press/index.html and
site/es/press/index.html: the same sections, clips, screenshots and dogs in
every language, so the three cannot drift apart. The copy that the Store
listing already keeps (short description, features, description) is filled in
by tools/site_copy.py's blocks, as on the landing pages.

    python tools/site_press.py              rewrite the three pages
    python tools/site_press.py --check      exit 1 if any page is stale
    python tools/site_press.py --from=DIR   take the listing from another checkout
    python tools/site_press.py --zip=SITE   write SITE/press/ZIP_NAME: every
                                            image the press kit shows, plus the
                                            texts, for one download (the Pages
                                            workflow runs it on the assembled site)

Images are generated (docs/website.md); this only lists which ones the kit
carries, and fails if one is missing.
"""

import html
import os
import sys
import zipfile

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import site_copy  # noqa: E402

ZIP_NAME = "path-of-leash-resistance-press-kit.zip"
# the press contact, on every page and in the zip's texts (Santtu, 2026-12-14)
CONTACT = "santtu.nykanen@gmail.com"

# the three gameplay clips the landing page opens on: file, then per language
# (title, what happens)
PLAY = [
    ("play-save.webp", {
        "en": ("Lead your human", "On La Rambla, her human dashes off into a bike lane; she digs in and yanks him back as a cyclist whizzes past."),
        "ca": ("Guia el teu humà", "A la Rambla, el seu humà es llança cap a un carril bici; ella es planta i l'estira enrere just quan passa un ciclista."),
        "es": ("Guía a tu humano", "En la Rambla, su humano se lanza a un carril bici; ella se planta y lo tira hacia atrás justo cuando pasa un ciclista."),
    }),
    ("play-whirl.webp", {
        "en": ("Win the leash", "The dog winds the leash around a tree with her human beside it, pulls away and whirls him off it."),
        "ca": ("Guanya la corretja", "La gossa enrotlla la corretja a un arbre amb el seu humà al costat, s'allunya estirant i el fa girar i sortir disparat."),
        "es": ("Gana la correa", "La perra enrolla la correa en un árbol con su humano al lado, se aleja tirando y lo hace girar y salir disparado."),
    }),
    ("play-mark.webp", {
        "en": ("Do dog business", "In the park, the dog leaves her human typing on his phone, marks a tree while he waits for her and trots back."),
        "ca": ("Fes coses de gos", "Al parc, la gossa deixa el seu humà escrivint al mòbil, marca un arbre mentre ell l'espera i torna trotant."),
        "es": ("Haz cosas de perro", "En el parque, la perra deja a su humano escribiendo en el móvil, marca un árbol mientras él la espera y vuelve trotando."),
    }),
]

# the title and the chase films: file, size, per language (caption, alt)
FILMS = [
    ("hero.gif", "480x270", {
        "en": ("Title", "The title over a Barcelona street, with a man and his dog walking past."),
        "ca": ("Títol", "El títol sobre un carrer de Barcelona, amb un home i el seu gos passejant."),
        "es": ("Título", "El título sobre una calle de Barcelona, con un hombre y su perro paseando."),
    }),
    ("sweeper.gif", "320x180", {
        "en": ("La Neteja chase", "A street sweeper with teeth chases the dog and her human."),
        "ca": ("Persecució a La Neteja", "Una escombradora amb dents persegueix el gos i el seu humà."),
        "es": ("Persecución en La Neteja", "Una barredora con dientes persigue al perro y a su humano."),
    }),
    ("flood.gif", "320x180", {
        "en": ("El Besòs chase", "The river surges over its banks behind the dog and her human."),
        "ca": ("Persecució a El Besòs", "El riu es desborda darrere el gos i el seu humà."),
        "es": ("Persecución en El Besòs", "El río se desborda detrás del perro y su humano."),
    }),
    ("boars.gif", "320x180", {
        "en": ("Els Senglars chase", "Wild boars burst out of the forest after the dog and her human."),
        "ca": ("Persecució a Els Senglars", "Uns senglars surten del bosc darrere el gos i el seu humà."),
        "es": ("Persecución en Els Senglars", "Unos jabalíes salen del bosque detrás del perro y su humano."),
    }),
    ("gracia.gif", "320x180", {
        "en": ("Festa de Gràcia chase", "The correfoc's fire devils chase the dog and her human through the festival streets."),
        "ca": ("Persecució a la Festa de Gràcia", "Els diables del correfoc persegueixen el gos i el seu humà pels carrers de la festa."),
        "es": ("Persecución en la Festa de Gràcia", "Los diablos del correfoc persiguen al perro y a su humano por las calles de la fiesta."),
    }),
]

# screenshots: file, per language caption (place names stay in Catalan)
SHOTS = [
    ("shot-street.jpg", {"en": "La Rambla", "ca": "La Rambla", "es": "La Rambla"}),
    ("shot-montserrat.jpg", {"en": "Montserrat", "ca": "Montserrat", "es": "Montserrat"}),
    ("shot-eixample.jpg", {"en": "L'Eixample", "ca": "L'Eixample", "es": "L'Eixample"}),
    ("shot-park.jpg", {"en": "El Parc", "ca": "El Parc", "es": "El Parc"}),
    ("shot-gracia.jpg", {"en": "Festa de Gràcia at night", "ca": "Festa de Gràcia a la nit", "es": "Festa de Gràcia de noche"}),
    ("shot-oldtown.jpg", {"en": "El Gòtic", "ca": "El Gòtic", "es": "El Gòtic"}),
    ("shot-ciutadella-2.jpg", {"en": "La Ciutadella (El Mamut)", "ca": "La Ciutadella (El Mamut)", "es": "La Ciutadella (El Mamut)"}),
    ("shot-guell-2.jpg", {"en": "El Mosaic (El Drac)", "ca": "El Mosaic (El Drac)", "es": "El Mosaic (El Drac)"}),
    ("shot-port-2.jpg", {"en": "El Port (Els Lleons)", "ca": "El Port (Els Lleons)", "es": "El Port (Els Lleons)"}),
    ("shot-raval-2.jpg", {"en": "Rambla del Raval (El Gat)", "ca": "Rambla del Raval (El Gat)", "es": "Rambla del Raval (El Gat)"}),
    ("shot-molina-2.jpg", {"en": "La Molina (snowcat chase)", "ca": "La Molina (persecució de la retrac)", "es": "La Molina (persecución de la máquina pisanieves)"}),
    ("shot-carmel.jpg", {"en": "Els Búnquers at dusk", "ca": "Els Búnquers al capvespre", "es": "Els Búnquers al atardecer"}),
    ("shot-sitges.jpg", {"en": "Sitges", "ca": "Sitges", "es": "Sitges"}),
    ("shot-reial.jpg", {"en": "Plaça Reial at night", "ca": "Plaça Reial a la nit", "es": "Plaça Reial de noche"}),
]

# the seven dogs: key, name, breed per language
DOGS = [
    ("millie", "Millie", {"en": "Mongrel", "ca": "Mestissa", "es": "Mestiza"}),
    ("pipa", "Pipa", {"en": "Galgo", "ca": "Llebrer", "es": "Galgo"}),
    ("mochi", "Mochi", {"en": "French bulldog", "ca": "Bulldog francès", "es": "Bulldog francés"}),
    ("bruna", "Bruna", {"en": "Gos d'atura", "ca": "Gos d'atura", "es": "Gos d'atura"}),
    ("tito", "Tito", {"en": "Chihuahua", "ca": "Chihuahua", "es": "Chihuahua"}),
    ("perla", "Perla", {"en": "Ratonero bodeguero", "ca": "Ratonero bodeguero", "es": "Ratonero bodeguero"}),
    ("duna", "Duna", {"en": "Podenco", "ca": "Podenc", "es": "Podenco"}),
]

T = {
    "en": {
        "lang_label": "Language", "title": "Press kit", "desc_meta": "Press kit for Path of Leash Resistance: description, facts, gameplay clips, screenshots, the dogs and the icon, and all of it in one download.",
        "logo_alt": "Path of Leash Resistance home",
        "pitch": "Path of Leash Resistance. Everything here may be used in coverage of the game.",
        "glance": "At a glance", "download": "DOWNLOAD THE PRESS KIT",
        "download_note": "One zip: every clip, screenshot and dog below, the icon, and this page's texts.",
        "play": "Gameplay", "play_note": "Played with real input, the interface off. Animated WebP, 480x270.",
        "features": "Key features", "about": "About the game", "facts": "Facts",
        "films": "Title and chase films", "film_fmt": "{cap} ({size} GIF)",
        "shots": "Screenshots", "shots_note": "Screenshots are 960x540 JPEG. Open one for the full size, or see every walk on <a href=\"{home}#chapters\">the main page</a>.",
        "dogs": "The dogs", "dogs_note": "Seven dogs, each with a skill of her own. Transparent PNG, 360x240.",
        "icon": "Icon", "icon_alt": "The game icon: Millie, a scruffy black dog with a red collar, on a leash", "icon_note": "256x256 PNG.",
        "contact": "Contact", "contact_lead": "Press and other questions:",
        "privacy": "Privacy", "made_by": "Made by Santtu Nykänen", "tip": "Leave a tip on Ko-fi",
        "facts_rows": [
            ("Title", "Path of Leash Resistance"),
            ("Developer", "Santtu Nykänen (solo)"),
            ("Genre", "Top-down physics comedy"),
            ("Platforms", 'Web browser (<a href="{root}play/">here</a> and on <a href="https://cyanidesayonara.itch.io/path-of-leash-resistance">itch.io</a>), Windows (<a href="https://apps.microsoft.com/detail/9p5d14v8rbqx">Microsoft Store</a> and itch.io)'),
            ("Price", "Free. No ads, no purchases, no account, plays offline"),
            ("First release", "July 13, 2026 (itch.io); Microsoft Store from September 23, 2026"),
            ("Engine", "Godot 4.7, GDScript. Every picture is drawn in code and every sound is synthesized"),
            ("Input", "Keyboard, controller, touch in the browser"),
            ("Players", "Single player"),
            ("Languages", "English, Catalan and Spanish, with place names in Catalan"),
        ],
        "txt_head": "Path of Leash Resistance: press kit",
        "txt_short": "Short description", "txt_features": "Key features", "txt_about": "About the game",
    },
    "ca": {
        "lang_label": "Idioma", "title": "Dossier de premsa", "desc_meta": "Dossier de premsa de Path of Leash Resistance: descripció, fitxa, clips de joc, captures, els gossos i la icona, i tot plegat en una sola descàrrega.",
        "logo_alt": "Inici de Path of Leash Resistance",
        "pitch": "Path of Leash Resistance. Tot el material d'aquí es pot fer servir per parlar del joc.",
        "glance": "D'un cop d'ull", "download": "DESCARREGA EL DOSSIER",
        "download_note": "Un sol zip: tots els clips, captures i gossos d'aquesta pàgina, la icona i els textos.",
        "play": "Joc", "play_note": "Jugat amb controls reals, sense interfície. WebP animat, 480x270.",
        "features": "Característiques", "about": "Sobre el joc", "facts": "Fitxa",
        "films": "Títol i pel·lícules de persecució", "film_fmt": "{cap} (GIF {size})",
        "shots": "Captures", "shots_note": "Les captures són JPEG de 960x540. Obre'n una per veure-la a mida completa, o mira tots els passejos a <a href=\"{home}#chapters\">la pàgina principal</a>.",
        "dogs": "Els gossos", "dogs_note": "Set gossos, cadascun amb una habilitat pròpia. PNG transparent, 360x240.",
        "icon": "Icona", "icon_alt": "La icona del joc: la Millie, una gossa negra i esbullada amb collar vermell i corretja", "icon_note": "PNG de 256x256.",
        "contact": "Contacte", "contact_lead": "Premsa i altres preguntes:",
        "privacy": "Privadesa", "made_by": "Fet per Santtu Nykänen", "tip": "Deixa una propina a Ko-fi",
        "facts_rows": [
            ("Títol", "Path of Leash Resistance"),
            ("Desenvolupador", "Santtu Nykänen (en solitari)"),
            ("Gènere", "Comèdia física zenital"),
            ("Plataformes", 'Navegador web (<a href="{root}play/">aquí</a> i a <a href="https://cyanidesayonara.itch.io/path-of-leash-resistance">itch.io</a>), Windows (<a href="https://apps.microsoft.com/detail/9p5d14v8rbqx">Microsoft Store</a> i itch.io)'),
            ("Preu", "Gratuït. Sense anuncis, sense compres, sense compte, funciona sense connexió"),
            ("Primera sortida", "13 de juliol de 2026 (itch.io); Microsoft Store des del 23 de setembre de 2026"),
            ("Motor", "Godot 4.7, GDScript. Cada imatge es dibuixa amb codi i cada so és sintetitzat"),
            ("Controls", "Teclat, comandament, tàctil al navegador"),
            ("Jugadors", "Un jugador"),
            ("Idiomes", "Anglès, català i castellà, amb noms de llocs en català"),
        ],
        "txt_head": "Path of Leash Resistance: dossier de premsa",
        "txt_short": "Descripció breu", "txt_features": "Característiques", "txt_about": "Sobre el joc",
    },
    "es": {
        "lang_label": "Idioma", "title": "Dossier de prensa", "desc_meta": "Dossier de prensa de Path of Leash Resistance: descripción, ficha, clips de juego, capturas, los perros y el icono, y todo en una sola descarga.",
        "logo_alt": "Inicio de Path of Leash Resistance",
        "pitch": "Path of Leash Resistance. Todo el material de aquí se puede usar para hablar del juego.",
        "glance": "De un vistazo", "download": "DESCARGA EL DOSSIER",
        "download_note": "Un solo zip: todos los clips, capturas y perros de esta página, el icono y los textos.",
        "play": "Juego", "play_note": "Jugado con controles reales, sin interfaz. WebP animado, 480x270.",
        "features": "Características", "about": "Sobre el juego", "facts": "Ficha",
        "films": "Título y películas de persecución", "film_fmt": "{cap} (GIF {size})",
        "shots": "Capturas", "shots_note": "Las capturas son JPEG de 960x540. Abre una para verla a tamaño completo, o mira todos los paseos en <a href=\"{home}#chapters\">la página principal</a>.",
        "dogs": "Los perros", "dogs_note": "Siete perros, cada uno con una habilidad propia. PNG transparente, 360x240.",
        "icon": "Icono", "icon_alt": "El icono del juego: Millie, una perra negra y greñuda con collar rojo y correa", "icon_note": "PNG de 256x256.",
        "contact": "Contacto", "contact_lead": "Prensa y otras preguntas:",
        "privacy": "Privacidad", "made_by": "Hecho por Santtu Nykänen", "tip": "Deja una propina en Ko-fi",
        "facts_rows": [
            ("Título", "Path of Leash Resistance"),
            ("Desarrollador", "Santtu Nykänen (en solitario)"),
            ("Género", "Comedia física cenital"),
            ("Plataformas", 'Navegador web (<a href="{root}play/">aquí</a> y en <a href="https://cyanidesayonara.itch.io/path-of-leash-resistance">itch.io</a>), Windows (<a href="https://apps.microsoft.com/detail/9p5d14v8rbqx">Microsoft Store</a> e itch.io)'),
            ("Precio", "Gratis. Sin anuncios, sin compras, sin cuenta, funciona sin conexión"),
            ("Primer lanzamiento", "13 de julio de 2026 (itch.io); Microsoft Store desde el 23 de septiembre de 2026"),
            ("Motor", "Godot 4.7, GDScript. Cada imagen se dibuja con código y cada sonido se sintetiza"),
            ("Controles", "Teclado, mando, táctil en el navegador"),
            ("Jugadores", "Un jugador"),
            ("Idiomas", "Inglés, catalán y castellano, con nombres de lugares en catalán"),
        ],
        "txt_head": "Path of Leash Resistance: dossier de prensa",
        "txt_short": "Descripción breve", "txt_features": "Características", "txt_about": "Sobre el juego",
    },
}

PAGES = {"en": "site/press/index.html", "ca": "site/ca/press/index.html", "es": "site/es/press/index.html"}


def images() -> list:
    """Every image the kit carries, as paths under site/img/."""
    out = [f for f, _ in PLAY] + [f for f, _, _ in FILMS] + [f for f, _ in SHOTS]
    out += [f"dog-{k}.png" for k, _, _ in DOGS] + ["icon.png"]
    return out


def e(t: str) -> str:
    return html.escape(t, quote=True)


def page(lang: str) -> str:
    t = T[lang]
    # site root and the landing page, relative to this page
    root = "../" if lang == "en" else "../../"
    home = "../"
    img = root + "img/"
    nav = []
    for code in ("en", "ca", "es"):
        if code == lang:
            href = "./"
        elif lang == "en":
            href = f"../{code}/press/"
        elif code == "en":
            href = "../../press/"
        else:
            href = f"../../{code}/press/"
        cur = ' aria-current="page"' if code == lang else ""
        nav.append(f'  <a href="{href}" lang="{code}" hreflang="{code}"{cur}>{code.upper()}</a>')
    L = []
    a = L.append
    a("<!doctype html>")
    a(f'<html lang="{lang}">')
    a("<head>")
    a('<meta charset="utf-8">')
    a('<meta name="viewport" content="width=device-width, initial-scale=1">')
    a(f"<title>{t['title']} - Path of Leash Resistance</title>")
    a(f'<meta name="description" content="{e(t["desc_meta"])}">')
    a(f'<link rel="icon" href="{img}icon.png">')
    a(f'<link rel="stylesheet" href="{root}palette.css">')
    a(f'<link rel="stylesheet" href="{root}style.css">')
    a("</head>")
    a("<body>")
    a('<div class="tiles"></div>')
    a('<div class="wrap">')
    a("")
    a("<!-- written by tools/site_press.py; edit it there -->")
    a(f'<nav class="lang" aria-label="{t["lang_label"]}">')
    L.extend(nav)
    a("</nav>")
    a("")
    a('<header class="top">')
    a(f'  <a href="{home}"><img class="logo" src="{img}icon.png" alt="{e(t["logo_alt"])}" width="80" height="80"></a>')
    a(f"  <h1>{t['title']}</h1>")
    a(f'  <p class="pitch">{e(t["pitch"])}</p>')
    a("</header>")
    a("")
    a(f"<h2>{t['glance']}</h2>")
    a('<div class="card glance">')
    a("<!-- filled by tools/site_copy.py from store/listing.md; edit it there -->")
    a('<p class="glance-short"><!-- gen:short --><!-- /gen:short --></p>')
    a(f'<p class="cta"><a class="play" href="{root}press/{ZIP_NAME}" download>{t["download"]}</a></p>')
    a(f'<p class="note">{e(t["download_note"])}</p>')
    a("</div>")
    a("")
    a(f"<h2>{t['play']}</h2>")
    a('<div class="beats">')
    for i, (f, by) in enumerate(PLAY):
        title, alt = by[lang]
        a('  <div class="beat">')
        a(f'    <a href="{img}{f}"><img class="beat-clip" src="{img}{f}" alt="{e(alt)}" width="480" height="270" loading="lazy"></a>')
        a(f'    <span class="beat-num">{e(title)}</span>')
        a(f"    <p>{e(alt)}</p>")
        a("  </div>")
    a("</div>")
    a(f'<p class="note">{e(t["play_note"])}</p>')
    a("")
    a(f"<h2>{t['features']}</h2>")
    a('<div class="card">')
    a("<!-- filled by tools/site_copy.py from store/listing.md; edit it there -->")
    a('<ul class="press-features">')
    a("<!-- gen:featurelist -->")
    a("<!-- /gen:featurelist -->")
    a("</ul>")
    a("</div>")
    a("")
    a(f"<h2>{t['about']}</h2>")
    a('<div class="card">')
    a("<!-- filled by tools/site_copy.py from store/listing.md; edit it there -->")
    a("<!-- gen:description -->")
    a("<!-- /gen:description -->")
    a("</div>")
    a("")
    a(f"<h2>{t['facts']}</h2>")
    a('<div class="card">')
    a('<dl class="facts">')
    for k, v in t["facts_rows"]:
        a(f"  <dt>{k}</dt><dd>{v.format(root=root)}</dd>")
    a("  <!-- Google Play and Steam join the platforms line when they exist -->")
    a("</dl>")
    a("</div>")
    a("")
    a(f"<h2>{t['films']}</h2>")
    a('<div class="grid">')
    for f, size, by in FILMS:
        cap, alt = by[lang]
        w, h = size.split("x")
        a(f'  <figure><a href="{img}{f}"><img src="{img}{f}" alt="{e(alt)}" width="{w}" height="{h}" loading="lazy"></a>'
          f'<figcaption>{e(t["film_fmt"].format(cap=cap, size=size))}</figcaption></figure>')
    a("</div>")
    a("")
    a(f"<h2>{t['shots']}</h2>")
    a('<div class="grid">')
    for f, by in SHOTS:
        a(f'  <figure><a href="{img}{f}"><img src="{img}{f}" alt="{e(by[lang])}" width="960" height="540" loading="lazy"></a>'
          f"<figcaption>{e(by[lang])}</figcaption></figure>")
    a("</div>")
    a(f'<p class="note">{t["shots_note"].format(home=home)}</p>')
    a("")
    a(f"<h2>{t['dogs']}</h2>")
    a('<div class="grid press-dogs">')
    for k, name, breed in DOGS:
        a(f'  <figure><a href="{img}dog-{k}.png"><img src="{img}dog-{k}.png" alt="{e(name)}, {e(breed[lang])}" width="360" height="240" loading="lazy"></a>'
          f"<figcaption>{e(name)} &middot; {e(breed[lang])}</figcaption></figure>")
    a("</div>")
    a(f'<p class="note">{e(t["dogs_note"])}</p>')
    a("")
    a(f"<h2>{t['icon']}</h2>")
    a('<div class="card press-icon">')
    a(f'  <a href="{img}icon.png"><img src="{img}icon.png" alt="{e(t["icon_alt"])}" width="128" height="128"></a>')
    a(f"  <p>{t['icon_note']}</p>")
    a("</div>")
    a("")
    a(f"<h2>{t['contact']}</h2>")
    a('<div class="card">')
    a(f'  <p style="margin:0">{t["contact_lead"]} <a href="mailto:{CONTACT}">{CONTACT}</a></p>')
    a("</div>")
    a("")
    a("<footer>")
    priv = '<a href="../privacy/">' if lang == "en" else '<a href="../../privacy/" hreflang="en">'
    a(f'  <a href="{home}">Path of Leash Resistance</a> &middot; {priv}{t["privacy"]}</a> &middot; {t["made_by"]} &middot; <a href="https://ko-fi.com/santtunykanen" rel="noopener">{t["tip"]}</a>')
    a("</footer>")
    a("")
    a("</div>")
    a("</body>")
    a("</html>")
    return "\n".join(L) + "\n"


def built(lang: str, vals: dict) -> str:
    return site_copy.fill(page(lang), vals)


def texts(lang: str, vals: dict) -> str:
    """The kit's texts as plain text, for the zip."""
    import re
    t = T[lang]
    def plain(s):
        s = re.sub(r"<[^>]+>", "", s)
        return html.unescape(s).strip()
    out = [t["txt_head"], "", t["txt_short"], plain(vals["short"]), "", t["txt_features"]]
    out += ["- " + plain(li) for li in vals["featurelist"].splitlines() if li.strip()]
    out += ["", t["txt_about"]]
    out += [plain(p) + "\n" for p in vals["description"].splitlines() if p.strip()]
    out += [t["facts"]]
    out += [f"{k}: {plain(v.format(root=''))}" for k, v in t["facts_rows"]]
    out += ["", t["contact"], f"{t['contact_lead']} {CONTACT}"]
    return "\n".join(out).rstrip() + "\n"


def write_zip(site_dir: str, by_lang: dict) -> str:
    imgs = os.path.join(site_dir, "img")
    missing = [f for f in images() if not os.path.isfile(os.path.join(imgs, f))]
    if missing:
        raise SystemExit("press kit images missing: " + ", ".join(missing))
    os.makedirs(os.path.join(site_dir, "press"), exist_ok=True)
    out = os.path.join(site_dir, "press", ZIP_NAME)
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for f in images():
            sub = ("gameplay" if f.startswith("play-") else "films" if f.endswith(".gif")
                   else "screenshots" if f.startswith("shot-") else "dogs" if f.startswith("dog-") else "")
            arc = f"path-of-leash-resistance/{sub + '/' if sub else ''}{f}"
            z.write(os.path.join(imgs, f), arc)
        for lang in ("en", "ca", "es"):
            z.writestr(f"path-of-leash-resistance/press-{lang}.txt", texts(lang, by_lang[lang]))
    return out


def main() -> int:
    args = sys.argv[1:]
    check = "--check" in args
    for a in args:
        if a.startswith("--from="):
            site_copy.SRC = os.path.abspath(a[len("--from="):])
    by_lang = {lang: site_copy.blocks(lang) for lang in ("en", "ca", "es")}
    for a in args:
        if a.startswith("--zip="):
            out = write_zip(os.path.abspath(a[len("--zip="):]), by_lang)
            print(f"press kit: {out} ({os.path.getsize(out) // 1024} KB)")
            return 0
    missing = [f for f in images() if not os.path.isfile(os.path.join(ROOT, "site", "img", f))]
    if missing:
        print("press kit images missing from site/img: " + ", ".join(missing))
        return 1
    stale = []
    for lang, rel in PAGES.items():
        p = os.path.join(ROOT, rel)
        new = built(lang, by_lang[lang])
        old = open(p, encoding="utf-8", newline="").read() if os.path.isfile(p) else ""
        if new != old:
            stale.append(rel)
            if not check:
                with open(p, "w", encoding="utf-8", newline="") as fh:
                    fh.write(new)
    if check and stale:
        print("stale press kit, run python tools/site_press.py and commit: " + ", ".join(stale))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
