# Input data

| File | Content | Source |
|------|---------|--------|
| `diann/single_cells/report.parquet` | DIA-NN 2.2.0 main report (precursor level, 71 columns) of the 293 single-cell runs, searched against the spectral library built from the 30-cell pools | This study. Raw files: MassIVE MSV000100594 |
| `diann/blanks/report.parquet` | DIA-NN 2.2.0 main report of the 6 reagent blanks (no cell dispensed) | This study |
| `sampleAnnotation.csv` | One row per run (293 single cells and 6 blanks): plate well, injection order, raw-file time stamp and the cellenONE isolation record of the dispensed cell (position, diameter, elongation, circularity, transmitted-light intensity, print time) | This study (see Table S1 of the paper) |
| `hpa/subcellular_location.tsv` | Human Protein Atlas subcellular locations (immunofluorescence), used for the localization of the missing-value module M5 (Section 5.4) | Human Protein Atlas, file `subcellular_location.tsv.zip` from https://www.proteinatlas.org/about/download (archive dated 2025-11-06, downloaded 2026-11-06); CC BY-SA 3.0 |

On the first run, Session 1 of the notebook writes `diann/*/report_arrow/part-0.tsv`, the TSV export of each
report that the notebook reads (`arrow::write_tsv_dataset`). These exports are not tracked by git.
