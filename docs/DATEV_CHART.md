# SF-061 — Vollständige DATEV-Kontenrahmen SKR03/SKR04

Stand 02.12.2026 · App-Version unverändert 1.0.12.0 · **Zur Prüfung. Nicht kompiliert, nicht in BC ausgeführt** (Compiler nicht lauffähig: `alc` benötigt .NET 10, lokal ist nur .NET 8 vorhanden).

## Quellen und Edition

| Kontenrahmen | DATEV Art.-Nr. | Edition | Quelle |
| --- | --- | --- | --- |
| SKR03 (Prozessgliederungsprinzip) | 11174 | **2026** (Stand 2026-01-01, „Gültig für 2026“) | Kostenfreies PDF der DATEV-Produktseite |
| SKR04 (Abschlussgliederungsprinzip) | 11175 | **2026** (Stand 2026-01-01) | Kostenfreies PDF der DATEV-Produktseite |

- **Ausgabe 2027:** Die DATEV-Seite „Kontenrahmen“ nennt die Ausgabe 2027 nur als schrittweise bereitgestelltes Hilfe-Dokument 0907818 (Änderungsliste 0907109). Diese Dokumente wurden **nicht** ausgewertet; es gibt dort nach Seitenangabe keine direkt verlinkte, vollständige PDF. Verwendet wird deshalb ausschließlich die vollständig vorliegende **Ausgabe 2026**. Wenn die Ausgabe 2027 vorliegt, `scripts/datev_chart` mit den neuen PDFs erneut ausführen und `edition` im Datenkopf prüfen.
- Die PDFs enthalten Kontennummern, Bezeichnungen, Hauptfunktionen (AV, AM, S, F, R) und Zusatzfunktionen (KU, V, M je Kontenbereich). Daraus stammen Nummern, Namen und die Steuerfunktion; die BC-Einordnung (Kategorie, Direktbuchung, Buchungsverknüpfung) ist **abgeleitet** und unten beschrieben.
- **Nutzungshinweis:** Jede PDF-Seite trägt den Vermerk „Eigenformular, Nachdruck auch auszugsweise – nicht gestattet“. Die Daten wurden auf ausdrücklichen Wunsch des Nutzers **ausschließlich für den privaten, nicht kommerziellen Einsatz als Testwerkzeug** übernommen. **Das Repository (MIT-Lizenz) darf mit diesen Daten nicht veröffentlicht oder weitergegeben werden**, solange keine Erlaubnis von DATEV vorliegt. Die MIT-Lizenz gilt nicht für `Resources/Charts/`. Die PDFs selbst liegen nicht im Repository.

## Datenstruktur (versioniert, wartbar)

- `Resources/Charts/SKR03.csv`, `SKR04.csv` (App-Ressourcen, `app.json` → `resourceFolders`), gelesen über `NavApp.GetResource`. Keine fest codierten Insert-Anweisungen.
- Kopfzeile `#BCSF-CHART;format=1;chart=…;edition=2026;article=…;rows=N`; Format, Kontenrahmen und Zeilenanzahl werden beim Laden geprüft (sonst Fehler „Kontenrahmendaten fehlen oder sind beschädigt“).
- Spalten: `Nr ; Name ; Funktion ; Kategorie ; Bilanz/GuV ; Direktbuchung ; Verknüpfung ; Grund`.
- Erzeugung: `scripts/datev_chart/` (Swift-Extraktion über PDFKit, Python-3-Standardbibliothek). Die Zuordnungsregeln stehen in `build_chart_data.py` und sind damit nachvollziehbar und wiederholbar.

## Zuordnung nach Business Central

| BC-Feld | Regel |
| --- | --- |
| Sachkontenart | Buchung. Überschriften/Summen werden nicht erzeugt; die Summenkonten `1998/3998/9998` des Pakets bleiben unverändert. |
| Bilanz/GuV, Kategorie | Aus der DATEV-Kontenklasse (SKR03: 0 Anlage/Kapital, 1 Finanz/Privat, 2 Abgrenzung, 3 Wareneingang/Bestand, 4 Aufwand, 7 Bestände, 8 Erlöse; SKR04: 0 Anlage, 1 Umlauf, 2 Eigenkapital, 3 Fremdkapital, 4 Erlöse, 5 Material, 6 Aufwand, 7 weitere Erträge/Aufwendungen). In den Abgrenzungs-/Ergebnisverwendungsbereichen entscheidet zusätzlich die Bezeichnung (Erträge/Aufwendungen). Eine **Unterkategorie** wird nicht gesetzt (siehe Grenzen). |
| Direktbuchung | **Nein** für: Sammelkonten (Funktion S), Vor-/Umsatzsteuerkonten (Grund VAT), Forderungen/Verbindlichkeiten aus Lieferungen und Leistungen (ARAP), Bestands- und Bestandsveränderungskonten (INV), Anlagevermögen (FA, läuft über Anlagenbuchungsgruppen), Vortragskonten (VOR), Konten mit Sondersteuerfall oder nicht eingerichtetem Steuersatz (SPEC/RATE). **Ja** für alle übrigen: Bank/Kasse, Eigenkapital, Rückstellungen und sonstige Verbindlichkeiten, Aufwands- und Ertragskonten. |
| Buchungsverknüpfung | Nur für direkt bebuchbare Aufwands-/Ertragskonten: Buchungsart Einkauf bzw. Verkauf, Geschäftsbuchungsgruppe `INLAND03/04`, Produktgruppe und MwSt.-Produktgruppe nach Satz: **19 %** → `INLAND` (Verkauf) bzw. `DIENST` (Einkauf), **7 %** → `ERM`, **0 %** → `NULL`. Der Satz stammt aus der Bezeichnung (z. B. „Erlöse 19 % USt“, AV/AM-Konten) bzw. bei Konten ohne Satz aus der DATEV-Zusatzfunktion des Kontenbereichs: V (Vorsteuer möglich) → 19 %, M (Umsatzsteuer) → 19 %, KU (keine Steuerermittlung) → 0 %. |
| Sonderfälle | Reverse Charge (§ 13b), innergemeinschaftlich, Drittland, OSS, Durchschnittssatz, Neufahrzeuge, Interimskonten und alle Sätze außer 0/7/19 % (z. B. 16 %, 5,5 %) haben in der Grundeinrichtung keine MwSt.-Matrix: Konto wird angelegt, aber **gesperrt für Direktbuchung** und ohne Verknüpfung. |

Bewusst **nicht** angelegt: Statistische Konten der Klasse 9 ab 9100 (Kennzahlen, Kapitalentwicklung u. Ä., keine Geldbewegung), reservierte Bereiche (Funktion R) und Konten ohne eigene Beschriftung im PDF. Vortragskonten 9000–9099 sind enthalten (gesperrt). Bezeichnungen über 100 Zeichen (BC-Feldlänge) werden am Wortende gekürzt (jeweils rund 115 je Kontenrahmen); Unterkonten wie „– Restlaufzeit bis 1 Jahr“ erhalten die Bezeichnung des Oberkontos als Präfix, damit sie eindeutig sind.

## Kennzahlen der Datenbestände (aus den Dateien gezählt)

| | SKR03 | SKR04 |
| --- | --- | --- |
| Konten in den Daten | **1.268** | **1.337** |
| davon direkt bebuchbar | 975 | 1.037 |
| davon gesperrt | 293 (FA 116, MwSt. 16, Sammel 46, L+L 28, Bestand 16, Vortrag 8, Sonderfall 55, Steuersatz 8) | 300 (FA 117, MwSt. 16, Sammel 46, L+L 35, Bestand 15, Vortrag 8, Sonderfall 55, Steuersatz 8) |
| mit Buchungsverknüpfung | 618 (Einkauf 397, Verkauf 221) | 615 (Einkauf 399, Verkauf 216) |
| bereits vom Paket 4.0.0 angelegt (Nummern bleiben unverändert) | 22 | 20 |
| Zusätzlich neu angelegt in einer frischen Firma (rechnerisch) | 1.246 | 1.317 |

Die **tatsächlich in BC angelegten** Konten werden erst durch die native Prüfung belegt (Vorschau zeigt „x Konten vorhanden, y werden angelegt“). Die Zahlen oben sind Zählungen der Datendateien, kein Laufergebnis.

## Verhalten

- **Einstieg:** `BCSF Finance Package Mgt.Inspect` ruft nach Gruppen, Konten und Matrizen des Pakets 4.0.0 `BCSF Chart Data Mgt.SyncChart` auf (Vorschau mit einem zusammenfassenden Hinweis, beim Anwenden mit Anlage). Für bereits initialisierte Mandanten ergänzt `SyncChartAccounts` beim Start eines Industrielaufs fehlende Konten.
- **Unabhängig von der Paketgröße:** Klein/Mittel/Groß beeinflussen nur Mengen; der Kontenplan wird bei der Initialisierung immer vollständig angelegt.
- **Idempotent und geschützt:** Es werden nur **fehlende** Kontonummern eingefügt (`Get` je Zeile). Vorhandene Konten (auch die englisch benannten Paketkonten) werden weder geändert noch gelöscht. Ein belegtes Nummernkonto, das kein Buchungskonto ist, wird übersprungen und in der Vorschau gezählt. Ein zweiter Lauf legt nichts an. Fehlen Einfügerechte, bricht das Anwenden mit klarer Meldung ab (Laufstart: keine Änderung, bestehende Abläufe laufen wie bisher).
- **Posted Mandanten:** Das Ergänzen von Konten ist auch bei vorhandenen Sachposten erlaubt (nur Neuanlage), im Unterschied zur Erstanwendung des Pakets.
- **Nicht berührt:** Paketversion/-schlüssel, Buchungsgruppen, MwSt.- und Buchungsmatrizen, Summenkonten und Berichte `SF03/SF04-BS/PL/BWA` (Berichtszeilen summieren weiter nur die Paketkonten), Debitoren-/Kreditorenbuchungsgruppen (`1400/1600` bzw. `1200/3300`), Option „Vorhandene BC-Einrichtung verwenden“ einschließlich der Sonderbehandlung der Konten `1202`/`3301`, Großhandels-/Drogerieprofil, Zahlungen, Dashboard.
- **Mandanten mit Paket 1.0.0–3.0.0:** unverändert (keine Verknüpfungsgruppen vorhanden, daher kein Nachrüsten).

## Auswirkungen auf Querschnittsbereiche

Dashboard: keine Änderung. Workflow: kein neuer Schritt, kein neuer Dialog. Stammdaten: nur neue Sachkonten. Einrichtung: Vorschau zeigt eine Zeile je Kontenrahmen. Übersetzungen: sechs neue und zwei geänderte Texte (Quelle/Hinweis der Paketvorschau), DE in `Translations/sf061.de.json`, Synchronisierung nach dem nächsten Build offen. Vorlagen: keine Änderung nötig (neue Konten werden über die vorhandenen Beleg-/Sachkontenprozesse benutzt).

## Prüfungen

Lokal ausgeführt (02.12.2026): Extraktion beider PDFs; Plausibilitätsprüfung der Datendateien (eindeutige 4-stellige Nummern, 8 Felder je Zeile, Namen ≤ 100 Zeichen, Kopfzeilenanzahl = Zeilenanzahl, Abgleich der Kontenzahl gegen die PDF-Volltexte: 1.496 bzw. 1.569 Nummern extrahiert, davon 1.268 bzw. 1.337 übernommen nach Ausschluss der Klasse 9 ab 9100).
**Nicht ausgeführt:** AL-Kompilierung, Analyzer, AL-Tests (`tests/SF019/BCSFChartTests.Codeunit.al`, vier Tests), alle Buchungsszenarien. Die zehn geforderten Buchungsszenarien sind als manuelle Testfälle **MT-100 bis MT-112** in [MANUELLE_TESTS.md](MANUELLE_TESTS.md) beschrieben; Ergebnisse stehen aus.

## Grenzen / offene Punkte

- Native Prüfung SKR03 und SKR04 (frische Firma, Klein und Groß, vorhandene 4.0.0-Firma, vorhandene BC-Standardfirma, Rechte, DE/EN).
- **Unterkategorie** (`Account Subcategory Entry No.`) wird nicht gesetzt: BC-Standardunterkategorien sind lokalisiert und werden nicht verlässlich per Namen gefunden. Nur die Kontenkategorie ist gesetzt.
- Steuerliche Vollabbildung (Reverse Charge, EU, Drittland, weitere Sätze) bleibt ausgeschlossen; betroffene Konten sind gesperrt statt falsch verknüpft.
- Namensextraktion aus einem PDF-Layout: einzelne Bezeichnungen können gegenüber dem Druck an Zeilenumbrüchen abweichen. Stichproben in der Prüfung empfohlen.
- Die Zuordnung „Satz aus Kontenbereichsfunktion“ ist eine Ableitung; für Konten wie Versicherungen oder Löhne ergibt sie 0 %, für typische Betriebskosten 19 %. Abweichende Fälle werden im Beleg über die MwSt.-Produktbuchungsgruppe der Zeile gewählt.

## Geänderte und neue Dateien

`Resources/Charts/SKR03.csv`, `SKR04.csv` · `scripts/datev_chart/*` · `src/Finance/Codeunits/BCSFChartDataMgt.Codeunit.al` (neu, 90409) · `src/Finance/Codeunits/BCSFFinancePackageMgt.Codeunit.al` (Aufruf, `SyncChartAccounts`, zwei Labeltexte) · `src/Monitoring/Codeunits/BCSFCompanyInitialization.Codeunit.al` (ein Aufruf) · `src/Core/PermissionSets/BCSFADMIN.PermissionSet.al` · `app.json` (`resourceFolders`) · `tests/SF019/BCSFChartTests.Codeunit.al` · `Translations/sf061.de.json` (+ `sync_sf_translations.py`) · Dokumentation (`TODO.md`, `TESTS.md`, `MANUELLE_TESTS.md`, `COMPANY_INITIALIZATION.md`, `OBJECT_PLAN.md`, diese Datei).
