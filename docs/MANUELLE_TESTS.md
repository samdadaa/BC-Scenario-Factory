# Manueller Testkatalog

Stand 26.11.2026 · App 1.0.12.0 · **Ergebnisspalte bewusst leer: keiner dieser Fälle wurde im Rahmen der Erstellung ausgeführt.** Referenzmengen stammen aus der bestehenden Dokumentation ([TESTANLEITUNG](review/TESTANLEITUNG.md), [COMPANY_INITIALIZATION](COMPANY_INITIALIZATION.md), [STARTER_TEMPLATES](STARTER_TEMPLATES.md), [CONFIG_EXPORT](CONFIG_EXPORT.md)) und sind in der Sandbox zu bestätigen. Nur eine frische, isolierte Sandbox-Firma ohne echte Daten verwenden.

Protokoll je Fall (ohne sensible Daten): BC-Version/Lokalisierung, Firma, Rolle, App-Version, Vorlage/Seed, Datum, Run-/Job-ID, beobachtetes Ergebnis. Zurück zu [TESTS](TESTS.md) · [README](../README.md).

## A. Installation, Einrichtung, Sicherheit

| ID | Funktion | Schritte | Erwartetes Ergebnis | Ergebnis |
| --- | --- | --- | --- | --- |
| MT-01 | Installation ohne Nebenwirkung | App in frischer Sandbox-Firma veröffentlichen. Vorlagen-, Job- und Kontenplan-Tabellen prüfen. | Keine Vorlagen, Jobs, Kontenplan- oder Standarddatenänderung durch die Installation. |  |
| MT-02 | Berechtigungssatz | Benutzer ohne und mit **BCSF ADMIN** die Einrichtung öffnen lassen. | Ohne Satz: Zugriff verweigert. Mit Satz: Einrichtung öffnet; Standardtabellenrechte werden dadurch nicht vergeben. |  |
| MT-03 | Mandant initialisieren (SKR03) | Einrichtung → Mandant initialisieren → SKR03 → bestätigen. | Kontenplan, Buchungsgruppen, Nummernserien, Startervorlagen angelegt; Generierung erlaubt; Buchungsfreigabe in neuer Firma aus. |  |
| MT-04 | Mandant initialisieren (SKR04) | Wie MT-03 in separater frischer Firma mit SKR04. | Wie MT-03 mit SKR04-Konten. |  |
| MT-05 | Vorhandene Einrichtung übernehmen | In bereits eingerichteter Firma „vorhandene Einrichtung“ wählen. | Keine Finanzänderung; Übernahme oder konkreter Konflikt-/Rechtehinweis. |  |
| MT-06 | Abbruch und Wiederholung | Dialog abbrechen, Initialisierung zweimal ausführen. | Abbruch ändert nichts; Wiederholung erzeugt keine Duplikate. |  |
| MT-07 | Produktionssperre | Generierung in einer Nicht-Sandbox-Umgebung bzw. nicht freigegebenen Firma starten (nur falls gefahrlos möglich). | Start wird serverseitig verweigert, auch im Hintergrundlauf. |  |
| MT-08 | Generierung abschalten | Generierung in der Einrichtung ausschalten, Vorlage starten. | Kein neuer Job; Vorlagenstart schaltet nichts heimlich wieder ein. |  |

## B. Vorlagen und Assistent

| ID | Funktion | Schritte | Erwartetes Ergebnis | Ergebnis |
| --- | --- | --- | --- | --- |
| MT-10 | Startvorlagen laden | Szenarien → Startvorlagen laden, wiederholen. | Vorlagen vorhanden (docs nennen 56 in frischer Firma, zu bestätigen); Wiederholung ohne Duplikate, Namen/Mengen unverändert. |  |
| MT-11 | Funktionstest Partner 5/5 | Vorlage „Allgemeines Unternehmen – Funktionstest: Debitoren und Kreditoren“ → Vorlage ausführen. | Laufkarte öffnet; 2 von 2 Paketen bestätigt, 5 Debitoren, 5 Kreditoren, Qualität „Bestanden“, kein Sachposten. |  |
| MT-12 | Assistent Großhandel Klein, Stammdaten | Assistent: Kontenplan → Großhandel → Klein → Stammdaten → Zusammenfassung → Start. | Zusammenfassung nennt Mengen (docs: 20 Debitoren, 5 Kreditoren, 40 Artikel); ein Hintergrundjob; keine Belege. |  |
| MT-13 | Größen Mittel/Groß | Größe Mittel bzw. Groß wählen, nur Zusammenfassung prüfen (nicht starten). | Mengen skalieren mit dem hinterlegten Faktor (docs: 10 bzw. 100). |  |
| MT-14 | Gesperrte Branchen/Stufen | Nicht unterstützte Branche und Buchungsstufe ohne Voraussetzung wählen. | Auswahl gesperrt bzw. Start verweigert, keine stille Freigabe. |  |
| MT-15 | Doppelstart | Start zweimal kurz nacheinander auslösen. | Nur ein Lauf; kein Duplikat. |  |
| MT-16 | Vorlage kopieren, ändern, archivieren, wiederherstellen, löschen | Eigene Vorlage anlegen/kopieren, archivieren, wiederherstellen, unbenutzte löschen. | Verwendete Vorlagen bleiben geschützt; archivierte Vorlagen erzeugen keine neuen Snapshots. |  |
| MT-17 | Vorlagen-Export/-Import | Zwei eigene Vorlagen exportieren, in anderer Firma importieren. | Zwei Kopien mit neuen GUIDs; keine Jobs/Läufe importiert; fehlerhafte Datei → kein Teilimport. |  |

## C. Datenerzeugung und Prozessstufen

| ID | Funktion | Schritte | Erwartetes Ergebnis | Ergebnis |
| --- | --- | --- | --- | --- |
| MT-20 | Ungebuchte Belege | Großhandel Klein, Stufe „ungebuchte Belege“ starten. | Docs-Referenz: 15 Einkaufsbestellungen, 5 Verkaufsangebote, 12 Verkaufsaufträge, 3 Verkaufsrechnungen; keine Posten; Partner/Artikel stammen aus demselben Lauf. |  |
| MT-21 | Gebuchte Belege | Stufe „gebuchte Belege“ wählen (keine separate Buchungsfreigabe mehr im Assistenten), starten. | Die Wahl der Stufe ist die Freigabe; bei „Nur Stammdaten“/„ungebuchte Belege“ wird nicht gebucht. Bei gebuchter Stufe: Einkaufsrechnungen/Wareneingänge, Verkaufsrechnungen, Teilquoten nur bei Aufträgen; Angebote bleiben ungebucht. |  |
| MT-22 | Zahlungen und Ausgleich | Stufe Zahlungen/Ausgleich. | Zahlungen auf Bankkonto; Mix aus voll, Raten, Teilzahlung und offen; Rechnungsdatum ≤ Zahlungsdatum; Restbeträge nachvollziehbar. |  |
| MT-23 | Gutschriften und Retouren | Folgeprozess Gutschriften/Retouren aktivieren. | Ungebuchte sowie teil-/vollgebuchte Gutschriften zu gebuchten Rechnungen; Rücksendebelege. |  |
| MT-24 | Lagerbewegungen ohne WMS | Folgeprozess Lagerbewegungen aktivieren. | Zu-/Abgang, Inventurdifferenz, Umlagerung über Transitlager; Bestand je Lagerort/Datum nicht negativ. |  |
| MT-25 | Lagereingang/Einlagerung | Optionales Modul Lager wählen. | Lagereingang und Einlagerung über Standard; kontrollierter Skip mit Hinweis, falls Voraussetzung fehlt. |  |
| MT-26 | Fertigung | Optionales Modul Fertigung wählen. | Fertigungsstückliste und Fertigungsauftrag über Standard. |  |
| MT-27 | Montage | Optionales Modul Montage wählen. | Montageartikel mit Stückliste, ungebuchter sowie voll/teilweise gebuchter Montageauftrag. |  |
| MT-28 | Projekte | Optionales Modul Projekte wählen. | Projekte, Aufgaben, Planungszeilen, Verbrauch, ungebuchte/teil-/vollgebuchte Abrechnung. |  |
| MT-29 | Service | Optionales Modul Service wählen. | Serviceartikel und Serviceauftrag. |  |
| MT-30 | Anlagen | Optionales Modul Anlagen wählen. | Anlage, Anschaffung, erste Abschreibung. |  |
| MT-31 | CRM | Optionales Modul CRM wählen. | Kampagne und Verkaufschance. |  |
| MT-32 | Planungsvorschläge | Optionales Modul Planung wählen. | Planungsvorschläge über Standard-Dispositionsengine. |  |
| MT-33 | Zeitraum und Seed | Zwei Läufe mit gleichem Seed, einmal anderer Seed; Feld „Daten erzeugen ab“ setzen. | Gleiche Eingabewerte bei gleichem Seed (keine gleichen BC-Nummern); Daten im Zeitraum bis gestern; Wareneingang ≤ Verkauf. |  |
| MT-34 | Buchhaltung abstimmen | Sach-, MwSt.-, Artikel-, Wertposten, Lagerwert, Bilanz/GuV gegen Belegzeilen prüfen. | Summen stimmen mit Belegzeilen überein. |  |

## D. Queue, Fehler, Wiederaufnahme

| ID | Funktion | Schritte | Erwartetes Ergebnis | Ergebnis |
| --- | --- | --- | --- | --- |
| MT-40 | Hintergrundbetrieb | Lauf starten, Browser/Client schließen, später öffnen. | Lauf läuft in der Job Queue weiter, Fortschritt sichtbar. |  |
| MT-41 | Pause, Fortsetzen, Abbruch | Laufenden Lauf pausieren, fortsetzen, anderen abbrechen. | Wirkt an Paketgrenzen; erzeugte Ergebnisse bleiben; keine blinde Wiederholung. |  |
| MT-42 | Fehler pro Geschäftsvorfall | Gezielt einen Beleg fehlschlagen lassen (z. B. fehlende Einrichtung). | Nur dieser Vorfall betroffen; unklare Buchungsergebnisse als NeedsReview; unabhängige Vorgänge laufen weiter. |  |
| MT-43 | Kein Doppelbuchen beim Retry | Fehler nach Buchung/vor Checkpoint provozieren, fortsetzen. | Entweder vollständiger Rollback oder gesperrte unklare Arbeit; keine Doppelrechnung/-zahlung. |  |
| MT-44 | Fehlende Rechte | Hintergrundnutzer ohne Standardrechte starten. | Konkreter Befund statt stiller Fehler. |  |
| MT-45 | Modulare Läufe | Nur Stammdaten, danach nur Einkauf/Verkauf auf bestätigten Stammdaten desselben Mandanten. | Quelle wird wiederverwendet; Laufart wird in Zusammenfassung/Dashboard gezeigt. |  |

## E. Dashboard, Monitoring, Ergebnisse

| ID | Funktion | Schritte | Erwartetes Ergebnis | Ergebnis |
| --- | --- | --- | --- | --- |
| MT-50 | Dashboard öffnen | Rolle/Profil „BC Scenario Factory“ bzw. Dashboard öffnen. | Drei Ansichten (Generierung, Mandantendaten, Läufe), aktualisiert sich im Hintergrund ohne Flackern. |  |
| MT-51 | Kacheln und Drilldowns | Kachel anklicken (Debitoren, Rechnungen, Zahlungen …). | Öffnet die gefilterte BC-Liste mit der angezeigten Menge, sofern berechtigt. |  |
| MT-52 | Detail-Overlay | Modulkarte öffnen; Esc, Klick außerhalb, Schließen. | Overlay schließt jeweils; Fokus und Scroll bleiben erhalten. |  |
| MT-53 | Laufmonitor | Laufmonitor öffnen: Status, Schrittfortschritt, Batches, Statushistorie. | Werte entsprechen dem Lauf; Aktionen nur im passenden Zustand. |  |
| MT-54 | Qualitätsabschluss | Abgeschlossenen Lauf: Validierungsergebnisse öffnen. | Pflichtprüfungen Bestanden; Warnungen separat; Herkunft je Ergebnis nachvollziehbar. |  |
| MT-55 | Sprache | Sitzung Deutsch, dann Englisch: Einrichtung, Assistent, Dashboard, Fehlermeldungen. | Alle Texte in der Sprache; keine unübersetzten Texte. |  |
| MT-56 | Tastaturbedienung | Dashboard nur per Tastatur bedienen. | Fokus sichtbar, Aktionen erreichbar. |  |

## E2. Drogerie (SF-059, nicht nativ geprüft)

| ID | Funktion | Schritte | Erwartetes Ergebnis | Ergebnis |
| --- | --- | --- | --- | --- |
| MT-70 | Branchenwahl | Assistent: Kontenplan → Branche Drogerie → Klein → Stammdaten → Start. | Zusammenfassung nennt Drogerie, 30 Debitoren, 4 Kreditoren, 40 Artikel; Lager als Pflichtmodul gesperrt vorgewählt. |  |
| MT-71 | Eigene Daten | Lauf Großhandel und Drogerie mit gleichem Seed vergleichen. | Artikel, Kategorien, Debitoren und Kreditoren unterscheiden sich vollständig; Artikel haben Attribute Marke/Produktlinie/Inhalt. |  |
| MT-72 | Varianten | Artikel der Familien Duschgel, Lippenpflege, Tiersnack öffnen. | Zwei Artikelvarianten mit Barcode (Nummernbereich 29…); Artikel ohne Varianten (z. B. Müllbeutel) haben keine. |  |
| MT-73 | Bestandsaufbau | Stufe gebuchte Belege, Klein/Mittel. | Einkaufsbelege mit 3–6 Zeilen; kein Verkaufsbeleg bleibt wegen fehlendem Bestand ungebucht (STOCK-Zähler 0, sonst dokumentieren). |  |
| MT-74 | Retouren | Stufe Zahlungen/Ausgleich, Mittel. | Rund 10 % der Verkaufsrechnungen mit Retoure: 5 % alle Zeilen (volle Menge), 5 % eine Zeile (halbe Menge); gebuchte Rücklieferung und Gutschrift. |  |
| MT-75 | Vorlagen | Vorlagenliste öffnen. | Vier Drogerie-Starter vorhanden; keine Buchungsfreigabe in den Vorlagen. |  |
| MT-76 | Sprache | Assistent und Dashboard in DE und EN. | Branchenname und neue Texte übersetzt. |  |
| MT-80 | Kontenplan 4.0.0 | Frische Firma, SKR03 und SKR04 einrichten; Einkaufsrechnung mit Sachkonto (Aufwand 19 %, Miete 0 %, Wareneingang 7 %) und Verkaufsrechnung mit Erlöskonto 7 % buchen. | Buchung ohne Fehler zu Buchungsgruppen oder MwSt.-Matrix; Bilanz, GuV und BWA ohne Differenz; Firma mit Paket 3.0.0 bleibt unverändert. |  |
| MT-90 | Vollbild öffnen/verlassen | Dashboard öffnen; Symbol oben rechts in der Toolbar klicken; Symbol erneut klicken; erneut öffnen und Escape drücken. | Dashboard füllt den ganzen Bildschirm ohne BC-Navigation; Symbol wechselt Maximieren/Minimieren, Tooltip „Vollbild öffnen“/„Vollbild verlassen“; Verlassen über Symbol und Escape. |  |
| MT-91 | Vollbild: Zustand | Tab, Suche, Filter, Scrollposition setzen und Detail-Overlay öffnen; laufenden Lauf beobachten; mehrfach wechseln. | Ansicht, Filter, Suche, Scroll und Overlay bleiben; Laufanzeige aktualisiert sich weiter; kein Neuladen, kein Flackern. |  |
| MT-92 | Vollbild: Auflösungen | Vollbild bei 1366×768, 1920×1080, 2560×1440 und Browser-Zoom 80–150 % prüfen. | Mehr Karten nebeneinander, keine abgeschnittenen Inhalte, keine überdimensionierten Kacheln. |  |
| MT-93 | Vollbild nicht verfügbar | Sitzung/Browser, in dem das Vollbild gesperrt ist (z. B. Einbettung ohne fullscreen-Erlaubnis). | Symbol fehlt oder Meldung „Vollbild ist in diesem Browser oder dieser Business-Central-Sitzung nicht verfügbar.“; Dashboard bleibt nutzbar. |  |
| MT-94 | Vollbild und BC-Seiten | Im Vollbild Einrichtung, Vorlagen, eine Kennzahlkarte und einen Lauf-Befehl anklicken; zum Vergleich Aktualisieren und Lauf wechseln. | Vor dem Öffnen jeder Standardseite endet das Vollbild und die BC-Seite ist sichtbar; Aktualisieren/Lauf wechseln lässt das Vollbild bestehen. |  |

## F. Konfigurationspaket und Test-App

| ID | Funktion | Schritte | Erwartetes Ergebnis | Ergebnis |
| --- | --- | --- | --- | --- |
| MT-60 | Datenexportpaket | Dashboard → Datenexportpaket vorbereiten (aktuelle Firma) → Nach Excel exportieren. | Paket BCSF-ALL-DATA mit Tabellen der aktuellen Firma (docs: 128 Tabellen); Blatt je Tabelle. |  |
| MT-61 | Test-App ausführen | Test-App `tests/SF019` veröffentlichen, alle Tests im AL Test Tool ausführen. | Im Code gezählt: 79 Testmethoden; Ergebnis hier eintragen. Referenzmethoden brauchen einen abgeschlossenen kleinen Lauf. |  |
| MT-62 | Upgrade eines Altstands | Kopie eines Altstands mit normalem Schema-Sync aktualisieren. | Historische Läufe, eigene Vorlagen, archivierte Starter erhalten; kein ForceSync. |  |

## G. DATEV-Kontenrahmen (SF-061, nicht nativ geprüft)

Details und Grenzen: [DATEV_CHART.md](DATEV_CHART.md). Alle Fälle jeweils für SKR03 **und** SKR04 und mit Paketgröße Klein sowie Groß ausführen.

| ID | Funktion | Schritte | Erwartetes Ergebnis | Ergebnis |
| --- | --- | --- | --- | --- |
| MT-100 | Vollständiger SKR03 (Klein) | Frische Sandbox-Firma, Mandant initialisieren → SKR03, Vorschau und Anwenden. Anzahl der Sachkonten zählen (Liste Sachkontenplan). Initialisierung bzw. Industrielauf Klein wiederholen. | Vorschau nennt „1.268 Konten in den Kontenrahmendaten …“; nach dem Anwenden 1.268 DATEV-Konten plus Summenkonten 1998/3998/9998 (Paketkonten mit eigenen Nummern zählen mit). Zweiter Lauf: 0 neue Konten, keine Duplikate. |  |
| MT-101 | Vollständiger SKR04 (Klein) | Wie MT-100 in separater frischer Firma mit SKR04. | 1.337 DATEV-Konten plus Summenkonten; zweiter Lauf ohne neue Konten. |  |
| MT-102 | Paketgröße unabhängig | Je eine frische SKR03-Firma mit Größe Klein und Groß starten (nur Stammdaten genügt). Kontenzahl vergleichen. | Identische Kontenzahl; nur Mengen der Stammdaten unterscheiden sich. |  |
| MT-103 | Vorhandene BC-Standardeinrichtung | Firma mit BC-Standardkontenplan: „vorhandene Einrichtung verwenden“, danach Großhandel-Lauf. Kontenzahl vorher/nachher; Konten 1202 und 3301 prüfen. | Kein neues Sachkonto, keine Namens-/Nummernänderung; 1202 und 3301 haben Direktbuchung Nein (Sonderbehandlung unverändert). |  |
| MT-104 | Bestehende 4.0.0-Firma ergänzen | Firma, die vor SF-061 mit SKR03/SKR04 initialisiert wurde: Industrielauf starten (Stammdaten). Stichproben: Paketkonten (z. B. 8400, 4930), neu ergänzte Konten. | Fehlende Konten ergänzt; vorhandene Konten (Name, Direktbuchung, Buchungsgruppen) unverändert; bei fehlendem Einfügerecht läuft der Lauf wie bisher ohne Ergänzung. |  |
| MT-105 | Einkaufsrechnung Fremdleistung 19 % | Einkaufsrechnung an einen Kreditor mit Inland-Buchungsgruppen, eine Sachkontozeile SKR03 3106 bzw. SKR04 5906 (Fremdleistungen 19 % Vorsteuer), 1.000 netto, buchen. Sachposten, MwSt.-Posten, Kreditorenposten prüfen. | Buchung gelingt; Aufwand 1.000 auf dem Konto, Vorsteuer 190 auf dem Vorsteuerkonto des Pakets, Kreditorenposten 1.190 auf dem Sammelkonto 1600 (SKR03) bzw. 3300 (SKR04). |  |
| MT-106 | Einkaufsrechnung Verpackung/Fracht | Sachkontozeilen SKR03 4710 Verpackungsmaterial und 4730 Ausgangsfrachten bzw. SKR04 6710 und 6740, 19 %. | Buchung gelingt, Vorsteuer 19 %; Gen./MwSt.-Produktgruppe der Zeile aus dem Konto (DIENST/INLAND). |  |
| MT-107 | Gemischte Einkaufsrechnung | Eine Zeile Artikel (Wareneinkauf) und eine Zeile Sachkonto (3106/5906) in einer Rechnung. | Buchung gelingt; Artikel über Bestandsbuchung, Sachkonto direkt, MwSt. je Zeile korrekt. |  |
| MT-108 | Verkaufsrechnung steuerpflichtig | Verkaufsrechnung mit Sachkontozeile Erlöse 19 % (SKR03 8410, SKR04 4410) und eine mit 7 % (SKR03 8300 vorhanden, SKR04 4300). | Buchung gelingt; Umsatzsteuer 19 % bzw. 7 % auf den Paketkonten, Debitorenposten auf Sammelkonto. |  |
| MT-109 | FiBu-Buchblatt Aufwand und Ertrag | Allgemeines Buchblatt: Konto SKR03 4910 Porto bzw. SKR04 6800 gegen Bank; zweite Zeile Ertragskonto SKR03 8605 bzw. SKR04 4835 gegen Bank. | Beide Zeilen lassen sich erfassen und buchen (Direktbuchung); MwSt. folgt der Buchungsverknüpfung des Kontos. |  |
| MT-110 | MwSt. 7 % und 19 % | Einkauf Sachkonto 3108/5908 (7 %) und 3106/5906 (19 %); Verkauf Erlöse 7 % und 19 %. | Sätze 7 % und 19 % korrekt berechnet und auf die jeweiligen Vor-/Umsatzsteuerkonten gebucht; 0 %-Konto (z. B. 3109/5909) ohne Steuerposten. |  |
| MT-111 | Kreditorenzahlung, Ausgleich, Gutschrift | Gebuchte Einkaufsrechnung per Zahlungsbuchblatt bezahlen und ausgleichen; zu einer weiteren Rechnung eine Einkaufsgutschrift mit Sachkonto buchen. | Posten ausgeglichen; Gutschrift storniert Aufwand und Vorsteuer entsprechend. |  |
| MT-112 | Geschützte Konten | Direktbuchung versuchen auf Sammelkonto (SKR03 1400/1600, SKR04 1200/3300), Vorsteuerkonto (1576/1406), Bestandskonto (3980/1140), Anlagenkonto (z. B. 0200 bzw. SKR04 0400) und Sondersteuerkonto (z. B. SKR03 3120 bzw. SKR04 5920) in Buchblatt und Sachkontozeile. | Jeweils Fehlermeldung, Direktbuchung nicht zulässig; keine Buchung. |  |
| MT-113 | Einkaufsrechnung Artikel | Rechnung mit Artikel (WAREN 19 %) und Sachkonto 4930/6815 buchen. Jeweils mit SKR03 und SKR04. | Keine Matrix-/Gruppenfehler; Sachposten, MwSt.-Posten 19 % und Kreditorenposten korrekt. |  |
| MT-114 | Gemischt 7 %/19 % | Rechnung mit Zeilen 7 % und 19 % (z. B. 3300 und 3400). Jeweils mit SKR03 und SKR04. | Zwei MwSt.-Posten mit passenden Vorsteuerkonten. |  |
| MT-115 | Steuerfrei / nicht steuerbar | Zeile mit MwSt.-Produktgruppe FREI bzw. OHNE buchen (Kreditor INLAND). Jeweils mit SKR03 und SKR04. | Kein MwSt.-Betrag; Identifier BCSFFREI/BCSFNST. |  |
| MT-116 | Fracht/Verpackung/Dienstleistung | Zeilen mit Konten 3800/5800, 4710/6710, 4950/6825 buchen. Jeweils mit SKR03 und SKR04. | Alle buchbar ohne Zusatzeinrichtung. |  |
| MT-117 | Einkaufsgutschrift, Bestellung | Gutschrift und Bestellung mit Wareneingang und Rechnung. Jeweils mit SKR03 und SKR04. | Gegenbuchung auf Einkaufs-/Gutschriftskonto. |  |
| MT-118 | IG-Erwerb | Kreditor mit MwSt.-Geschäftsgruppe IGE0x, Produktgruppe INLAND0x buchen. Jeweils mit SKR03 und SKR04. | Reverse Charge 19 %: Vorsteuer 1574/1404 und Umsatzsteuer 1774/3804. |  |
| MT-119 | Reverse Charge § 13b | Kreditor mit Geschäftsgruppe 13B0x buchen. Jeweils mit SKR03 und SKR04. | Vorsteuer 1577/1407, Umsatzsteuer 1787/3837. |  |
| MT-120 | Verkauf | Verkaufsrechnung mit Artikel, Sachkonto, gemischt; Gutschrift; steuerfreie Lieferung (EU0x/FREI0x). Jeweils mit SKR03 und SKR04. | Erlös-, MwSt.- und Debitorenposten korrekt. |  |
| MT-121 | Zahlung mit Skonto | Kreditoren- und Debitorenzahlung mit Skonto und Ausgleich. Jeweils mit SKR03 und SKR04. | Skonto auf 3700/5700 bzw. 8700/4700. |  |
| MT-122 | Umbuchungen | Sachkonten- und Bankumbuchung im Buchblatt; Lagerbuchung/Lagerwertregulierung. Jeweils mit SKR03 und SKR04. | Buchbar; Matrixzeilen vorhanden. |  |
| MT-123 | Stabilität | Einrichtung wiederholen, in Bestandsmandant nachrüsten, Pakete klein/mittel/groß, Vorschau prüfen. Jeweils mit SKR03 und SKR04. | Keine Duplikate; Vorschau zeigt Zusammenfassung und Prüfung ohne Probleme. |  |
| MT-124 | Regression | Bestehende gebuchte Großhandels-/Drogerieläufe starten. Jeweils mit SKR03 und SKR04. | Unverändertes Verhalten. |  |

## SF-063 — Initiale Finanzeinrichtung 5.0.0 (nicht ausgeführt)

Je frischer Mandant SKR03 und SKR04, Paketgröße Klein/Mittel/Groß. Vorab: Initialisierung läuft ohne Abbruchfehler; Vorschau zeigt keine harten Befunde.

| ID | Prüfung | Erwartung |
| --- | --- | --- |
| MT-125 | Rollenkonten (4120, 4300, 4400, 5300, 5400, 6300, 6310, 6815; SKR03-Entsprechungen) | Geschäftsgruppe gesetzt; 6815 BUERO, 6310 RAUMKOSTEN, 6300 SONSTIGES |
| MT-126 | Einkauf: Bürobedarf, Beratung, Versicherung (steuerfrei), Bankgebühren, Porto, gemischt 7 %/19 %, Gutschrift, Bestellung | Beleg buchbar; Sach- und MwSt.-Posten korrekt (Versicherung ohne MwSt.) |
| MT-127 | Einkauf IG-Erwerb, Reverse Charge, Einfuhr-USt (Full VAT auf 1588/1433) | Steuer- und Vorsteuerposten korrekt |
| MT-128 | Verkauf: Ware 19 %/7 %, Dienstleistung, steuerfrei, Gutschrift, FRACHT/FREMDLEISTUNG | Erlöse, Gutschriftenkonto = Verkaufskonto |
| MT-129 | FiBu-Buchung, Umbuchung, Zahlung, Skonto, Rundung, Lagerbuchung | Reine FiBu-Konten nicht in Belegen wählbar; keine Fehler |
| MT-130 | Drogerie: Halsbonbons/Tiersnack/Kauknochen | ERM-Gruppen, 7 % im Beleg |
| MT-131 | Regression: bestehender 4.0.0-Mandant | Keine Abweichungsmeldung, keine Änderung |

## SF-064 — Unternehmensprojekte und nachträgliche Modulauswahl (nicht ausgeführt)

| ID | Prüfung | Erwartung |
| --- | --- | --- |
| MT-132 | Initialisierter Mandant: Erzeugungsart Bewegungsdaten, Einkauf und Verkauf abwählen, Projekte wählen, Größe Klein, Stufe gebuchte Belege | Lauf startet; 2 Projekte, keine neuen Belege |
| MT-133 | Gleiches mit Mittel und Groß, je Großhandel und Drogerie | 5 bzw. 8 branchenpassende Projekte |
| MT-134 | Projektkarte und Aufgaben prüfen | Verantwortliche Person gesetzt; 3 Phasen mit je 3 Teilaufgaben, Einrückung, Von-Bis-Summen, Termine aus Planungszeilen, Ressource je Teilaufgabe |
| MT-135 | Fortschritt in gebuchter Stufe | Projektposten Verbrauch vorhanden; Fertigstellungsgrad passt zum Status; abgeschlossene Projekte mit Enddatum |
| MT-136 | Stufe ungebuchte Belege bzw. fehlende Buchungsfreigabe | Projekte nur geplant, keine Posten |
| MT-137 | Optionale Module bei Bewegungsdaten ohne die nötigen Belege wählen | Verständliche Fehlermeldung vor dem Start; mit Belegen und Folgeprozessstufe startet der Lauf |
| MT-138 | Erstinitialisierung mit Modul Projekte; Wiederaufnahme nach Pause; Dashboard | Projekte nach Stammdaten, keine Duplikate, Fortschritt und Drilldown korrekt |
| MT-139 | Startvorlagen „nur Unternehmensprojekte“; Oberfläche DE/EN | Vorlagen nutzbar (Fortschritt nur mit gesetzter Verkaufs- und Einkaufsbuchungsfreigabe); keine fehlenden Übersetzungen |

## SF-065 — Projektlebenszyklus (nicht ausgeführt)

| ID | Prüfung | Erwartung |
| --- | --- | --- |
| MT-140 | Paket Groß, gebucht, je SKR03 und SKR04 | 8 Projekte mit unterschiedlichen Szenarien; Lauf ohne Fehler; Skips mit Ursache nachvollziehen |
| MT-141 | Projektkarte und Planungszeilen | Kundenprojekte mit plausiblen Budgetkosten und Vertragserlösen; internes Projekt ohne Erlös; Termine im Projektzeitraum |
| MT-142 | Ressourcenkapazität und Verfügbarkeit | Kapazität je Werktag; freie, normale und überlastete Wochen aus Planungszeilen erkennbar |
| MT-143 | Abgeschlossene Projekte | Eines mit positiver, eines mit negativer Marge aus Projektposten; voll fakturiert |
| MT-144 | Kritisches Projekt | Ist-Kosten über Budget für die erledigten Pakete, Enddatum überschritten, offene verspätete Bestellung, teilfakturiert |
| MT-145 | Projekteinkauf | Offene, teil- und vollgelieferte Bestellungen mit Projekt und Aufgabe; keine doppelten Planungszeilen oder Verbräuche |
| MT-146 | Ungebuchte Stufe bzw. Stufe ohne Belege | Ungebucht: Bestellungen und Rechnungsentwurf, keine Posten. Ohne Belege: nur Planung und Kapazität |
| MT-147 | Zweiter Lauf im selben Mandanten | Neue Projekte, keine doppelten Kapazitätstage |
| MT-148 | Klein und Mittel, Drogerie und Großhandel; Assistent DE/EN | 2 bzw. 5 vollständige Projekte; Prüftexte übersetzt |
| MT-149 | Fehlerkorrektur Modulliste: Erzeugungsart Bewegungsdaten wählen, Weiter/Zurück, Projekte an- und abwählen, Start (Großhandel und Drogerie) | Keine Meldung „Datensatz existiert bereits in Szenariomodul“; Modulauswahl bleibt erhalten |

## SF-066 — Branchenpaket Beratung (nicht ausgeführt)

| ID | Prüfung | Erwartung |
| --- | --- | --- |
| MT-150 | Assistent: Branche „Beratung“ wählen (DE und EN), Größe Klein, Stufe Stammdaten | Modulliste zeigt Verkauf, Einkauf, Lager, Finanzen, Projekte als Pflicht; Zusammenfassung nennt 15 Debitoren, 4 Kreditoren, 24 Artikel und 2 Projekte; Start erzeugt Debitoren (nur Firmen), Kreditoren, Projekte |
| MT-151 | Artikelliste des Laufs | 24 Artikel vom Typ Dienstleistung, Einheit Stunde, Kategorie unter „Beratungsleistungen“, Attribute Leistungsart/Fachgebiet/Erfahrungsstufe, Lieferantenreferenz vorhanden; keine Lagerhaltungsdaten, Varianten oder Lagerbuchungsgruppe |
| MT-152 | Stufe ungebuchte Belege, Größe Klein | 8 Angebote, 3 Rahmenaufträge, 6 Aufträge, 4 Rechnungen jeweils ungebucht, 1–3 Positionen mit Stundenmengen 4–40; keine Einkaufsbestellungen; Projekte mit Rechnungsentwurf |
| MT-153 | Stufe gebuchte Belege (Freigabe durch die Wahl), SKR03 und SKR04 | Verkaufsbelege weiter ungebucht; Projektstunden und Projektrechnungen gebucht; Projektposten und Debitorenposten stimmen; Lauf ohne Fehler |
| MT-154 | Stufe Zahlungen und Ausgleich | Start wird mit verständlicher Meldung abgelehnt, nichts geplant |
| MT-155 | Größen Mittel und Groß | 80/400 Debitoren, 12/30 Kreditoren, 72/216 Artikel, 5/8 Projekte; kein Fehler zur Katalogkapazität |
| MT-156 | Startvorlagen laden (DE/EN), Beratungsvorlagen öffnen und starten | Vier Vorlagen mit übersetzten Namen; eigene Namen bleiben; Freigaben nicht gesetzt; Projekt-Vorlage auf vorhandenen Stammdaten erzeugt nur Projekte mit Beratungsdefinitionen |
| MT-157 | Regression: Großhandel und Drogerie je klein (Stammdaten, ungebucht, gebucht) | Unverändertes Verhalten: Lagerartikel, Wareneingänge, Verkaufsbuchung, Retouren (Drogerie) |
| MT-158 | Dashboard und Wiederaufnahme | Branche „Beratung“ angezeigt; Artikel/Debitoren/Kreditoren/Projekte als Ergebnisse mit Drilldown; Pause/Wiederaufnahme ohne Duplikate |

## SF-067 — Branchenpaket Bau (nicht ausgeführt)

Voraussetzung: Sandbox, SKR03 oder SKR04 angewendet, App 1.0.14.0. Alle Fälle sind lokal nicht ausgeführt.

| ID | Fall | Erwartung |
| --- | --- | --- |
| MT-160 | Assistent: Branche „Bau“, klein, Stammdaten | 15 Debitoren, 6 Kreditoren, 24 Baustoffe (Lagerartikel, 19 % MwSt.), 2 Projekte; Projekte als Pflichtmodul; Zusammenfassung nennt Bau |
| MT-161 | Katalog: Kategorien und Attribute | Wurzelkategorie Baustoffe mit sechs Gruppen; Marke, Ausführung, Gebinde je Artikel; Namen DE/EN; keine doppelten Beschreibungen |
| MT-162 | Ungebuchte Belege | 12 Bestellungen, 6 Angebote, 3 Rahmenaufträge, 10 Aufträge, 4 Rechnungen; Mengen in Fünferschritten (5–50); Projekte geplant |
| MT-163 | Gebuchte Stufe nach Freigabe | Wareneingänge vor Verkäufen (60/20/20, 50/25/25, 67/33); Projektmaterial und Projektrechnungen über Standardbuchung; keine Duplikate nach Wiederaufnahme |
| MT-164 | Zahlungsstufe | Zahlungen und Ausgleich für gebuchte Rechnungen (wie Großhandel); nicht gesperrt |
| MT-165 | Größen Mittel und Groß | 80/400 Debitoren, 24/48 Kreditoren, 72/144 Artikel; keine Kapazitätsfehler |
| MT-166 | Startvorlagen laden (DE/EN) und starten | Fünf Vorlagen, Namen übersetzt, eigene Namen bleiben, keine Freigaben |
| MT-167 | Regression Großhandel, Drogerie, Beratung je klein | Unverändertes Verhalten |
| MT-168 | Dashboard | Branche „Bau“; Artikel, Debitoren, Kreditoren, Belege, Projekte mit Drilldown |

## SF-068 — Branchenpaket Service und Wartung (nicht ausgeführt)

Voraussetzung: Sandbox, SKR03 oder SKR04 angewendet, App 1.0.15.0. Alle Fälle sind lokal nicht ausgeführt.

| ID | Fall | Erwartung |
| --- | --- | --- |
| MT-170 | Assistent: Branche „Service“, klein, Stammdaten | 20 Debitoren, 4 Kreditoren, 24 Ersatzteile (Lagerartikel, 19 % MwSt.), 2 Projekte; Projekte als Pflichtmodul; Zusammenfassung nennt Service und Wartung |
| MT-171 | Katalog: Kategorien und Attribute | Wurzelkategorie Ersatzteile mit vier Gruppen; Marke, Ausführung, Gebinde; Namen DE/EN; keine doppelten Beschreibungen |
| MT-172 | Ungebuchte Belege | 10 Bestellungen, 6 Angebote, 3 Rahmenaufträge, 10 Aufträge, 6 Rechnungen; Mengen 1–8; Projekte geplant |
| MT-173 | Gebuchte Stufe nach Freigabe | Wareneingänge vor Verkäufen; Projektmaterial und -rechnungen über Standardbuchung; keine Duplikate nach Wiederaufnahme |
| MT-174 | Zahlungsstufe | Zahlungen und Ausgleich für gebuchte Rechnungen |
| MT-175 | Größen Mittel und Groß | 100/500 Debitoren, 12/24 Kreditoren, 72/144 Artikel; keine Kapazitätsfehler |
| MT-176 | Startvorlagen laden (DE/EN) und starten | Fünf Vorlagen, Namen übersetzt, eigene Namen bleiben, keine Freigaben |
| MT-177 | Regression Großhandel, Drogerie, Beratung, Bau je klein | Unverändertes Verhalten |
| MT-178 | Dashboard | Branche „Service und Wartung“; Artikel, Debitoren, Kreditoren, Belege, Projekte mit Drilldown |

**Nicht ausgeführt:** AL-Tests (keine neuen Testobjekte verlangt), Sandbox-Lauf, Berechtigungsprüfung, Standardbuchung, Lasttest.

## SF-069 — Branchenpaket Distribution und Logistik (nicht ausgeführt)

Voraussetzung: Sandbox, SKR03 oder SKR04 angewendet, App 1.0.16.0. Alle Fälle sind lokal nicht ausgeführt.

| ID | Fall | Erwartung |
| --- | --- | --- |
| MT-180 | Assistent: Branche „Distribution“, klein, Stammdaten | 25 Debitoren, 4 Kreditoren, 24 Logistikartikel (Lagerartikel, 19 % MwSt.); Lagerverwaltung als Pflichtmodul; Zusammenfassung nennt Distribution und Logistik |
| MT-181 | Katalog: Kategorien und Attribute | Wurzelkategorie Logistikbedarf mit vier Gruppen; Marke, Ausführung, Gebinde; Namen DE/EN |
| MT-182 | Ungebuchte Belege | 12 Bestellungen, 4 Angebote, 3 Rahmenaufträge, 12 Aufträge, 5 Rechnungen; Mengen 10–100; keine übersprungenen Einheiten |
| MT-183 | Gebuchte Stufe nach Freigabe | Wareneingänge vor Verkäufen; Standardbuchung; keine Duplikate nach Wiederaufnahme |
| MT-184 | Zahlungsstufe | Zahlungen und Ausgleich für gebuchte Rechnungen |
| MT-185 | Größen Mittel und Groß | 120/600 Debitoren, 12/24 Kreditoren, 72/144 Artikel; keine übersprungenen Bestellungen |
| MT-186 | Startvorlagen laden (DE/EN) und starten | Vier Vorlagen, Namen übersetzt, eigene Namen bleiben, keine Freigaben |
| MT-187 | Regression Großhandel, Drogerie, Beratung, Bau, Service je klein | Unverändertes Verhalten |
| MT-188 | Dashboard und Lagerverwaltung | Branche „Distribution und Logistik“; Lagerorte und Umlagerungsposten vorhanden, Drilldowns |

**Nicht ausgeführt:** AL-Tests (keine neuen Testobjekte verlangt), Sandbox-Lauf, Berechtigungsprüfung, Standardbuchung, Lasttest.

## SF-069A — Gemischte Verkaufsbelege Bau und Service (nicht ausgeführt)

Voraussetzung: Sandbox, SKR03 oder SKR04 angewendet, App 1.0.17.0. Alle Fälle sind lokal nicht ausgeführt.

| ID | Fall | Erwartung |
| --- | --- | --- |
| MT-190 | Assistent: Service, klein, bis ungebuchte Belege | 28 Artikel (24 Ersatzteile + 4 Leistungen vom Typ Dienstleistung); jeder Verkaufsbeleg hat als letzte Zeile eine Leistungsposition (Menge 2/4/6); keine übersprungenen Einheiten |
| MT-191 | Assistent: Bau, klein, bis ungebuchte Belege | 28 Artikel (24 Baustoffe + 4 Leistungen); Belege mit Material und einer Leistung |
| MT-192 | Gebuchte Stufe Service nach Freigabe | Wareneingänge vor Verkäufen; gebuchte Rechnungen und Lieferungen mit Leistungszeile; Artikelposten nur für Lagerzeilen; keine Duplikate nach Wiederaufnahme |
| MT-193 | Gebuchte Stufe Bau nach Freigabe | wie MT-192 mit Baumaterial |
| MT-194 | Teilgebuchter Auftrag | halbe Menge je Zeile geliefert und fakturiert, auch für die Leistungszeile |
| MT-195 | Zahlungsstufe Service und Bau | Zahlungen und Ausgleich für Rechnungen mit Leistungszeile |
| MT-196 | Größen Mittel und Groß | 76/148 Artikel, Lieferantenzahl teilt die Lagerzahl, keine übersprungenen Bestellungen, keine Kapazitätsfehler |
| MT-197 | Startvorlagen und Regression | Bei Version-4-Startvorlagen erscheint die Vorlage „gemischte Belege, gebucht“; Namen DE/EN; Beratung, Großhandel, Drogerie, Distribution unverändert; gespeicherte Version-4-Läufe unverändert |

**Nicht ausgeführt:** AL-Tests (keine neuen Testobjekte verlangt), Sandbox-Lauf, Berechtigungsprüfung, Standardbuchung, Lasttest.

## SF-070 — Branchenpaket Fertigung (nicht ausgeführt)

Voraussetzung: Sandbox mit Premium-Fertigungsobjekten, SKR03 oder SKR04 angewendet, App 1.0.18.0. Alle Fälle sind lokal nicht ausgeführt.

| ID | Fall | Erwartung |
| --- | --- | --- |
| MT-200 | Assistent: Branche „Fertigung“, klein, Stammdaten | 20 Debitoren, 6 Kreditoren, 24 Rohstoffe/Zukaufteile (Lagerartikel, 19 % MwSt.); Fertigung als Pflichtmodul; Zusammenfassung nennt Fertigung |
| MT-201 | Katalog: Kategorien und Attribute | Wurzelkategorie Rohstoffe und Zukaufteile mit vier Gruppen; Marke, Ausführung, Gebinde; Namen DE/EN |
| MT-202 | Ungebuchte Belege | 12 Bestellungen, 6 Angebote, 3 Rahmenaufträge, 10 Aufträge, 5 Rechnungen; Mengen 5–50; keine übersprungenen Einheiten |
| MT-203 | Gebuchte Stufe nach Freigabe | Wareneingänge vor Verkäufen; Standardbuchung; keine Duplikate nach Wiederaufnahme |
| MT-204 | Zahlungsstufe mit Fertigung | Zahlungen und Ausgleich; zusätzlich Fertigungsstücklisten, Fertigungsartikel und Fertigungsaufträge für etwa ein Drittel der gebuchten Einkaufsrechnungen (freigegeben oder beendet mit Verbrauch und Output) |
| MT-205 | Größen Mittel und Groß | 100/500 Debitoren, 24/48 Kreditoren, 72/144 Artikel; keine übersprungenen Bestellungen |
| MT-206 | Startvorlagen laden (DE/EN) und starten | Vier Vorlagen, Namen übersetzt, eigene Namen bleiben, keine Freigaben |
| MT-207 | Regression Großhandel, Drogerie, Beratung, Bau, Service, Distribution je klein; optionales Modul Fertigung im Großhandel | Unverändertes Verhalten, 12 % Fertigungsanteil im Großhandel |
| MT-208 | Dashboard und Lizenz | Branche „Fertigung“; Modul Fertigung mit Ergebnissen und Drilldown; ohne Premium-Berechtigung klare Abbruchmeldung vor dem Schreiben |

**Nicht ausgeführt:** AL-Tests (keine neuen Testobjekte verlangt), Sandbox-Lauf, Berechtigungsprüfung, Standardbuchung, Fertigungsstatuswechsel, Lasttest.

## SF-071 — Dashboard: Module sichtbar (nicht ausgeführt)

| ID | Fall | Erwartung |
| --- | --- | --- |
| MT-210 | Distribution klein bis Stufe 3 | Kachel Lagerverwaltung mit Entitäten (registrierte Einlagerungen) und 0 Datensätzen, Status „Wartet“; Lagerorte/Umlagerungen in der Lagerkachel mit Drilldown |
| MT-211 | Fertigung klein bis Stufe 4 | Kachel Fertigung mit Stücklisten, Fertigungsaufträgen, Fertigungsartikeln, Verbrauch, Output; Drilldown öffnet die Standardseiten |
| MT-212 | Service/Bau/Beratung und Großhandel mit optionalem CRM/Service | Kacheln Projekte bzw. gewählte optionale Module mit ihren Entitäten; Module ohne Auswahl erscheinen nicht |
