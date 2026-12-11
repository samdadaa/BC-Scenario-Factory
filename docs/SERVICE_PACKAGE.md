# Paket Service und Wartung (SERVICE 4) – Vertrag (SF-068)

Status: Zur Prüfung; lokal kompiliert, nicht nativ geprüft.

## Umfang je Größe (klein / mittel / groß)

| Entität | Klein | Mittel | Groß |
| --- | --- | --- | --- |
| Debitoren (Betreiber technischer Anlagen) | 20 | 100 | 500 |
| Kreditoren (Ersatzteil- und Komponentenlieferanten) | 4 | 12 | 24 |
| Artikel (Ersatzteile, Lagerartikel) | 24 | 72 | 144 |
| Einkaufsbestellungen | 10 | 36 | 72 |
| Verkaufsangebote | 6 | 30 | 120 |
| Rahmenaufträge | 3 | 8 | 16 |
| Verkaufsaufträge | 10 | 50 | 200 |
| Verkaufsrechnungen | 6 | 30 | 120 |
| Projekte (Serviceeinsätze) | 2 | 5 | 8 |

## Fachlogik

- **Katalog:** 12 Familien (Luftfilter, Ölfilter, Dichtungssatz, Kugellager, Keilrippenriemen, Umwälzpumpe, Temperatursensor, Schütz, Sicherungsautomat, Hydrauliköl, Kältemittel, Magnetventil) × 4 Ausführungen × 3 Marken = 144 Lagerartikel. Kategorien: Wurzel Ersatzteile mit vier Gruppen (Filter und Dichtungen, Mechanik und Antriebe, Elektrik und Sensorik, Betriebsstoffe und Armaturen). Attribute Marke, Ausführung, Gebinde. Aufschlag 40–55 %, MwSt. 19 %.
- **Partner:** nur Geschäftskunden (Gebäudemanagement, Klinik-, Hotel-, Rechenzentrumsbetrieb, Lebensmittelproduktion, Wohnungswirtschaft, Schwimmbad, Logistikzentrum); Lieferanten aus Filter-, Antriebs-, Pumpen-, Elektro-, Schmierstoff-, Kälte-, Armaturen- und Ersatzteilhandel.
- **Belege:** Planung und Quoten wie Großhandel 6 (Einkäufe 60 % gebucht, 20 % teilweise; Aufträge 50/25; Rechnungen 67 %; Angebote und Rahmenaufträge ungebucht). Verkaufsmengen 1 bis 8 Stück. Gebuchte Verkäufe beziehen Artikel aus gebuchten Einkäufen desselben Laufs (Wareneingang über Standardbuchung).
- **Projekte:** Pflichtmodul; acht Serviceeinsatz-Definitionen DE/EN (sieben mit Ersatzteilverbrauch, Projekt 8 intern ohne Erlös). Die Servicearbeit (Techniker-Stunden, Fakturierung) läuft über den vorhandenen Projektgenerator.
- **Stufen:** Stammdaten, ungebuchte Belege, gebuchte Belege (Freigabe), Zahlungen und Ausgleich.
- **Startvorlagen:** fünf geschützte Vorlagen `{B55C4900-AB51-4049-9C00-00000000000N}`, siehe [STARTER_TEMPLATES.md](STARTER_TEMPLATES.md).

## Entwurfsentscheidung

Der Katalog enthält ausschließlich Lagerartikel. Gemischte Verkaufsbelege aus Dienstleistungsartikeln und Lagerartikeln wurden bewusst nicht umgesetzt: Die bedarfsbasierte Einkaufsplanung (Großhandel-6-Pfad) und die Prüfung gebuchter Verkäufe setzen Lagerartikel voraus, und die Dienstleistungsartikel aus SF-066 sind nur im Verkauf zulässig. Die Servicearbeit wird über Projekte abgebildet. Gemischte Belege sind ein Folgeticket.

## Querschnitt

Dashboard (Branchenbezeichnung, vorhandene Drilldowns), Workflow (Assistent mit fünfter Branche, Zusammenfassung, Pflichtmodul Projekte), Stammdaten (Katalog, Partner, Projekte), Einrichtung (Einheiten, Lagerort, Pflichtmodul), Übersetzungen (XLIFF 1701 Einheiten, Dashboard-Fallback), Berechtigung (Codeunit 90500).

## Korrektur nach erstem Sandbox-Lauf

- Einkaufsbestellungen wurden teilweise „vor Anlage übersprungen“ (4 von 10), der Lauf scheiterte danach. Ursache: Die Einkaufsposition folgt dem Primärlieferanten des Artikels; das gilt nur, wenn die Artikelzahl durch die Lieferantenzahl teilbar ist (24 Artikel / 5 Lieferanten war es nicht). Lieferanten jetzt 4/12/24 bei 24/72/144 Artikeln. Rechnerisch geprüft: 0 abweichende Belege für alle Größen.

## Grenzen

Keine Retouren, Wartungsverträge als eigener Beleg, Serviceaufträge (Service Management), Gewährleistung oder gemischte Dienstleistungs-/Lagerbelege. Native Prüfung offen: MT-170 bis MT-178.

## Nachtrag SF-069A (Version 5)

Ab Paketversion 5 enthalten Verkaufsbelege zusätzlich eine Dienstleistungsposition (Wartungs-, Anfahrtspauschale, Inbetriebnahme, Störungsbehebung); Artikelzahl 28/76/148. Details: [MIXED_DOCUMENTS.md](MIXED_DOCUMENTS.md). Version 4 bleibt unverändert.
