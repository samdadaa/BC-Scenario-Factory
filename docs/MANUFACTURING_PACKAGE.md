# Branchenpaket Fertigung (SF-070)

**Status: Zur Prüfung.** Implementiert und lokal kompiliert (App 1.0.18.0). **Nicht nativ in BC geprüft**, keine menschliche Abnahme. Profilcode `MANUFACTURING`, Paketversion **4**. Die Versionen 1–3 dieses Codes sind ältere technische Planungsvorlagen und bleiben unverändert.

## 1. Umfang

| Baustein | Umsetzung |
| --- | --- |
| Debitoren | Industriekunden (Maschinenbau, Anlagenbau, Fahrzeugzulieferer, Elektrotechnik, Medizintechnik, Haustechnik, Metallverarbeitung, Gerätebau) |
| Kreditoren | Material- und Komponentenlieferanten (Stahlhandel, Aluminiumwerk, Kunststoffwerk, Elektronikvertrieb, Schraubengroßhandel, Antriebstechnik, Dichtungstechnik, Metallhalbzeug) |
| Artikel | Eigener Katalog `BCSF Manufacturing Catalog`: 12 Materialfamilien × 4 Ausführungen × 3 Marken = **144 Lagerartikel** (Rohstoffe und Zukaufteile), Wurzelkategorie `RAWMAT` mit vier Gruppen (Metall, Kunststoff, Elektrik/Elektronik, Verbindungs- und Antriebselemente), Attribute Marke/Ausführung/Gebinde, 19 % MwSt. |
| Belege | Einkauf und Verkauf nach dem Großhandel-6-Pfad: Verkaufsmengen 5–50 in Fünferschritten; gebuchte Verkäufe nur über Artikel aus gebuchten Einkäufen desselben Laufs (Wareneingang vor Verkauf) |
| Fertigung | **Pflichtmodul** (Business Central Premium). In der Stufe „Folgeprozesse“ entsteht für etwa **35 %** der gebuchten Einkaufsrechnungen (andere Pakete: 12 %) eine zertifizierte Fertigungsstückliste aus ein bis zwei Einkaufsartikeln, ein synthetischer Fertigungsartikel und ein Fertigungsauftrag: freigegeben (ungebucht) oder mit gebuchtem Verbrauch/Output und beendet (Standardstatusänderung). Technik und Grenzen wie SF-029 |
| Stufen | Alle vier Stufen; Fertigungsaufträge entstehen erst in Stufe 4, weil die Fertigung ein Folgeprozess an gebuchten Einkäufen ist |
| Startvorlagen | Vier geschützte Vorlagen `{B55C5100-AB51-4051-9C00-00000000000N}` (Stammdaten, ungebuchte Belege, gebuchte Belege, Zahlungen und Fertigung) |

## 2. Mengen je Paketgröße

| Entität | Klein | Mittel | Groß |
| --- | --- | --- | --- |
| Debitoren | 20 | 100 | 500 |
| Kreditoren | 6 | 24 | 48 |
| Artikel | 24 | 72 | 144 |
| Einkaufsbestellungen | 12 | 40 | 80 |
| Verkaufsangebote | 6 | 30 | 120 |
| Rahmenaufträge | 3 | 8 | 16 |
| Verkaufsaufträge | 10 | 50 | 200 |
| Verkaufsrechnungen | 5 | 25 | 100 |

Die Kreditorenzahl teilt die Artikelzahl (Primärlieferant je Artikel, Lehre aus SF-068).

## 3. Technische Eingriffe (alle additiv, nur für `MANUFACTURING` 4 wirksam)

| Bereich | Änderung |
| --- | --- |
| Manufacturing Catalog (90503, neu) | Katalog, Kategorien |
| Item Catalog / Item Masters / Item Setup | `SupportsProfile`, `BuildValues`, Kategorien, Primärlieferant |
| Wholesale Profile | `MANUFACTURING` wählbar, Version 4, Pflichtmodul Fertigung, Mengen, Bezeichnung |
| Process Coordinator | `IsManufacturing`; Artikelwahl wie Großhandel 6, Verkaufsmengen 5–50 |
| Production Processor | Fertigungsanteil 35 % für dieses Paket (Standard 12 %) |
| Sales Setup / Master Data Source | Kandidatenübernahme und Quelllauf-Übernahme für Version 4 |
| Partner Catalog | Eigene Kunden- und Lieferantenaktivitäten (gesperrte Datenpools), Artikelbeispiel |
| Starter Catalog | Vier geschützte Startvorlagen; Namen übersetzt, eigene Namen geschützt, Freigaben nie gesetzt |
| Assistent / Initialisierung / Dashboard | Siebte Auswahl „Fertigung“, Hinweistext, Quelllauf-Filter, Branchenbezeichnung |

Keine neue Tabelle, Seite oder Dependency; ein neues Codeunit (90503), Berechtigungssatz ergänzt.

## 4. Grenzen (bewusst)

- Voraussetzung ist eine Lizenz/Berechtigung für die Fertigungsobjekte (Premium): fehlt sie, bricht die Prüfung der Pflichtmodule mit der bekannten Premium-Meldung ab, bevor etwas geschrieben wird.
- Die erzeugten Fertigerzeugnisse sind synthetische Artikel („Produced …“, SF-029); sie werden in diesem Paket nicht verkauft. Verkauft werden die Katalogartikel (Rohstoffe und Zukaufteile, z. B. Ersatzteil- und Direktverkauf).
- Kein Arbeitsplan, keine Kapazität, keine Mehrstufigkeit, keine Ausschussbuchung, keine Kalkulation.
- Fertigung nur in Stufe 4; keine ungebuchten Fertigungsaufträge ohne gebuchte Einkäufe.
- Transaktionsläufe auf vorhandenen Stammdaten: Belege nur aus dem vorhandenen Artikelpool.
