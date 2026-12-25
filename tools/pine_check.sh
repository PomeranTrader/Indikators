#!/usr/bin/env bash
# Skompiluje Pine skripty cez verejný endpoint TradingView (pine-facade translate_light).
# Použitie: tools/pine_check.sh subor1.pine [subor2.pine ...]
# Vypíše chyby a varovania s číslom riadku. Návratový kód 1, ak má niektorý súbor chybu.
set -u
rc=0
for f in "$@"; do
  echo "===== $f"
  out=$(curl -sS --max-time 120 -X POST "https://pine-facade.tradingview.com/pine-facade/translate_light" \
    -H "Origin: https://www.tradingview.com" -H "Referer: https://www.tradingview.com/" -F "source=<$f")
  python3 - "$out" <<'PY' || rc=1
import sys, json
try:
    j = json.loads(sys.argv[1])
except Exception:
    print("RAW:", sys.argv[1][:1000]); sys.exit(1)
r = j.get("result", {}) if isinstance(j.get("result"), dict) else {}
errs = r.get("errors2") or r.get("errors") or []
warns = r.get("warnings2") or r.get("warnings") or []
for e in errs:
    s = e.get("start", {}); msg = e.get("message", "")
    for k, v in (e.get("ctx") or {}).items(): msg = msg.replace("{" + k + "}", str(v))
    print(f"ERROR   line {s.get('line')}:{s.get('column')}  {e.get('code','')}  {msg}")
for w in warns:
    s = w.get("start", {}); msg = w.get("message", "")
    for k, v in (w.get("ctx") or {}).items(): msg = msg.replace("{" + k + "}", str(v))
    print(f"WARNING line {s.get('line')}:{s.get('column')}  {w.get('code','')}  {msg}")
if not j.get("success", False) or errs:
    print("RESULT: CHYBA"); sys.exit(1)
print("RESULT: OK" + ("" if not warns else f" ({len(warns)} varovaní)"))
PY
done
exit $rc
