# Paket Bau (CONSTRUCTION 4) – Vertrag (SF-067)

Status: Zur Prüfung; lokal kompiliert, nicht nativ geprüft.

## Umfang je Größe (klein / mittel / groß)

| Entität | Klein | Mittel | Groß |
| --- | --- | --- | --- |
| Debitoren (Geschäftskunden) | 15 | 80 | 400 |
| Kreditoren (Baustofflieferanten) | 6 | 20 | 50 |
| Artikel (Baustoffe, Lagerartikel) | 24 | 72 | 144 |
| Einkaufsbestellungen | 12 | 40 | 80 |
| Verkaufsangebote | 6 | 30 | 120 |
| Rahmenaufträge | 3 | 8 | 16 |
| Verkaufsaufträge | 10 | 50 | 200 |
| Verkaufsrechnungen | 4 | 20 | 80 |
| Projekte | 2 | 5 | 8 |

## Fachlogik

- **Katalog:** 12 Familien (Zement, Hochlochziegel, Betonstahlmatte, Konstruktionsvollholz, OSB-Platte, Mineralwolle-Dämmplatte, Dachziegel, Mantelleitung, Kupferrohr, HT-Abflussrohr, Gipskartonplatte, Fassadenfarbe) × 4 Ausführungen × 3 Marken. Kategorien: Wurzel Baustoffe mit sechs Gruppen. Attribute Marke, Ausführung, Gebinde. Kosten nach Ausführung und Marke gestaffelt, Aufschlag 35–50 %, MwSt. 19 %. Kapazität 144; größere Mengen werden abgelehnt.
- **Partner:** nur Geschäftskunden (Bauträger, Wohnungsbau, Gewerbebau, Dachdeckerei, Zimmerei, Trockenbau, Sanierung, Hausverwaltung); Lieferanten aus Baustoffhandel, Betonwerk, Holz-, Elektro-, Sanitär-, Dämmstoff-, Fliesen- und Farbengroßhandel.
- **Belege:** Planung und Quoten wie Großhandel 6 (Einkäufe 60 % gebucht, 20 % teilweise; Aufträge 50/25; Rechnungen 67 %; Angebote und Rahmenaufträge ungebucht). Verkaufsmengen 5 bis 50 in Fünferschritten. Gebuchte Verkäufe beziehen Artikel aus gebuchten Einkäufen desselben Laufs (Wareneingang über Standardbuchung).
- **Projekte:** Pflichtmodul; acht Baustellendefinitionen DE/EN (sieben mit Materialverbrauch, Projekt 8 intern ohne Erlös).
- **Stufen:** Stammdaten, ungebuchte Belege, gebuchte Belege (Freigabe), Zahlungen und Ausgleich.
- **Startvorlagen:** fünf geschützte Vorlagen, siehe [STARTER_TEMPLATES.md](STARTER_TEMPLATES.md).

## Querschnitt

Dashboard (Branchenbezeichnung, vorhandene Drilldowns), Workflow (Assistent mit vierter Branche, Zusammenfassung), Stammdaten (Katalog, Partner, Projekte), Einrichtung (Einheiten STK/KRT, Lagerort, Pflichtmodul Projekte), Übersetzungen (XLIFF 1691 Einheiten, Dashboard-Fallback).

## Grenzen

Keine Retouren, Montage, Lagerverwaltung oder Planung als Pflichtbestandteil; optionale Module wie im Großhandel. Keine Dienstleistungs- oder Subunternehmerpositionen (Folgeticket). Native Prüfung offen: MT-160 bis MT-168.

## Korrektur nach erstem Sandbox-Lauf

- Fehler „Artikel: Im Generatorvertrag fehlt das Feld itemType“: `BCSF Item Catalog.IsService` prüfte `Contains('itemType') and GetText(...)` in einem Ausdruck. AL kürzt `and` nicht zuverlässig ab, daher wurde `GetText` auch für Lagerartikel ohne Feld ausgewertet. Jetzt getrennte Prüfung mit frühem `exit(false)`. Betraf alle Nicht-Dienstleistungspakete mit SF-066-Stand (Bau, Großhandel, Drogerie). Native Prüfung offen.
