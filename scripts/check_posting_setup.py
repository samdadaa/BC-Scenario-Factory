#!/usr/bin/env python3
"""Local consistency check of Resources/Charts/PostingSetup.csv against SKR03.csv / SKR04.csv (SCF-FIN, SF-062).

Python 3 standard library only. Run from the project root: python3 -I scripts/check_posting_setup.py
Checks: header, field counts per row kind, every referenced account exists in the chart data of both charts,
unique keys, range rules (no overlap-free requirement, first match wins), and the classification coverage of the
directly postable purchase accounts. Exit code 1 on any hard error; unclassified accounts are only listed.
"""
import sys
from collections import Counter, OrderedDict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CH = ROOT / "Resources" / "Charts"
WIDTH = {"GROUP": 8, "VATBUS": 4, "VATPROD": 4, "VATROW": 11, "DISC": 10, "PARTNER": 5, "BANK": 5, "RANGE": 5}
PAIR_FIELDS = {"GROUP": (7, 8), "VATROW": (9, 10, 11), "DISC": tuple(range(2, 11)), "PARTNER": tuple(range(2, 6)), "BANK": (5,)}
ALIAS = {"WAREN"}

def load_chart(name):
    lines = (CH / f"{name}.csv").read_text(encoding="utf-8").splitlines()
    assert lines[0].startswith(f"#BCSF-CHART;format=1;chart={name};"), name
    return OrderedDict((f[0], f) for f in (l.split(";") for l in lines[1:]))

def main():
    errors = []
    text = (CH / "PostingSetup.csv").read_text(encoding="utf-8").splitlines()
    head, rows = text[0], [l for l in text[1:] if l]
    if not head.startswith("#BCSF-POSTING;format=1;rows=") or int(head.rsplit("=", 1)[1]) != len(rows):
        errors.append(f"header/rows mismatch: {head} vs {len(rows)}")
    charts = {"SKR03": load_chart("SKR03"), "SKR04": load_chart("SKR04")}
    parsed = [r.split(";") for r in rows]
    keys, groups, ranges = Counter(), set(), {"SKR03": [], "SKR04": []}
    for i, f in enumerate(parsed, 2):
        kind = f[0]
        if kind not in WIDTH:
            errors.append(f"line {i}: unknown kind {kind}"); continue
        if len(f) != WIDTH[kind] and not (kind == "VATROW" and len(f) == 11):
            errors.append(f"line {i}: {kind} has {len(f)} fields, expected {WIDTH[kind]}")
        if kind != "RANGE":
            keys[(kind, f[1] if kind != "VATROW" else (f[1], f[2]))] += 1
        if kind == "GROUP":
            groups.add(f[1])
        for idx in PAIR_FIELDS.get(kind, ()):
            if idx > len(f):
                continue
            v = f[idx - 1]
            if not v:
                continue
            pair = v.split("|")
            if len(pair) != 2:
                errors.append(f"line {i}: '{v}' is not a SKR03|SKR04 pair"); continue
            for chart, no in zip(("SKR03", "SKR04"), pair):
                acc = charts[chart].get(no)
                if not acc:
                    errors.append(f"line {i}: {chart} account {no} is not in the chart data")
                elif acc[7] and acc[7] not in ("SYS", "VAT"):
                    errors.append(f"line {i}: {chart} account {no} is protected for reason {acc[7]}")
        if kind == "RANGE":
            ranges[f[1]].append((int(f[2]), int(f[3]), f[4]))
    for k, n in keys.items():
        if n > 1:
            errors.append(f"duplicate row {k}")
    for chart, rl in ranges.items():
        for a, b, g in rl:
            if a > b:
                errors.append(f"{chart}: range {a}-{b} is reversed")
            if g != "-" and g not in groups and g not in ALIAS:
                errors.append(f"{chart}: range {a}-{b} points to unknown group {g}")
    for chart, accounts in charts.items():
        counts, unclassified = Counter(), []
        for no, f in accounts.items():
            if f[6].startswith("P") and f[5] == "1":
                hit = next((g for a, b, g in ranges[chart] if a <= int(no) <= b), None)
                counts[hit or "UNCLASSIFIED"] += 1
                if hit is None:
                    unclassified.append(no)
        print(chart, dict(sorted(counts.items())))
        if unclassified:
            print("  unclassified:", " ".join(unclassified))
    for e in errors:
        print("ERROR:", e)
    print("OK" if not errors else f"{len(errors)} error(s)")
    return 1 if errors else 0

if __name__ == "__main__":
    sys.exit(main())
