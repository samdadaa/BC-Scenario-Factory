# Paket Distribution und Logistik (DISTRIBUTION 4) – Vertrag (SF-069)

Status: Zur Prüfung; lokal kompiliert, nicht nativ geprüft.

## Umfang je Größe (klein / mittel / groß)

| Entität | Klein | Mittel | Groß |
| --- | --- | --- | --- |
| Debitoren (Handels- und Versandunternehmen) | 25 | 120 | 600 |
| Kreditoren (Verpackungs- und Ausrüstungshersteller) | 4 | 12 | 24 |
| Artikel (Logistikbedarf, Lagerartikel) | 24 | 72 | 144 |
| Einkaufsbestellungen | 12 | 48 | 96 |
| Verkaufsangebote | 4 | 20 | 80 |
| Rahmenaufträge | 3 | 8 | 16 |
| Verkaufsaufträge | 12 | 60 | 240 |
| Verkaufsrechnungen | 5 | 25 | 100 |

Die Lieferantenzahl teilt die Artikelzahl (Pflicht: Einkaufspositionen folgen dem Primärlieferanten, siehe Korrektur in [SERVICE_PACKAGE.md](SERVICE_PACKAGE.md)).

## Fachlogik

- **Katalog:** 12 Familien (Versandkarton, Stretchfolie, Paketklebeband, Luftpolsterfolie, Europalette, Gitterbox, Handhubwagen, Weitspannregal, Spanngurt, Kantenschutz, Thermoetiketten, Etikettendrucker) × 4 Ausführungen × 3 Marken = 144 Lagerartikel. Kategorien: Wurzel Logistikbedarf mit vier Gruppen (Verpackung, Paletten und Lagertechnik, Ladungssicherung, Kennzeichnung). Aufschlag 30–45 %, MwSt. 19 %.
- **Partner:** nur Geschäftskunden (Versandhandel, Onlinehändler, Lebensmittel-, Möbel-, Getränkehandel, Fachgroßhandel, Lagerdienstleister, Produktion); Lieferanten aus Kartonagen, Folien, Paletten, Fördertechnik, Etiketten, Gurten, Regalbau, Kunststoff.
- **Belege:** Planung und Quoten wie Großhandel 6. Verkaufsmengen 10 bis 100 in Zehnerschritten (Handelsmengen). Gebuchte Verkäufe beziehen Artikel aus gebuchten Einkäufen desselben Laufs.
- **Lagerverwaltung:** Pflichtmodul (wie bei Drogerie): Lagerorte und Umlagerungen über den vorhandenen Lagerprozess; keine neue Logik.
- **Projekte:** nicht Teil des Pakets (optionales Modul mit den allgemeinen Projektdefinitionen).
- **Stufen:** Stammdaten, ungebuchte Belege, gebuchte Belege (Freigabe), Zahlungen und Ausgleich.
- **Startvorlagen:** vier geschützte Vorlagen `{B55C5000-AB51-4050-9C00-00000000000N}`, siehe [STARTER_TEMPLATES.md](STARTER_TEMPLATES.md).

## Querschnitt

Dashboard (Branchenbezeichnung, vorhandene Drilldowns), Workflow (Assistent mit sechster Branche, Pflichtmodul Lagerverwaltung, Zusammenfassung), Stammdaten (Katalog, Partner), Einrichtung (Einheiten, Lagerort, Lagerverwaltungs-Grundlage), Übersetzungen (XLIFF 1710 Einheiten, Dashboard-Fallback), Berechtigung (Codeunit 90501).

## Grenzen

Keine Retouren, Kommissionierung/Versandplanung als eigener Prozess, Frachtabrechnung oder Dienstleistungsabrechnung. Native Prüfung offen: MT-180 bis MT-188.
