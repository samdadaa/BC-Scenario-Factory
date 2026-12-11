# Gemischte Verkaufsbelege (SF-069A)

**Status: Zur Prüfung.** Lokal kompiliert (App 1.0.17.0), **nicht nativ in BC geprüft**. Gilt für die Pakete `CONSTRUCTION` und `SERVICE` in **Paketversion 5**. Version 4 (nur Lagerartikel) bleibt unverändert gültig; gespeicherte Läufe und Startvorlagen der Version 4 laufen weiter.

## 1. Verhalten

| Baustein | Version 4 | Version 5 |
| --- | --- | --- |
| Artikelzahl klein/mittel/groß | 24/72/144 (alles Lagerartikel) | 28/76/148 = 24/72/144 Lagerartikel + 4 Dienstleistungsartikel |
| Dienstleistungsartikel | keine | Bau: Montage und Einbau, Anlieferung und Baustellenlogistik, Aufmaß und Bauleitung, Entsorgung und Baustellenreinigung. Service: Wartungspauschale, Anfahrtspauschale, Inbetriebnahme und Funktionsprüfung, Störungsbehebung vor Ort. BC-Typ *Dienstleistung*, Einheit Stück („Einsatz“), 19 % MwSt., Wurzelkategorie des Pakets |
| Verkaufsbeleg | 2–5 Lagerpositionen (Rahmenaufträge 3–5) | gleiche Lagerpositionen **plus eine** Dienstleistungsposition als letzte Zeile (Menge 2, 4 oder 6) |
| Einkauf | Lagerartikel | unverändert: nur Lagerbereich (Artikelnummern 1 … Lagerzahl) |
| Gebuchte Stufe | Wareneingang vor Verkauf | unverändert; die Dienstleistungsposition hat keinen Bestand, keine Lagerprüfung und keinen Artikelposten |
| Projektmaterial | Lagerartikel | unverändert (Projektmaterial überspringt Nicht-Lagerartikel) |

## 2. Technische Eingriffe (alle additiv)

| Bereich | Änderung |
| --- | --- |
| `BCSF Service Lines Catalog` (90502, neu) | Dienstleistungsartikel, Lagerzahl, Dienstleistungsschlüssel (`Lagerzahl + 1 + ((Belegnummer + Position) mod 4)`) |
| Service/Construction Catalog | Version 5 unterstützt; Dienstleistungsnummern ab Lagerzahl + 1 liefern die Dienstleistungswerte |
| Process Coordinator | `MixedServiceLines`, `StockItemCount`; eine Position mehr je Verkaufsbeleg, Einkaufs- und Verkaufsartikelschlüssel nur im Lagerbereich; Menge der Dienstleistungsposition |
| Sales Documents / Sales Setup | Lagerprüfung (`HasStock`, `CheckStock`, Restbestand) nur für Lagerartikel |
| Wholesale Profile | Paketversion 5 für Bau und Service; Artikelmengen +4 |
| Starter Catalog | Lokalisierung für Version 4 und 5; Startvorlage Nr. 6 „gemischte Belege, gebucht“ nur, wenn die Startvorlage Nr. 3 noch Version 4 hat und Nr. 6 nicht entfernt oder geändert wurde |
| Master Data Source | unverändert: Quelllauf-Übernahme bleibt Version 4 |

Keine neue Tabelle, Seite oder Dependency; ein neues Codeunit (90502), Berechtigungssatz ergänzt.

## 3. Grenzen

- Transaktionsläufe auf vorhandenen Stammdaten oder aus einem Quelllauf erzeugen weiterhin reine Lagerbelege (kein Dienstleistungsartikel im Stammdatenpool).
- Beratung bleibt rein ungebucht; gebuchte Dienstleistungsbelege dort sind nicht Teil dieses Tickets.
- Keine Retouren oder Gutschriften für die Dienstleistungsposition (Gutschriften über das vorhandene Modul nur in der Zahlungsstufe).
- Der Assistent erzeugt automatisch Version 5. Bestehende Startvorlagen 1–5 behalten Version 4 (geschützt); neue Installationen erhalten alle Startvorlagen als Version 5.
