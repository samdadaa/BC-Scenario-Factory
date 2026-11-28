# Branchenpaket E-Commerce/Einzelhandel – Drogerie (SF-059)

**Status: Entwurf, Zur Prüfung.** Fachliche Spezifikation vor der Implementierung. Nichts davon ist ausführbar. Profilcode `ECOMMERCE`, neue Profilversion; `TRADE` bleibt unverändert. Nicht kompiliert, nicht nativ geprüft. Bestätigte Nutzervorgaben (28.11.2026) stehen im Ticket [SF-059](../TODO.md#sf-059--branchenpaket-e-commerceeinzelhandel-ecommerce).

## 1. Vorgaben

| Thema | Vorgabe |
| --- | --- |
| Sortiment | Drogerie, eigener Katalog, keine Werte aus dem Großhandelskatalog |
| Kunden | 90 % Privatkunden, 10 % Geschäftskunden |
| Retouren | 10 % der Verkaufsbelege: 5 % Komplettretoure, 5 % Zeilenretoure |
| Varianten | BC-Artikelvarianten ja |
| Lager | Pflichtmodul, einfaches Lagermodul (SF-028), kein gelenktes WMS |
| Bestandsaufbau | alle Branchen: Einkaufsbelege mit 3–6 Zeilen, nicht je Artikel ein Beleg |
| Ablauf | Fehler einer Einheit stoppt den Lauf nicht |

## 2. Eingriffspunkte im vorhandenen Code (Stand 28.11.2026)

| Aufgabe | Vorhandener Ort | Folgerung |
| --- | --- | --- |
| Artikelkatalog | `BCSF Item Catalog` (`SupportsProfile`, `BuildValues`); Wohin: `BCSF Item Masters`, `BCSF Item Relations` | Wählt heute nach Profilcode/-version. Neuer Zweig für `ECOMMERCE`; die Ausgabeschlüssel `diameter`/`thread`/`material` sind großhandelsspezifisch und brauchen ein generisches Attributmodell (**Zu prüfen:** Verwendung in Item Masters/Relations) |
| Partnernamen/Tätigkeiten | `BCSF Partner Catalog` (`Activity` kennt `ECOMMERCE` bereits) | Eigene Privat-/Geschäftskunden- und Markenlieferantenlisten ergänzen |
| Zufallswerte | `BCSF Seed Engine` | Unverändert; neuer Profilcode ⇒ andere Werte bei gleichem Seed |
| Einkaufsplanung | `BCSF Process Coordinator` (`WholesalePurchaseItemKey`, `WholesaleLineCount`, `WholesalePurchaseLineQuantity`, `WholesaleDemandForItem`), gebunden an `IsWholesaleQualityProfile` | Profilunabhängig machen, 3–6 Zeilen, Bedarf je Artikel; `TRADE` V5/V6 unverändert |
| Einkaufsbeleg | `BCSF Purchase Generator.CreateOrder` | Zeilenanzahl aus Planung, eine Standardbuchung je Beleg |
| Retouren | `BCSF Return Processor` (`PlanKind` fest ca. 12 %, `ReturnQuantity` halbe Menge) | Quote und Umfang (Beleg/Zeilen) aus dem Profil; `TRADE` behält Verhalten |
| Fehlerisolierung | `BCSF Queue Failure`, `BCSF Queue Dispatcher.ScheduleNext` | Offene Fehlerbehandlung Großhandel zuerst klären (Commit-Bereich, Weiterplanung) |

## 3. Sortiment Drogerie (Entwurf, zu bestätigen)

Sieben Artikelgruppen; jede Gruppe hat Artikelfamilien, Marken (eigene synthetische Markennamen, keine realen), Varianten und Packungsgrößen.

| Gruppe | Beispielfamilien | Variantenachse |
| --- | --- | --- |
| Körperpflege | Duschgel, Shampoo, Spülung, Handseife, Deo | Duft, Füllmenge |
| Kosmetik | Gesichtscreme, Make-up, Lippenpflege, Nagellack | Farbton, Größe |
| Reinigung/Haushalt | Spülmittel, Waschmittel, Allzweckreiniger, Müllbeutel | Duft, Packungsgröße |
| Gesundheit | Vitamine, Pflaster, Zahnpflege, Halsbonbons (ohne Arzneimittel) | Packungsgröße |
| Baby | Windeln, Feuchttücher, Babycreme | Größe, Stückzahl |
| Tierpflege | Tiernahrung (Snack), Pflegeshampoo | Geschmack, Gewicht |
| Papier/Hygiene | Taschentücher, Toilettenpapier, Küchenrolle | Lagenzahl, Rollenzahl |

Eindeutige Artikelidentität = Familie × Marke × Variante × Größe; Kapazität wird wie beim Großhandel begrenzt und ausgewiesen. Mengen je Größe: **Zu prüfen** (Vorschlag: klein 300, mittel 1.000, groß 4.000 Artikel).

## 4. Partner

- Debitoren: 90 % Privatkunden (Personennamen DE/EN, Privatadressen), 10 % Geschäftskunden (Firmen mit Rechtsform).
- Kreditoren: Markenhersteller und Großhändler für Drogerieartikel, eigene synthetische Namen.

## 5. Prozessmix

- Verkauf: viele kleine Belege (1–3 Zeilen), hoher Rechnungsanteil, Zahlung zeitnah; Angebote bleiben ungebucht.
- Retouren: 5 % ganzer Beleg, 5 % einzelne Zeilen, deterministisch je Seed.
- Einkauf: Bestandsaufbau über gebuchte Belege mit 3–6 Zeilen vor dem Verkauf, zusätzlich bewusst ungebuchte Belege.

## 6. Prüfumfang

Generator-Qualitätscheckliste SF-042; zwei Läufe `TRADE`/`ECOMMERCE` mit gleichem Seed liefern unterschiedliche Artikel und Partner; Reproduzierbarkeit je Seed; Retourenquoten; kein `STOCK`-Fall im gebuchten Standardlauf; DE/EN, Dashboard-Drilldowns. Native Prüfung offen.

## 7. Umsetzungsstand (28.11.2026, nicht kompiliert, nicht nativ geprüft)

Umgesetzt im Quellcode: Katalog (`BCSF Drugstore Catalog`), Kategorien und generische Attribute, Artikelvarianten (Duft/Farbton/Geschmack, 18 von 28 Familien), eigene Partnerlisten, Branchenauswahl im Assistenten (`Industry Code`), Mengen und Buchungsquoten je Größe, Lager als Pflichtmodul, sortimentsweite Einkaufsplanung mit 3–6 Zeilen, Retourenprofil 5 %/5 % (nur Verkaufsrechnungen, Folgeprozessstufe), vier Startervorlagen, DE/EN-Texte.

Grenzen: Varianten werden nicht in Belegzeilen verwendet; Fehlerisolierung gegenüber Standardcode-Commits ist nur für die Fertigung geändert (Rest benötigt Freigabe, siehe SF-059); Laufzeit des Bedarfsabgleichs bei vielen Verkaufsbelegen ist ungemessen.
