#!/usr/bin/env python3
"""Build the versioned chart data resource (Resources/Charts/SKR0x.csv) from the official DATEV PDF dumps.

Python 3 standard library only. The DATEV PDFs are NOT part of the repository (DATEV: no reprint, not even excerpts).
Usage (see README.md in this folder):
  swift extract_lines.swift SKR03.pdf > SKR03g.txt ; swift extract_text.swift SKR03.pdf > SKR03.txt
  python3 build_chart_data.py SKR03 SKR03g.txt SKR03.txt ../../Resources/Charts/SKR03.csv

Output columns (semicolon separated, UTF-8, first line is a header comment):
  No ; Name ; Function ; Category ; IncomeBalance ; DirectPosting ; Link ; Reason
  Function : DATEV main function (empty, AV, AM, S, F)
  Category : A Assets, L Liabilities, E Equity, I Income, C Cost of goods sold, X Expense, empty = none
  IncomeBalance: B balance sheet, I income statement
  DirectPosting: 1 = may be posted to directly (Direct Posting = true), 0 = protected
  Link     : empty, or S19 S7 S0 (sale) / P19 P7 P0 (purchase) = Gen. posting type and rate group
  Reason   : why an account is protected or unlinked (SYS VAT ARAP INV FA VOR SPEC RATE), empty otherwise
"""
import re, sys
from parse_chart import parse, clean

EDITION = {"SKR03": ("2026", "11174"), "SKR04": ("2026", "11175")}

def intervals(text):
    """Additional-function ranges (KU / V / M) from the plain text dump; a line may hold two ranges."""
    out = {"KU": [], "V": [], "M": []}
    token = r"(KU|V|M)\s+(\d{4})(?:-(\d{4}))?(?:\d{1,2}\))?"
    for line in open(text, encoding="utf-8"):
        line = line.strip()
        if re.fullmatch(rf"(?:{token}\s*)+", line):
            for m in re.finditer(token, line):
                out[m.group(1)].append((int(m.group(2)), int(m.group(3) or m.group(2))))
    return out

def inside(n, ivs):
    return any(a <= n <= b for a, b in ivs)

INCOME_WORDS = re.compile(r"erträge|ertrag |erstattung|auflösung|zuschreibung|entnahmen aus|gewinnvortrag|erlöse|gewinne aus", re.I)
EXPENSE_WORDS = re.compile(r"aufwend|verlust|abschreibung|einstellung|abgeführt|nachzahlung|zuführung", re.I)

def category(chart, n, name):
    """DATEV class structure -> BC account category and income/balance."""
    low = name.lower()
    if chart == "SKR03":
        if n < 600: cat = "A"
        elif n < 800: cat = "L"
        elif n < 900: cat = "E"
        elif n < 930: cat = "E"
        elif n < 950: cat = "E" if "rücklage" in low else "L"
        elif n < 980: cat = "L"
        elif n < 990: cat = "E" if "rücklage" in low else "A"
        elif n < 996: cat = "L"
        elif n < 1000: cat = "A"
        elif n < 1600: cat = "A"
        elif n < 1800: cat = "L"
        elif n < 2000: cat = "E"
        elif n < 2500: cat = "X"
        elif n < 2800: cat = "I"
        elif n < 2900: cat = "X"
        elif n < 3000: cat = "E"
        elif n < 3970: cat = "C"
        elif n < 4000: cat = "A"
        elif n < 5000: cat = "X"
        elif n < 8000: cat = "A"
        elif n < 9000: cat = "I"
        else: cat = ""
        pl_override = 2000 <= n < 2900
    else:
        if n < 2000: cat = "A"
        elif n < 3000: cat = "E"
        elif n < 4000: cat = "L"
        elif n < 5000: cat = "I"
        elif n < 6000: cat = "C"
        elif n < 7000: cat = "X"
        elif n < 7200: cat = "I"
        elif n < 8000: cat = "X"
        else: cat = ""
        pl_override = 7000 <= n < 8000
    if pl_override:
        i, x = INCOME_WORDS.search(name), EXPENSE_WORDS.search(name)
        if i and (not x or i.start() < x.start()): cat = "I"
        elif x: cat = "X"
    return cat, ("I" if cat in ("I", "C", "X") else "B")

RATE = re.compile(r"(\d+(?:,\d+)?)\s?%")
SPECIAL = re.compile(r"innergemeinschaftlich|§ ?13b|Bauleistung|im Ausland ansässig|im anderen EU-Land|Drittland|EU-Lieferung|EU-Erwerb|\bOSS\b|Mobilfunk|Neufahrzeug|elektronischen Dienstleistungen|Durchschnittssatz|§ 24 UStG|Interimskonto|Folgeperiode|Reverse", re.I)
_UNUSED = re.compile(r"Fremdleistung|Verpackung|Fracht|Porto|Telefon|Internet|Bürobedarf|Zeitschriften|Werbe|Reparatur|Instandhaltung|Wartung|Reinigung|Heizung|Strom|Wasser|Beratung|Rechts|Buchführung|Abschluss|Software|EDV|Leasing|Kfz|Kraftfahrzeug|Fahrzeug|Reisekosten|Fortbildung|Werkzeug|Kleinteile|Geringwertig|Provision|Bezugsnebenkosten|Wareneingang|Einkauf|Energiestoffe|Roh-|Hilfs|Bewirtung|Geschenke|Mietleasing|Sonstige betriebliche Aufwendungen|Nebenkosten", re.I)

def name_rate(name):
    """Rates mentioned in the name. 0 for tax-free wording; None if nothing stated."""
    rates = [float(r.replace(",", ".")) for r in RATE.findall(name)]
    if rates:
        return rates
    if re.search(r"steuerfrei|ohne USt|ohne Vorsteuer|ohne Umsatzsteuer", name, re.I):
        return [0.0]
    return None

def classify(chart, n, name, fn, zf):
    cat, ib = category(chart, n, name)
    reason = ""
    direct = True
    low = name.lower()
    fixed_asset = cat == "A" and ((chart == "SKR03" and n < 600) or (chart == "SKR04" and n < 1000))
    if fn == "S": direct, reason = False, "SYS"
    elif cat in ("A", "L") and re.search(r"vorsteuer|umsatzsteuer", low) and not re.search(r"zahllast|vorauszahlung|forderung|verbindlichkeit|erstattung|schuld", low): direct, reason = False, "VAT"
    elif low.startswith("forderungen aus lieferungen und leistungen") or low.startswith("verbindlichkeiten aus lieferungen und leistungen"): direct, reason = False, "ARAP"
    elif "(bestand)" in low or low.startswith("bestandsveränderung"): direct, reason = False, "INV"
    elif fixed_asset: direct, reason = False, "FA"
    elif n >= 9000: direct, reason = False, "VOR"
    link = ""
    pl = cat in ("I", "C", "X")
    if direct and pl:
        rates = name_rate(name)
        if SPECIAL.search(name) or (rates and any(r not in (19.0, 7.0, 0.0) for r in rates)) or (rates and len(set(rates)) > 1):
            direct, reason = False, ("SPEC" if SPECIAL.search(name) else "RATE")
        else:
            side = "S" if cat == "I" else "P"
            if rates:
                r = int(rates[0])
            elif fn in ("AV", "AM"):
                r = 0
            else:
                # DATEV additional function of the account range: V = input VAT possible, M = output VAT, KU = no VAT
                r = 19 if (zf == "V" and cat != "I") or (zf == "M" and cat == "I") else 0
            link = f"{side}{r}"
    return cat, ib, direct, link, reason

def main(chart, dump, text, out):
    accounts, _, _ = parse(dump)
    iv = intervals(text)
    rows, seen, truncated, excluded, parent = [], set(), 0, [], ""
    for a in accounts:
        n = int(a["no"])
        name = clean(a["name"]).replace(";", ",")
        context = name
        if name[:1] in ("-", "\u2013") and parent:
            name = f"{parent} {name}"
            context = name
        else:
            parent = re.sub(r"\s[-\u2013]\s*Restlaufzeit.*$", "", name)
        if a["no"] in seen or not name:
            excluded.append((a["no"], "no name or duplicate")); continue
        seen.add(a["no"])
        if n >= 9100:
            excluded.append((a["no"], "statistical account (class 9)")); continue
        if len(name) > 100:
            name = name[:100].rsplit(" ", 1)[0] if " " in name[:100] else name[:100]
            truncated += 1
        zf = "V" if inside(n, iv["V"]) else ("M" if inside(n, iv["M"]) else "")
        cat, ib, direct, link, reason = classify(chart, n, name, a["fn"], zf)
        rows.append((a["no"], name, a["fn"], cat, ib, "1" if direct else "0", link, reason))
    edition, article = EDITION[chart]
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write(f"#BCSF-CHART;format=1;chart={chart};edition={edition};article={article};rows={len(rows)}\n")
        for r in rows:
            f.write(";".join(r) + "\n")
    direct = sum(1 for r in rows if r[5] == "1")
    print(f"{chart}: {len(rows)} accounts, {direct} direct, {truncated} names shortened to 100 characters, {len(excluded)} excluded")
    from collections import Counter
    print("  reasons:", dict(Counter(r[7] for r in rows if r[7])))
    print("  links:", dict(Counter(r[6] for r in rows if r[6])))

if __name__ == "__main__":
    main(*sys.argv[1:5])
