# DATEV-Kontenrahmen → Ressourcendatei (SF-061)

Erzeugt `Resources/Charts/SKR03.csv` und `SKR04.csv` aus den offiziellen, kostenlosen DATEV-PDFs (Art.-Nr. 11174/11175). macOS mit Swift (PDFKit) und Python 3, keine weiteren Pakete. **Die PDFs gehören nicht ins Repository; die erzeugten Daten sind nur für den privaten, nicht kommerziellen Testeinsatz gedacht** (DATEV: „Nachdruck auch auszugsweise nicht gestattet“).

```bash
swift extract_lines.swift SKR03.pdf > SKR03g.txt   # Zeilenfragmente je Spaltenblock
swift extract_text.swift  SKR03.pdf > SKR03.txt    # Volltext (Bereichsfunktionen KU/V/M)
python3 build_chart_data.py SKR03 SKR03g.txt SKR03.txt ../../Resources/Charts/SKR03.csv
```

Dasselbe für SKR04. Das Skript meldet Zeilen, direkt bebuchbare Konten, Sperrgründe und Verknüpfungen. Vor dem Einchecken Stichproben gegen das PDF prüfen. Zuordnungsregeln: `docs/DATEV_CHART.md`.
