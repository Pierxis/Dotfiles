#!/usr/bin/env python3
"""Backend de las paginas "Temas Live" y "Estilos" de Configuracion.

  temas.py search FUENTE [--query Q] [--page N]     -> JSON {items, more} o {error}
  temas.py apply  FUENTE REF NOMBRE                 -> lineas de estado; la ultima es OK o ERROR
  temas.py style  ID | restore
"""
import argparse, fcntl, html, json, os, re, shutil, subprocess, sys, tempfile
import urllib.error, urllib.parse, urllib.request
from pathlib import Path

HOME = Path.home()
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config"))
SHELL_JSON = CONFIG / "illogical-impulse/config.json"
SNAPSHOT = CONFIG / "illogical-impulse/config.antes-de-estilos.json"
CACHE = Path(os.environ.get("XDG_CACHE_HOME", HOME / ".cache")) / "quickshell/temas"
SWITCH = Path(__file__).resolve().parent.parent / "colors/switchwall.sh"
UA = {"User-Agent": "Mozilla/5.0 (X11; Linux x86_64)"}
FPS = 30
VIDEO = {".mp4", ".webm", ".mkv", ".mov"}
IMAGE = {".jpg", ".jpeg", ".png", ".webp"}
HOSTS = ("motionbgs.com", "konachan.net", "konachan.com")


def walls():
    try:
        d = subprocess.run(["xdg-user-dir", "PICTURES"], capture_output=True, text=True).stdout.strip()
    except OSError:
        d = ""
    return Path(d or HOME / "Pictures") / "Wallpapers"


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=25) as r:
        return r.read()


def slug(s):
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")[:70] or "fondo"


def say(msg):
    print(msg, flush=True)


# ---------- busqueda ----------
def motionbgs(q, page):
    base = "https://motionbgs.com"
    if q:
        url = f"{base}/search?" + urllib.parse.urlencode({"q": q, "page": page})
    else:
        url = f"{base}/4k/" + (f"{page}/" if page > 1 else "")
    doc = get(url).decode("utf-8", "replace")
    items, seen = [], set()
    for title, body in re.findall(r'<a title="([^"]+)" href=/[^ >]+>(.*?)</a>', doc, re.S):
        m = re.search(r"/i/c/364x205/media/(\d+)/[^ >\"]+?\.jpg(?=[ >\"])", body)
        if not m or m[1] in seen:
            continue
        seen.add(m[1])
        is4k = "3840x2160" in m[0] or "4k" in re.sub(r"<[^>]+>", " ", body).lower()
        items.append({"ref": m[1], "name": html.unescape(title).removesuffix(" live wallpaper"),
                      "thumb": base + m[0], "tag": "4K" if is4k else "LIVE", "live": True})
    # El buscador del sitio repite la primera pagina; solo la seccion 4K tiene paginas.
    return items, not q and len(items) >= 10


def konachan(q, page, live):
    # Siempre "safe": se descarta cualquier otro rating escrito en la busqueda.
    words = [w for w in q.split() if not w.lower().lstrip("-").startswith(("rating:", "order:"))]
    tags = ["rating:safe", "order:score"] + (["animated"] if live else ["width:2560.."]) + words
    url = "https://konachan.net/post.json?" + urllib.parse.urlencode(
        {"limit": 30, "page": page, "tags": " ".join(tags)})
    data = json.loads(get(url))
    items = []
    for p in data:
        if p.get("rating") != "s" or not p.get("file_url"):
            continue
        if live and p["width"] < 1000:  # GIF diminutos: se verian borrosos
            continue
        name = " ".join(p["tags"].split()[:5]).replace("_", " ")
        items.append({"ref": p["file_url"], "name": name, "id": p["id"], "thumb": p["preview_url"],
                      "tag": f'{p["width"]}×{p["height"]}', "live": live})
    return items, len(data) == 30


def local(q):
    items = []
    (CACHE / "thumbs").mkdir(parents=True, exist_ok=True)
    files = [f for f in walls().rglob("*") if f.is_file() and f.suffix.lower() in VIDEO | IMAGE]
    for f in sorted(files, key=lambda f: -f.stat().st_mtime):
        if q.lower() not in f.stem.lower():
            continue
        live, thumb = f.suffix.lower() in VIDEO, f
        if live:
            thumb = CACHE / "thumbs" / f"{slug(f.stem)}-{int(f.stat().st_mtime)}.jpg"
            if not thumb.exists():
                subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(f), "-frames:v", "1",
                                "-vf", "scale=546:-2", str(thumb)], stdin=subprocess.DEVNULL)
        items.append({"ref": str(f), "name": f.stem.replace("-", " "), "live": live,
                      "thumb": "file://" + urllib.parse.quote(str(thumb)), "tag": "LIVE" if live else "IMG"})
    return items, False


def community(q, page):
    url = "https://api.github.com/search/repositories?" + urllib.parse.urlencode(
        {"q": f"{q or 'quickshell'} hyprland", "sort": "stars", "per_page": 18, "page": page})
    data = json.loads(get(url))
    return [{"ref": r["html_url"], "name": r["full_name"], "desc": r["description"] or "",
             "thumb": f'https://opengraph.githubassets.com/1/{r["full_name"]}',
             "tag": f'★ {r["stargazers_count"]}', "live": False} for r in data["items"]
            ], data["total_count"] > page * 18


def search(a):
    q = a.query.strip()
    try:
        items, more = {"motionbgs": lambda: motionbgs(q, a.page),
                       "konachan": lambda: konachan(q, a.page, False),
                       "konachan_live": lambda: konachan(q, a.page, True),
                       "local": lambda: local(q),
                       "community": lambda: community(q, a.page)}[a.source]()
        print(json.dumps({"items": items, "more": more}))
    except urllib.error.HTTPError as e:
        print(json.dumps({"error": f"El sitio respondió con error {e.code}. Prueba en un minuto."}))
    except (OSError, ValueError, KeyError) as e:
        print(json.dumps({"error": f"No se pudo buscar: {e}"}))


# ---------- aplicar fondo ----------
def download(url, dest):
    host = urllib.parse.urlparse(url).hostname or ""
    if not url.startswith("https://") or not any(host == h or host.endswith("." + h) for h in HOSTS):
        raise RuntimeError("origen no permitido")
    with urllib.request.urlopen(urllib.request.Request(
            url, headers=UA | {"Referer": f"https://{host}/"}), timeout=30) as r, open(dest, "wb") as f:
        if "text/html" in r.headers.get("Content-Type", ""):
            raise RuntimeError("el sitio no devolvió un archivo")
        total, done, last = int(r.headers.get("Content-Length") or 0), 0, -1
        while chunk := r.read(1 << 18):
            f.write(chunk)
            done += len(chunk)
            pct = done * 100 // total if total else 0
            if pct // 5 != last:
                last = pct // 5
                say(f"Descargando… {pct}%")
        if total and done != total:
            raise RuntimeError("descarga incompleta")


def screen():
    try:
        mons = json.loads(subprocess.run(["hyprctl", "monitors", "-j"], capture_output=True, text=True).stdout)
        m = max(mons, key=lambda m: m["width"] * m["height"])
        w, h = m["width"], m["height"]
        if m.get("transform", 0) % 2:
            w, h = h, w
        return w // 2 * 2, h // 2 * 2
    except (OSError, ValueError, KeyError):
        return 1920, 1080


def convert(src, dest):
    """Recorta a la pantalla y deja el video a 30 fps."""
    w, h = screen()
    vf = (f"fps={FPS},scale={w}:{h}:force_original_aspect_ratio=increase:flags=lanczos,"
          f"crop={w}:{h},setsar=1,format=yuv420p")
    tmp = dest.with_suffix(".part.mp4")
    encoders = (["-c:v", "hevc_nvenc", "-preset", "p5", "-rc", "vbr", "-cq", "21", "-b:v", "0", "-tag:v", "hvc1"],
                ["-c:v", "libx264", "-preset", "veryfast", "-crf", "18"])
    err = ""
    for enc in encoders:
        r = subprocess.run(["nice", "-n", "10", "ffmpeg", "-v", "error", "-y", "-i", str(src), "-an", "-vf", vf,
                            *enc, "-movflags", "+faststart", str(tmp)],
                           stdin=subprocess.DEVNULL, capture_output=True, text=True)
        if r.returncode == 0:
            tmp.replace(dest)
            return
        err = r.stderr.strip()[-200:]
    tmp.unlink(missing_ok=True)
    raise RuntimeError(f"no se pudo convertir: {err}")


def switchwall(*args):
    r = subprocess.run([str(SWITCH), *args], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                       stderr=subprocess.DEVNULL, start_new_session=True)
    if r.returncode:
        raise RuntimeError(f"switchwall.sh terminó con código {r.returncode}")


def fetch(source, ref, name):
    if source == "local":
        f = Path(ref)
        if not f.is_file():
            raise RuntimeError("el archivo ya no existe")
        return f
    live = source != "konachan"
    folder = walls() / ("Animados" if live else "Konachan")
    folder.mkdir(parents=True, exist_ok=True)
    if source == "motionbgs":
        if not ref.isdigit():
            raise RuntimeError("referencia no válida")
        dest = folder / f"{slug(name)}-{ref}.mp4"
    else:
        ext = Path(urllib.parse.urlparse(ref).path).suffix.lower()
        if not live and ext not in IMAGE:
            raise RuntimeError(f"formato no compatible: {ext}")
        post = re.search(r"/(?:image|jpeg)/([0-9a-f]{32})", ref)
        if not post:
            raise RuntimeError("referencia no válida")
        dest = folder / f"{slug(name)}-{post[1][:10]}{'.mp4' if live else ext}"
    if dest.exists():
        return dest
    with tempfile.TemporaryDirectory(dir=folder, prefix=".descarga-") as t:
        raw = Path(t) / "original"
        if source == "motionbgs":
            try:
                download(f"https://motionbgs.com/dl/4k/{ref}", raw)
            except (urllib.error.HTTPError, RuntimeError):
                say("Sin versión 4K, uso HD…")
                download(f"https://motionbgs.com/dl/hd/{ref}", raw)
        else:
            download(ref, raw)
        if live:
            say("Ajustando a tu pantalla (30 fps)…")
            convert(raw, dest)
        else:
            shutil.move(raw, dest)
    return dest


def apply(a):
    CACHE.mkdir(parents=True, exist_ok=True)
    with open(CACHE / "lock", "w") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except OSError:
            say("ERROR ya hay otro fondo en proceso")
            return 1
        try:
            f = fetch(a.source, a.ref, a.name)
            if not a.no_switch:
                say("Aplicando fondo y colores…")
                switchwall("--image", str(f))
            say(f"OK {f}")
        except (OSError, RuntimeError) as e:
            say(f"ERROR {e}")
            return 1
    return 0


# ---------- estilos ----------
def look(bar, clock="cookie", transparent=False, dock=False, family="ii"):
    return {"panelFamily": family,
            "bar": {"vertical": False, "bottom": False, "cornerStyle": 0, "borderless": False,
                    "showBackground": True, "verbose": True} | bar,
            "dock": {"enable": dock, "pinnedOnStartup": dock},
            "appearance": {"transparency": {"enable": transparent}},
            "background": {"widgets": {"clock": {"style": clock}}}}


STYLES = {
    "cristal": look({"cornerStyle": 1}, "digital", transparent=True),
    "minimal": look({"showBackground": False, "borderless": True, "verbose": False}, "digital"),
    "lateral": look({"vertical": True, "cornerStyle": 1}),
    "dock": look({"cornerStyle": 2}, "digital", transparent=True, dock=True),
    "inferior": look({"bottom": True}),
    "windows": look({}, family="waffle"),
}
PALETTES = {"catppuccin": "#cba6f7", "nord": "#88c0d0", "gruvbox": "#fabd2f", "dracula": "#bd93f9",
            "tokyonight": "#7aa2f7", "rosepine": "#ebbcba", "everforest": "#a7c080", "neon": "#ff2e97"}


def merge(dst, src):
    for k, v in src.items():
        if isinstance(v, dict):
            merge(dst.setdefault(k, {}), v)
        else:
            dst[k] = v


def pick(src, shape):
    return {k: pick(src.get(k, {}), v) if isinstance(v, dict) else src[k]
            for k, v in shape.items() if k in src}


def style(a):
    cfg = json.loads(SHELL_JSON.read_text())
    if a.id == "restore":
        if not SNAPSHOT.exists():
            say("OK nada que restaurar")
            return 0
        patch = pick(json.loads(SNAPSHOT.read_text()), STYLES["cristal"])
    elif a.id in STYLES:
        if not SNAPSHOT.exists():
            shutil.copy2(SHELL_JSON, SNAPSHOT)
        patch = STYLES[a.id]
    elif a.id in PALETTES or a.id == "wallpaper":
        try:
            # Vacio = colores sacados del fondo. "--color clear" no toca el fondo.
            if a.id == "wallpaper":
                merge(cfg, {"appearance": {"palette": {"accentColor": ""}}})
                write(cfg)
                switchwall("--noswitch")
            else:
                switchwall("--noswitch", "--color", PALETTES[a.id])
            say("OK")
            return 0
        except RuntimeError as e:
            say(f"ERROR {e}")
            return 1
    else:
        say("ERROR estilo desconocido")
        return 1
    merge(cfg, patch)
    write(cfg)
    say("OK")
    return 0


def write(cfg):
    tmp = SHELL_JSON.with_suffix(".json.temas")
    tmp.write_text(json.dumps(cfg, indent=2, ensure_ascii=False))
    tmp.replace(SHELL_JSON)


p = argparse.ArgumentParser()
s = p.add_subparsers(dest="cmd", required=True)
x = s.add_parser("search"); x.add_argument("source"); x.add_argument("--query", default=""); x.add_argument("--page", type=int, default=1)
x = s.add_parser("apply"); x.add_argument("source"); x.add_argument("ref"); x.add_argument("name"); x.add_argument("--no-switch", action="store_true")
x = s.add_parser("style"); x.add_argument("id")
a = p.parse_args()
sys.exit({"search": search, "apply": apply, "style": style}[a.cmd](a))
