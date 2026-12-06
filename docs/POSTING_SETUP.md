# SF-062 (SCF-FIN) — Buchungsgruppen, Buchungsmatrix und MwSt.-Einrichtung SKR03/SKR04

Stand 06.12.2026 · **Zur Prüfung. Nicht kompiliert (der AL-Compiler benötigt .NET 10), nicht in BC ausgeführt.** Der VS-Code-Sprachserver meldete für die neue Codeunit keine Fehler; das ersetzt keinen Build.

## Aufbau

- **Zentrale Zuordnung:** `Resources/Charts/PostingSetup.csv` (Kopf `#BCSF-POSTING;format=1;rows=N`). Alle Kontonummern stehen nur dort, als Paar `SKR03|SKR04`. Zeilenarten: `GROUP` (Produktbuchungsgruppe mit Einkaufs-/Verkaufskonto), `VATBUS`/`VATPROD` (MwSt.-Gruppen), `VATROW` (MwSt.-Buchungsmatrix), `DISC` (Rabatt-, Skonto-, Toleranz-, Vorauszahlungskonten), `PARTNER` (Rundung, Zinsen, Kursdifferenzen), `BANK` (Bankbuchungsgruppen), `RANGE` (Kontenbereich → Produktbuchungsgruppe, erste Regel gewinnt; `-` = bewusst Standardgruppe).
- **Kontenrahmen bleibt führend:** `SKR03.csv`/`SKR04.csv` unverändert. Lokale Prüfung: `python3 -I scripts/check_posting_setup.py` (Header, Feldzahlen, jede Kontonummer im Kontenrahmen, nicht gesperrt außer Steuer-/Systemkonten, Regelabdeckung).
- **Code:** `BCSF Posting Setup Mgt` (90410), aufgerufen nach der Kontenplan-Synchronisierung in `BCSF Finance Package Mgt.Inspect` (Vorschau und Anwenden) und in `SyncChartAccounts` (bereits initialisierte Mandanten, ohne UI). Nur Paketversion 4.0.0 (`IsExtended`); Mandanten mit 1.0.0–3.0.0 bleiben unverändert.
- Reihenfolge: Gruppen → Kontenzuordnung → MwSt.-Matrix → Buchungsmatrix → Debitoren-/Kreditoren-/Bankbuchungsgruppen und Währungen.

## Was eingerichtet wird

| Bereich | Inhalt |
| --- | --- |
| Geschäftsbuchungsgruppen | vorhanden und wiederverwendet: `INLAND`, `EU`, `DRITT` (= DRITTLAND), je mit Suffix `03`/`04` |
| Produktbuchungsgruppen neu | MATERIAL, FREMDLEISTUNG, FRACHT, VERPACKUNG, BUERO, IT, LIZENZEN, RAUMKOSTEN, ENERGIE, KFZ, WERBUNG, REISEKOSTEN, BERATUNG, VERSICHERUNG, WARTUNG, VERWALTUNG, FINANZ, SONSTIGES (Standard-MwSt.: RAUMKOSTEN und VERSICHERUNG 0 %, sonst 19 %) |
| Produktbuchungsgruppen wiederverwendet | WAREN = `INLAND`/`ERM`/`NULL` (19/7/0 %), LEISTUNG = `DIENST` (fachlich gleichwertig, von Generatoren bereits genutzt) |
| MwSt.-Gruppen | vorhanden: `INLAND`(19 %), `ERM`(7 %), `NULL`(0 %); neu: Geschäft `IGE` (innergemeinschaftlicher Erwerb), `13B` (§ 13b); Produkt `FREI` (steuerfrei), `OHNE` (nicht steuerbar), `EUST` (Einfuhr) |
| MwSt.-Matrix neu | steuerfrei/nicht steuerbar je Geschäftsgruppe (Tax Category E/O/K/G, EU-Dienstleistung bei EU×OHNE), IGE: Reverse Charge 19 % (1574/1404, 1774/3804) und 7 % (1572/1402, 1772/3802), § 13b: Reverse Charge 19 % (1577/1407, 1787/3837), Einfuhr DRITT×EUST (1588/1433, 0 %) |
| Buchungsmatrix | alle neuen Produktgruppen × `INLAND`, `EU`, `DRITT`, leer; Einkaufs-/Gutschriftskonto, Rabatt, Skonto, Toleranz, Vorauszahlung; Lagergruppe MATERIAL übernimmt Wareneinsatz-/Interimskonten der Paketzeile |
| Konten | Einkaufskonten des Kontenrahmens (direkt bebuchbar, Link `P`) werden anhand der Bereichsregeln ihrer Produktgruppe zugeordnet |
| Partner/Bank/Währung | leere Skonto-, Toleranz-, Rundungs-, Zinskonten der Debitoren-/Kreditorenbuchungsgruppe `INLAND0x`; Bankbuchungsgruppen `KASSE0x`, `TRANSIT0x`; leere Kursdifferenzkonten vorhandener Währungen |

## Schutzregeln

- Es werden nur **fehlende** Datensätze angelegt; abweichende vorhandene Zeilen werden gezählt, nie geändert. Konten werden nur umgruppiert, wenn sie noch exakt den Generatorstand von SF-061 tragen (`DIENST`/`ERM`/`NULL`), Direktbuchung aktiv und Buchungsart Einkauf haben und **kein Paketkonto** sind (4900, 4930, 4210, 3300, 3400 usw. behalten ihre Gruppen, sonst würde die Paketprüfung eine Abweichung melden).
- Systemkonten (Steuer, Sammel, Bestand, Anlagen) bleiben für Direktbuchung gesperrt (SF-061). Die Konten für Reverse Charge/IG-Erwerb werden nur als Steuerkonten der Matrix verwendet.
- Berechtigung fehlt oder Konto fehlt/gesperrt: die Zeile wird übersprungen, gezählt und in der Vorschau benannt; kein Abbruch des Laufstarts.
- Wiederholung erzeugt nichts doppelt. Paketgröße ohne Einfluss.

## Zusammenfassung und Prüfung (Vorschau)

Die Vorschau der Finanzeinrichtung zeigt: Zahl angelegter/zugeordneter, vorhandener, abweichender und fehlgeschlagener Datensätze; Probleme; Konten ohne eindeutige Gruppe (aktuell keine: nicht relevante Bereiche wie Personal, Abschreibungen, Steuern sind bewusst mit `-` der Standardgruppe zugewiesen); und, sobald nichts mehr aussteht, eine Prüfung: referenzierte Konten, Gruppen, MwSt.-/Buchungsmatrix, Systemkonten ohne Direktbuchung, Konten mit Link und Matrix, Buchungsart-Widersprüche, generierte Debitoren/Kreditoren/Artikel (Gruppen vorhanden, Matrixzeilen je verwendeter Geschäftsgruppe, Lagerbuchungsmatrix).

## Grenzen / Zu prüfen

- **Skonto:** Die Ausgabe 2026 der CSV enthält keine eigenen Skontokonten; verwendet werden Erlösschmälerungen (8700/4700) und Nachlässe (3700/5700). Steuerlich Zu prüfen.
- **Rundung:** Es gibt kein Rundungskonto in den CSV; Rundung/Kursdifferenz-Rundung liegt auf „Sonstige betriebliche Aufwendungen“ (4900/6300). Fachlich Zu prüfen.
- **Vorhandene Paketrollen** (SF-060, bewusst unverändert): `ACCRUAL` 1790 (SKR03, „Umsatzsteuerverbindlichkeiten Vorjahr“) und `INTERIMSTOCK` 1190 (SKR04, Anzahlungskonto) sind als Interimskonten fachlich fragwürdig; eine Änderung würde die Paketprüfung brechen und braucht einen eigenen Auftrag.
- Bestehende EU-/Drittland-Matrixzeilen (0 %, vereinfacht, SF-060) bleiben; echter IG-Erwerb läuft über die neue VAT-Geschäftsgruppe `IGE0x` des Kreditors.
- Einfuhrumsatzsteuer ist vereinfacht (Zeile 0 % mit Konto 1588/1433); die Zollrechnung wird als Sachkonto-/Kreditorenbuchung erfasst.
- Verkaufsseitig nur 19/7/0 % über die vorhandenen Gruppen; Verkaufskonten für IGL/Ausfuhr (8125/8120, SPEC) sind nicht in der Matrix, da Direktbuchungsschutz und Sonderfall (SF-061).
- Währungen: nur leere Felder vorhandener Währungen.
- Lesewerk und andere Erweiterungen wurden nicht verändert; ob die Warnungen dort entfallen, ist nicht geprüft.

# SF-063 — Stabilisierung der initialen Finanzeinrichtung (Paketversion 5.0.0)

Stand 06.12.2026 · **Zur Prüfung. Nicht kompiliert, nicht in BC ausgeführt.** Gilt nur für neu initialisierte Mandanten; Mandanten mit 1.0.0–4.0.0 behalten ihre erwarteten Werte (keine Reparatur, keine Migration).

## Ursachen (aus Quellcode und Export)

| Befund | Ursache | Korrektur |
| --- | --- | --- |
| 4120, 4300, 4400, 5300, 5400, 6300, 6310, 6815 ohne Geschäfts-/MwSt.-Geschäftsgruppe | Diese Paketrollenkonten werden vor dem Kontenrahmen angelegt (`BuildAccounts`); die Kontenrahmen-Synchronisierung überspringt vorhandene Nummern und setzte die Geschäftsgruppen nur bei neu angelegten Konten | `AddAccount` setzt ab 5.0.0 `Gen. Bus. Posting Group` (MwSt.-Geschäftsgruppe folgt per BC-Standard); die Gruppenfelder gehören ab 4.0.0 nicht mehr zum Vergleichsumfang (sonst Abweichungsmeldung bei vorhandenen Mandanten) |
| 6815/6310/6300 mit `DIENST`/`NULL` | Rollen waren fest mit der Steuergruppe verdrahtet | ab 5.0.0: 6815 → BUERO, 6310 → RAUMKOSTEN (MwSt. steuerfrei), 6300 → SONSTIGES; SKR03 analog (4930, 4210, 4900); Gruppen werden vor den Konten angelegt (`EnsureGroups`) |
| 363 Konten mit NULL04/374 mit MwSt. NULL04 | `build_chart_data.py` leitete aus der DATEV-Zusatzfunktion „keine Steuerermittlung“ pauschal den Satz 0 % ab; Löhne, Abschreibungen, Zinsen, Steuern, Privat usw. wurden dadurch zu Einkaufs-/Verkaufskonten | `scripts/datev_chart/reclassify.py` trennt Zweck und Steuer: Link `S/P19`, `7`, `0` (gesetzlicher Nullsatz), `SF/PF` (steuerfrei → `FREI`), leer = **reines FiBu-Konto** (Direktbuchung ja, keine Buchungsart, keine Gruppen, daher nicht in Belegen verwendbar), `STAT`/`SPEC` = keine Direktbuchung. Ergebnis SKR04: 615 → 169 Belegkonten (143 P19, 17 P7, 3 P0, 9 PF; 57 S19, 14 S7, 2 S0, 26 SF), 1.066 reine FiBu-/Systemkonten |
| Versicherungen, Bankgebühren, Miete | pauschal 0 % bzw. 19 % | Versicherungen, Beiträge, Nebenkosten des Geldverkehrs, Miete/Pacht/Leasing unbeweglicher Wirtschaftsgüter: steuerfrei (`FREI`); Porto, Reisekosten bleiben 19 % (Belegzeile darf abweichen, z. B. 7 %) |
| NULL04 mit Miete als Einkaufskonto und Lagerkonten; DIENST04 mit Lagerkonten und Direktkosten 6300 | `ExtendedGeneralMatrix` gab allen Gruppen COGS-, Lagerregulierungs- und Interimskonten und setzte Direktkostenverrechnung = Einkaufskonto | ab 5.0.0 entstehen DIENST/NULL aus den zentralen Daten ohne Lagerkonten: DIENST: Einkauf 4900/6300, Verkauf 8400/4400; NULL: Einkauf 3349/5349 (Wareneingang ohne Vorsteuerabzug), Verkauf 8120/4120 |
| MATERIAL: Einkauf ≠ Direktkostenverrechnung | Wert wurde von der Standardgruppe kopiert | Direktkostenverrechnung = eigenes Einkaufskonto; Wareneinsatz/Lagerregulierung/Interim aus der Paketzeile |
| FRACHT/FREMDLEISTUNG: Verkaufs- ≠ Gutschriftenkonto | Gutschrift auf Erlösschmälerung | Gutschriftenkonto = Verkaufskonto (wie bei den Paketgruppen); Rabatt-/Skontokonten bleiben Erlösschmälerung |
| Einfuhrumsatzsteuer: Normal 0 % | Zeile ohne Wirkung | Zeile `INLAND × EUST`: **Full VAT** auf 1588/1433 (Zollrechnung mit dem EUSt-Betrag als Zeile, Kreditor Zoll); `DRITT × EUST` wird nicht mehr neu angelegt |
| FREI/OHNE ohne Verwendung | keine Sachkontenzuordnung | Konten mit Link `SF`/`PF` erhalten `FREI`; `SALES0` (4120/8120) ebenfalls |

EU-/Drittlandzeilen (0 %, SF-060) bleiben als Kundenzeilen (innergemeinschaftliche Lieferung, Ausfuhr); Lieferanten aus der EU/Drittland nutzen die MwSt.-Geschäftsgruppen `IGE`/`13B` bzw. den Zoll-Kreditor mit `EUST`.

## Reihenfolge der initialen Generierung (5.0.0)

Gruppen (`ExtendedGroups`, `EnsureGroups`) → Paketkonten (mit Geschäftsgruppen) → Debitoren/Kreditoren-Gruppen → MwSt.-Matrix → Buchungsmatrix → Kontenrahmen (`SyncChart`, Links `F`/`N` → `FREI`/`OHNE`) → Zuordnung, MwSt.-/Buchungsmatrix, Partner-/Bankgruppen (`Complete`) → **strikte Prüfung**. Fehlt dabei ein referenziertes Konto, eine Gruppe oder eine Matrixzeile, bricht die Initialisierung mit Fehlermeldung ab (keine abhängigen Daten). Weichere Befunde (Buchungsart-Widerspruch, Systemkonto direkt bebuchbar, Stammdaten) erscheinen in der Vorschau.

## Stammdaten

Drogerie-Artikel der Familien Halsbonbons, Tiersnack und Kauknochen tragen den ermäßigten Satz (`ERM0x` für Buchungs- und MwSt.-Gruppe), alle anderen 19 %; Wiederholung und Prüfung (`GetItemGroups`) sind konsistent, die Postenprüfung des Laufs enthält die 7-%-Zeile. Großhandel (technische Armaturen) bleibt vollständig bei 19 %, weil jede andere Zuordnung fachlich falsch wäre. Debitoren/Kreditoren bleiben Inland: beide Branchenpakete beliefern und beziehen im Inland; EU-/Drittlandpartner und steuerfreie Leistungen erfordern ein eigenes Partnermodell (Geschäftsgebiete, Verteilung) und sind **nicht umgesetzt**.

## Offen / Zu prüfen

- AL-Build, XLIFF-Sync, AL-Tests und alle Buchungstests des Tickets in frischen SKR03-/SKR04-Mandanten (Klein/Mittel/Groß); Reverse Charge, IG-Erwerb und Full-VAT-Einfuhr nativ buchen und Sachposten/MwSt.-Posten prüfen.
- Kontenunterkategorien sind weiterhin nicht gesetzt (BC-Standardunterkategorien sind lokalisiert und nicht verlässlich per Namen zu finden).
- Der Export `Standard06_12_2026_11_06_50.xlsx` wurde nicht zeilenweise ausgewertet; die Ursachen wurden aus Quellcode und den Ticketzahlen abgeleitet.
- Skonto-, Rundungs- und Kursdifferenzkonten: siehe Grenzen oben (kein eigenes Rundungskonto im Kontenrahmen).
- Debitoren-/Kreditoren-Geschäftsgebiete (EU, Drittland) und steuerfreie Leistungsartikel.
