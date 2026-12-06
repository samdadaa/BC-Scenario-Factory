#!/usr/bin/env python3
"""Second classification pass over Resources/Charts/SKR0x.csv (SCF-FIN stabilisation, SF-063).

Python 3 standard library only; works on the packaged CSV files, the DATEV PDFs are not needed. Idempotent.
Usage (project root): python3 -I scripts/datev_chart/reclassify.py

build_chart_data.py derives the link from the DATEV additional function of an account range. That yields "0 %" for every
account without tax determination (wages, depreciation, interest, taxes, ...), which are not purchase or sales document
accounts at all. This pass separates the purpose from the tax treatment:

  Link      purpose / tax treatment
  S19 S7 S0 / P19 P7 P0   document account (sales / purchase) with 19 %, 7 % or the legal zero rate
  SF PF     document account, tax exempt (VAT product group FREI)
  SN PN     document account, not taxable (VAT product group OHNE)
  (empty)   G/L journal account: direct posting allowed, but no posting type and no tax groups (not for documents)
  Reason STAT  statistical account: no direct posting
  Reason SPEC  special tax case, no direct posting
"""
import re
from collections import Counter
from pathlib import Path

CH = Path(__file__).resolve().parents[2] / "Resources" / "Charts"

STATISTICAL = re.compile(r"statistisch", re.I)
SPECIAL = re.compile(r"§ ?25a? UStG|§ ?25 und 25a|Reiseleistung|Differenzbesteuer", re.I)
EXEMPT = re.compile(r"steuerfrei|steuerbefreit|§ 4 Nr|Versicherung|^Beiträge$|Prämie", re.I)
NOT_EXEMPT = re.compile(r"lohnsteuer|Berufsgenossenschaft|Steuer auf|Ausländische|Verkäufen|Anlage|Pauschale", re.I)
LEGAL_ZERO = re.compile(r"0 % USt|ohne Vorsteuer|Nullsatz", re.I)
EXEMPT_BY_NAME = re.compile(r"^(Nebenkosten des Geldverkehrs|(Miete|Pacht|Leasing) \(unbewegliche)", re.I)

def reclassify(row):
    no, name, fn, cat, ib, direct, link, reason = row
    if direct != "1" or not link:
        return row
    side, rate = link[0], link[1:]
    if STATISTICAL.search(name):
        return [no, name, fn, cat, ib, "0", "", "STAT"]
    if SPECIAL.search(name):
        return [no, name, fn, cat, ib, "0", "", "SPEC"]
    if EXEMPT_BY_NAME.search(name):
        return [no, name, fn, cat, ib, direct, side + "F", reason]
    if rate in ("0", "F"):
        if EXEMPT.search(name) and not NOT_EXEMPT.search(name):
            return [no, name, fn, cat, ib, direct, side + "F", reason]
        if LEGAL_ZERO.search(name):
            return [no, name, fn, cat, ib, direct, side + "0", reason]
        return [no, name, fn, cat, ib, direct, "", reason]
    return row

def main():
    for chart in ("SKR03", "SKR04"):
        path = CH / f"{chart}.csv"
        lines = path.read_text(encoding="utf-8").splitlines()
        out, before, after = [lines[0]], Counter(), Counter()
        for line in lines[1:]:
            row = line.split(";")
            before[row[6]] += 1
            new = reclassify(row)
            after[new[6]] += 1
            out.append(";".join(new))
        path.write_text("\n".join(out) + "\n", encoding="utf-8", newline="\n")
        print(chart, "before", dict(sorted(before.items())), "after", dict(sorted(after.items())))

if __name__ == "__main__":
    main()
