# Branchenpaket Dienstleistung/Beratung (SF-066)

**Status: Zur Prüfung.** Implementiert und lokal kompiliert (App 1.0.13.0). **Nicht nativ in BC geprüft**, keine menschliche Abnahme dieses Pakets. Profilcode `CONSULTING`, Paketversion **4**. Die Versionen 1–3 dieses Codes sind ältere technische Planungsvorlagen und bleiben unverändert.

## 1. Umfang

| Baustein | Umsetzung |
| --- | --- |
| Debitoren | Nur Geschäftskunden (kein Privatkundenanteil); Kundennamen mit Branchenbezug (Maschinenbau, Handel, Logistik, Medizintechnik, …) |
| Kreditoren | Lieferanten einer Beratung: Softwarelizenzen, Personaldienstleistungen, Fachberatung, Cloud-Hosting, Schulungszentrum, Bürobedarf, Reisemanagement, Druckservice |
| Artikel | Eigener Katalog `BCSF Consulting Catalog`: 12 Leistungsarten × 6 Fachgebiete × 3 Erfahrungsstufen = **216 Dienstleistungsartikel** vom BC-Typ *Dienstleistung*, Einheit Stunde (`STD`), Kategorien unter `CONSULT`, Attribute Leistungsart/Fachgebiet/Erfahrungsstufe, 19 % MwSt. Kein Lagerbestand, keine Lagerhaltungsdaten, Varianten, Ersetzungen oder Lagerplätze |
| Projekte | Pflichtmodul des Pakets. Acht Beratungsprojekte als Kundenprojekte (ERP-Einführung, Prozessoptimierung, Controlling-Dashboard, Cloud-Migration, IT-Sicherheitsaudit, Schulungsprogramm, Datenmigration) plus ein internes Projekt; Phasen, Teilaufgaben, Ressourcen, Kapazitäten und Lebenszyklus wie SF-064/SF-065. Kein Material und kein Projekteinkauf |
| Belege | Verkaufsangebote, Rahmenaufträge, Aufträge und Rechnungen über Dienstleistungsartikel, 1–3 Positionen (Rahmenaufträge 3), Stunden 4–40 in Vierer-Schritten. **Immer ungebucht.** Keine Einkaufsbestellungen |
| Gebuchte Erlöse | Nur über die Projekte: Ressourcenstunden (`Job Jnl.-Post Line`) und Projektrechnungen (`Job Create-Invoice`, `Sales-Post`) in der Stufe „gebuchte Belege“ mit ausdrücklicher Freigabe |

## 2. Mengen je Paketgröße

| Entität | Klein | Mittel | Groß |
| --- | --- | --- | --- |
| Debitoren | 15 | 80 | 400 |
| Kreditoren | 4 | 12 | 30 |
| Artikel (Dienstleistungen) | 24 | 72 | 216 (= Katalogkapazität) |
| Verkaufsangebote | 8 | 40 | 160 |
| Rahmenaufträge | 3 | 8 | 16 |
| Verkaufsaufträge | 6 | 30 | 120 |
| Verkaufsrechnungen (ungebucht) | 4 | 20 | 80 |
| Einkaufsbestellungen | 0 | 0 | 0 |
| Projekte | 2 | 5 | 8 |

## 3. Prozessstufen

1. **Stammdaten:** Debitoren, Kreditoren, Dienstleistungsartikel, Projekte mit Planung und Kapazitäten.
2. **Ungebuchte Belege:** zusätzlich Angebote, Rahmenaufträge, Aufträge, Rechnungen (Entwürfe) und Projektrechnungsentwürfe.
3. **Gebuchte Belege:** Belege bleiben ungebucht; Projektstunden und Projektrechnungen werden über die Standardbuchung gebucht. Die Wahl der Stufe im Assistenten ist die Freigabe.
4. **Zahlungen und Ausgleich: gesperrt.** `CheckSelection` weist die Stufe mit einer Meldung ab, bevor etwas geplant wird.

## 4. Technische Eingriffe (alle additiv, nur für `CONSULTING` 4 wirksam)

| Bereich | Änderung |
| --- | --- |
| Item Catalog / Consulting Catalog | Neuer Katalog, `SupportsProfile`, `BuildValues`, `IsService` |
| Inventory Generator | Typ *Service*; keine Lagerbuchungsgruppe, keine Packeinheit, keine Nachbestellung; Validierung entsprechend |
| Item Relations / Item Masters / Item Setup | Lieferantenreferenzen in Basiseinheit; keine SKU/Variante/Ersetzung; Kategorien `CONSULT` + fünf Gruppen; Standardeinheiten `STD`/`STK`; Lieferantenverteilung wie Großhandel |
| Wholesale Profile | `CONSULTING` wählbar, Version 4, Pflichtmodul Projekte, Mengen, Zielliste ohne Einkauf, Belegziele immer ungebucht, Zahlungsstufe gesperrt |
| Process Coordinator | `IsConsulting`; sortimentsweite Artikelwahl, 1–3 Positionen, Stundenmengen |
| Sales Setup / Sales Documents | Dienstleistungsartikel zulässig; keine Lagerbuchungsgruppe/COGS-Prüfung und kein Lagerort in der Zeile für Dienstleistungen. Inventarartikel verhalten sich unverändert |
| Partner Catalog | Eigene Aktivitätslisten für Kunden und Lieferanten (gesperrte Datenpools) |
| Project Catalog | Acht Beratungsdefinitionen DE/EN; `HasMaterial` immer falsch |
| Starter Catalog | Vier geschützte Startvorlagen `{B55C4700-AB51-4047-9C00-00000000000N}` (Stammdaten, ungebuchte Belege, gebuchte Projekte, nur Projekte auf vorhandenen Stammdaten); Namen übersetzt, eigene Namen geschützt, Freigaben nie gesetzt |
| Assistent / Initialisierung / Dashboard | Branchenauswahl „Beratung“, eigene Zusammenfassung, Projekte gelten bei Bewegungsdaten als Prozess, Dashboard-Branchenbezeichnung |

Keine neue Tabelle, Seite oder Dependency; ein neues Codeunit (90499), Berechtigungssatz ergänzt.

## 5. Grenzen (bewusst)

- Kein Einkauf, keine Zahlungen/Ausgleiche, keine Gutschriften/Retouren für Dienstleistungen.
- Gebuchte Verkaufsbelege über Dienstleistungsartikel gibt es nicht; die Beleg-Nachweise (Artikelposten) sind lagerbezogen. Folgeticket nötig, falls gebuchte Verkaufsbelege über Dienstleistungen gewünscht sind.
- Zeitblätter, externe Ressourcen, Einkauf von Dienstleistungen (Subunternehmer) und Projektkosten/-erlös-Summen im Monitor fehlen weiter (Stand SF-065).
- Transaktionslauf auf vorhandenen Stammdaten: nur Projekte (Belegquellen bleiben auf Großhandel/Drogerie-Läufe und vorhandene Artikel beschränkt).
- Dienstleistungsartikel erscheinen nicht im Bestands-Dashboard (kein Lagerbestand).

## 6. Prüfung

[Lokale Nachweise](TESTS.md#sf-066--prüfstand) · [Manuelle Prüffälle MT-150 bis MT-158](MANUELLE_TESTS.md#sf-066--branchenpaket-beratung-nicht-ausgeführt)

## Korrekturen nach erstem Sandbox-Lauf (10.12.2026)

- Die Anteilssumme ungebuchter, gebuchter und teilweiser Belege wird für Beratungsziele vollständig zurückgesetzt (Summe 100).
- `Quantity` wird nur noch für Belegtypen gelesen (AL garantiert keinen Kurzschluss); die Größenmeldung ist branchenneutral.
- Die Stammdatenquelle (`BCSF Master Data Source`) akzeptiert Dienstleistungsartikel für den Verkauf (ohne Lagerort, Lagerbuchungsgruppe, COGS- und Bestandskorrekturkonten). Zuvor wurden alle Beleg-Einheiten als „Vor Anlage übersprungen“ gemeldet. Einkauf und Lager-Prozesse bleiben auf Lagerartikel beschränkt.
- Nativ noch zu prüfen: vollständiger Lauf mit Angeboten, Rahmenaufträgen, Aufträgen, Rechnungen und Projekten.

