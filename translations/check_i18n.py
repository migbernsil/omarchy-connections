#!/usr/bin/env python3
"""Check translation catalogs against i18n/en.json.

Usage: python3 translations/check_i18n.py [code ...]   (no codes: every catalog)

Checks: valid JSON, same keys in the same order as en.json, the same %1/%2
placeholders and icon glyphs, plural entries as objects with an "other" form,
no empty strings, and hint.* examples left unchanged (except hint.mtu/hint.mac).
"""
import json, os, re, sys
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "i18n") + os.sep
en=json.load(open(D+"en.json"))
PUA=re.compile(r'[-\U000f0000-\U000fffff]')
rc=0
codes = sys.argv[1:] or sorted(f[:-5] for f in os.listdir(D) if f.endswith(".json") and f != "en.json")
for code in codes:
    errs=[]
    try:
        raw=open(D+code+".json",encoding="utf-8").read(); tr=json.loads(raw)
    except Exception as e:
        print(code,"INVALID",e); rc=1; continue
    if list(tr.keys())!=list(en.keys()):
        miss=[k for k in en if k not in tr]; extra=[k for k in tr if k not in en]
        errs.append(f"keys differ: missing={miss[:10]} extra={extra[:10]} (if both empty: order differs)")
    for k,v in en.items():
        t=tr.get(k)
        if t is None: continue
        if isinstance(v,dict):
            if not isinstance(t,dict) or "other" not in t: errs.append(f"{k}: must be a plural object with 'other'"); continue
            vals=list(t.values()); ref=v["other"]
        else:
            if not isinstance(t,str): errs.append(f"{k}: must be a string"); continue
            vals=[t]; ref=v
        for tv in vals:
            if sorted(set(re.findall(r'%\d',ref)))!=sorted(set(re.findall(r'%\d',tv))): errs.append(f"{k}: placeholders {re.findall(r'%\d',ref)} vs {re.findall(r'%\d',tv)}")
            if sorted(PUA.findall(ref))!=sorted(PUA.findall(tv)): errs.append(f"{k}: icon glyphs differ")
            if tv.strip()=="" and ref.strip()!="": errs.append(f"{k}: empty")
        if k.startswith("hint.") and k not in ("hint.mtu","hint.mac") and t!=v: errs.append(f"{k}: hint must be unchanged")
    if not raw.endswith("\n"): errs.append("no trailing newline")
    print(code, "ok" if not errs else "ERRORS"); [print("  ",e) for e in errs[:40]]
    rc|=bool(errs)
sys.exit(rc)
