#!/usr/bin/env bash
# Drift test for the agent files: CLAUDE.md, AGENTS.md and .claude/skills/*/SKILL.md.
# Run from the repository root:  bash tests/test_agent_files.sh          (exit 0 = all checks pass)
#   bash tests/test_agent_files.sh --online                  also check routes against <API base>/openapi.json
#   bash tests/test_agent_files.sh --transcript FILE         check a saved agent answer for unknown functions or routes
# Checks: 1 exports read from EXPORTS_FROM; 2 every cited function exists; 3 every export is in a task skill;
# 4 every REST route in si-rest-api is one of the 28 public routes; 5 relative links resolve and every http(s)
# address is in .claude/links.csv; 6 front matter; 7 sizes (SKILL.md < 150 lines, CLAUDE.md < 200, no paragraph
# over 400 characters, exactly 7 skills); 8 no secrets or private paths; 9 AGENTS.md mentions CLAUDE.md.
set -u
cd "$(dirname "$0")/.."

# The one line that differs between the R and the Python repo.
EXPORTS_FROM="NAMESPACE"

PY=${PYTHON:-python3}
command -v "$PY" >/dev/null 2>&1 || PY=python

MODE="repo"; ONLINE=0; TRANSCRIPT=""
while [ $# -gt 0 ]; do
  case "$1" in
    --online) ONLINE=1 ;;
    --transcript) MODE="transcript"; shift; TRANSCRIPT="${1:-}" ;;
  esac
  shift
done

FILES="CLAUDE.md AGENTS.md $(ls .claude/skills/*/SKILL.md)"
export EXPORTS_FROM MODE ONLINE TRANSCRIPT

"$PY" -I - $FILES <<'PY'
import csv, json, os, re, sys, urllib.request

files = sys.argv[1:]
fails = []
def bad(msg):
    fails.append(msg)
    print("FAIL: " + msg)

env = os.environ
mode = env.get("MODE", "repo")

# ---- 1. exports ------------------------------------------------------------------------------------------
EXPORTS = set()
src = env.get("EXPORTS_FROM", "NAMESPACE")
for line in open(src, encoding="utf-8"):
    m = re.match(r"^export\(([^)]+)\)", line)
    if m:
        EXPORTS.add(m.group(1).strip())
ALLOW = set("library Sys.getenv Sys.sleep install_github citation vignette head print nrow".split())

API_BASE = "https://socialinfrastructure.info/content/7194022a-1e64-433b-894c-f992d5ca5aca"
ROUTES = [
    "/", "/health", "/meta",
    "/sites/stats", "/cities", "/cities/{id_or_name}", "/cities/{id_or_name}/meta",
    "/cities/{id_or_name}/sites", "/cities/{id_or_name}/sites/geojson", "/cities/{id_or_name}/grid/geojson",
    "/cities/{id_or_name}/grid/infra/geojson", "/cities/{id_or_name}/summary",
    "/locations", "/locations/suggest", "/locations/ranks", "/locations/resolve/{id_or_name}",
    "/locations/{location_id}/sites/geojson",
    "/scorecard", "/scorecard/cities", "/scorecard/rankings", "/scorecard/compare", "/scorecard/random",
    "/scorecard/{id_or_name}", "/scorecard/{id_or_name}/breakdown", "/benchmarks",
    "/access/summary", "/access/{location_id}", "/access/{location_id}/surface",
]
assert len(ROUTES) == 28

if env.get("ONLINE") == "1" and mode == "repo":
    try:
        spec = json.load(urllib.request.urlopen(API_BASE + "/openapi.json", timeout=20))
        ROUTES = list(spec["paths"].keys())
        print("online: %d routes read from openapi.json" % len(ROUTES))
    except Exception as e:
        bad("--online: could not read openapi.json: %s" % e)

def route_re(r):
    return re.compile("^" + re.sub(r"\\\{[^}]*\\\}", "[^/]+", re.escape(r)) + "$")
ROUTE_RES = [route_re(r) for r in ROUTES]
def route_ok(s):
    s = s.split("?")[0]
    if len(s) > 1:
        s = s.rstrip("/")
    return any(rx.match(s) for rx in ROUTE_RES)

CALL_TICK = re.compile(r"`(?:si\.)?([A-Za-z_][A-Za-z0-9_]*)\(")
CALL_CODE = re.compile(r"(?<![A-Za-z0-9_.$])((?:si\.)?[A-Za-z_][A-Za-z0-9_.]*)\(")
PREFIX = ("get_", "search_", "submit_", "sign_", "send_", "delete_", "client", "si.")
FENCE = re.compile(r"^```+\s*([A-Za-z]*)\s*$")

def fenced_blocks(text):
    out, cur, lang = [], None, ""
    for ln in text.splitlines():
        m = FENCE.match(ln.strip())
        if m:
            if cur is None:
                cur, lang = [], m.group(1).lower()
            else:
                out.append((lang, "\n".join(cur)))
                cur = None
        elif cur is not None:
            cur.append(ln)
    return out

def unknown_functions(text, all_text_calls=False):
    bad_names = set()
    for name in CALL_TICK.findall(text):
        if name not in EXPORTS and name not in ALLOW:
            bad_names.add(name)
    blocks = fenced_blocks(text)
    code = [b for lang, b in blocks if lang in ("r", "python", "py", "")] if not all_text_calls else [text]
    for b in code:
        for name in CALL_CODE.findall(b):
            if name.startswith(PREFIX) and name not in EXPORTS and name not in ALLOW:
                bad_names.add(name)
    return bad_names

def route_candidates(text, quoted=False):
    c = set(re.findall(r"`(/[^`\s]*)`", text))
    if quoted:
        c |= set(re.findall(r"[\"'](/[A-Za-z0-9_{}/.\-?=&]*)[\"']", text))
    return c

# ---- transcript mode ---------------------------------------------------------------------------------------
if mode == "transcript":
    tf = env.get("TRANSCRIPT", "")
    if not tf or not os.path.exists(tf):
        print("FAIL: --transcript needs an existing FILE")
        sys.exit(1)
    text = open(tf, encoding="utf-8", errors="replace").read()
    unk = unknown_functions(text, all_text_calls=True)
    unk_routes = sorted(r for r in route_candidates(text, quoted=True) if not route_ok(r))
    for n in sorted(unk):
        print("UNKNOWN FUNCTION: " + n)
    for r in unk_routes:
        print("UNKNOWN ROUTE: " + r)
    print("transcript: %d unknown functions, %d unknown routes" % (len(unk), len(unk_routes)))
    sys.exit(1 if (unk or unk_routes) else 0)

# ---- repo mode ---------------------------------------------------------------------------------------------
links = set()
try:
    links = {r["url"] for r in csv.DictReader(open(".claude/links.csv", encoding="utf-8"))}
except Exception as e:
    bad(".claude/links.csv: " + str(e))

MD = re.compile(r"\]\(<?([^)\s>]+)>?\)")
URL = re.compile(r"https?://[^\s)<>`\"']+")
SECRETS = ["sk_live_", "eyJ", "SUPABASE_SERVICE", "C:\\Users", "/Users/", "github.com/timothyfraser/scorecard"]
EMAIL = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[A-Za-z0-9.-]+")

used_text = {}
for f in files:
    text = open(f, encoding="utf-8").read()
    used_text[f] = text
    lines = text.splitlines()
    base = os.path.dirname(f)

    # 6 front matter
    if f.endswith("SKILL.md"):
        if not text.startswith("---"):
            bad(f + ": no front matter")
        else:
            fm = text.split("---", 2)[1]
            for key in ("name", "description"):
                if not re.search(r"^" + key + r":\s*\S", fm, re.M):
                    bad(f + ": front matter has no " + key)
            m = re.search(r"^name:\s*(\S+)", fm, re.M)
            if m and m.group(1) != os.path.basename(base):
                bad(f + ": name " + m.group(1) + " is not the folder name")
        if len(lines) >= 150:
            bad(f + ": %d lines (limit 149)" % len(lines))
    # 7 sizes
    if f == "CLAUDE.md" and len(lines) >= 200:
        bad(f + ": %d lines (limit 199)" % len(lines))
    if f == "AGENTS.md" and len(lines) >= 12:
        bad(f + ": %d lines (limit 11)" % len(lines))
    para, infence = [], False
    def flush():
        global para
        if len(" ".join(para)) > 400:
            bad(f + ": paragraph over 400 characters: " + para[0][:50])
        para = []
    for ln in lines + [""]:
        s = ln.strip()
        if FENCE.match(s):
            flush(); infence = not infence; continue
        if infence:
            continue
        if not s or s.startswith("#") or s.startswith("|") or s.startswith("---"):
            flush(); continue
        if re.match(r"^([-*]|\d+\.)\s", s):
            flush()
        para.append(s)
    # 5 links
    for t in MD.findall(text):
        if re.match(r"^(https?:|mailto:)", t) or t.startswith("#"):
            continue
        target = os.path.normpath(os.path.join(base, t.split("#")[0])).replace(os.sep, "/")
        if not os.path.exists(target):
            bad(f + ": broken link " + t)
    for u in URL.findall(text):
        u = u.rstrip(".,;:")
        if u not in links:
            bad(f + ": address not in .claude/links.csv: " + u)
    # 8 secrets and private paths
    for s in SECRETS:
        if s in text:
            bad(f + ": contains " + s)
    for e in EMAIL.findall(text):
        if e != "you@example.com":
            bad(f + ": email address " + e)
    # 2 cited functions exist
    for name in sorted(unknown_functions(text)):
        bad(f + ": cites a function that is not exported: " + name)

# 4 routes in si-rest-api
rest = ".claude/skills/si-rest-api/SKILL.md"
if rest in used_text:
    for r in sorted(route_candidates(used_text[rest])):
        if not route_ok(r):
            bad(rest + ": route not in the public list: " + r)

# 3 every export in a task skill
task = [t for f, t in used_text.items() if f.endswith("SKILL.md") and "/si-" in f]
for name in sorted(EXPORTS):
    if not any(re.search(r"\b" + re.escape(name) + r"\b", t) for t in task):
        bad("export not covered by any task skill: " + name)

# 9 AGENTS.md
if "CLAUDE.md" not in used_text.get("AGENTS.md", ""):
    bad("AGENTS.md does not mention CLAUDE.md")

# 7 exactly 7 skills
n = len([f for f in files if f.endswith("SKILL.md")])
if n != 7:
    bad("expected 7 skills, found %d" % n)

print("test_agent_files: " + ("FAILED" if fails else "all checks pass"))
sys.exit(1 if fails else 0)
PY
exit $?
