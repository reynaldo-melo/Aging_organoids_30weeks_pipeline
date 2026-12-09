# Single-cell proteomics of 30-week human brain organoids: analysis pipeline

Code and input data for the single-cell proteomics analysis of 30-week WT83 human brain organoids
(cellenONE isolation, Orbitrap Astral DIA, DIA-NN 2.2.0; analysis in R with `scp`, `scplainer`, `scran`,
`slingshot` and `UCell`). The manuscript has been submitted; the citation will be added on publication.

**Author:** Reynaldo M. Melo (Scripps Research)

---

## Contents

| Path | Description |
|------|-------------|
| `Aging_organoids_30weeks_restructured_117.Rmd` | **The analysis reported in the paper.** The 131 cells that pass the standard QC are filtered by the nucleus gate to 117 cells, which are then clustered, annotated and ordered along a trajectory (Sessions 0-12). Session 13 writes the content of Supplementary Tables S2 and S3. |
| `Aging_organoids_30weeks_restructured.Rmd` | The same pipeline on the 131 cells after the standard QC. **Run it first:** the 117-cell notebook takes from it the missing-value module M5 (Session 5) and the cluster numbering (Session 7). |
| `run_pipeline.R` | Staged runner: runs each `# Session` of a notebook in order, saves a checkpoint after every session and can resume. |
| `data/` | Input data: DIA-NN reports of the single-cell and blank runs, the sample annotation and the Human Protein Atlas subcellular locations (see [`data/README.md`](data/README.md)). |
| `PACKAGES.md` | R, Bioconductor and package versions used for the paper. |

---

## Requirements

- **R 4.5.2** with **Bioconductor 3.22**. The package versions are listed in [`PACKAGES.md`](PACKAGES.md).
- Tested on Windows 11 with 32 GB of RAM. A full run needs about 12 GB of free disk space for the
  checkpoints and results.
- Internet access for the KEGG and WikiPathways enrichment of Session 9.

---

## How to run

From the repository folder:

```bash
Rscript run_pipeline.R all          # both notebooks from scratch: 131-cell, then 117-cell
```

A run from scratch takes about 4-5 hours, most of it in the two `scplainer` model fits (Sessions 6 and 9 of
each notebook). Each session's state is saved to `_ckpt_131/` or `_ckpt_117/`, so an interrupted run can be
resumed:

```bash
Rscript run_pipeline.R 131 auto     # resume the 131-cell notebook after its last checkpoint
Rscript run_pipeline.R 117 auto     # resume the 117-cell notebook
Rscript run_pipeline.R 117 12 12    # re-run one session (here Session 10, the trajectory)
```

`Rscript run_pipeline.R list` prints the session index of each notebook. The scplainer model fits followed by
APCA or the differential analysis can fragment the R heap and crash a long process. The `all` mode therefore
runs Sessions 6 and 9 in their own R process and retries a failed step once from the last checkpoint. The fitted
models are cached in `results_*/Objects/` (`sce_S6_postfit.rds`, `sce_S9_postfit.rds`), so a retry does not
refit them. Later runs also reuse these files: delete them, or the whole `results_*` folder, to refit.

The notebooks can also be knitted to HTML once a run has finished. Knitting reuses the cached model fits:

```r
rmarkdown::render("Aging_organoids_30weeks_restructured_117.Rmd")
```

On the first run, Session 1 converts each `data/diann/*/report.parquet` into the TSV export
`report_arrow/part-0.tsv` that the notebooks read (`arrow::write_tsv_dataset`). This export is byte-identical
to the files used for the paper.

---

## Output

| Folder | Content |
|--------|---------|
| `results_117/` | Results of the paper (117 cells): `Figures/` (300-dpi PNG and vector PDF), `Tables/` (CSV) and `Objects/` (RDS). |
| `results_117/Tables/Table_S2_*.csv`, `Table_S3_*.csv` | Content of Supplementary Tables S2 and S3, one file per sheet; Session 13 of the notebook defines the columns. |
| `results_131/` | Results of the 131-cell notebook, in the same layout. |

The figures of the paper were assembled from these outputs by layout scripts that are not part of this
repository.

---

## Notes on reproducibility

- Random steps use fixed seeds: Louvain clustering, UMAP and t-SNE, the cluster sweeps and the trajectory
  robustness scans.
- The KEGG and WikiPathways enrichment of Session 9 is fetched from the web at run time, so those results
  follow the current database release. The GO analyses use the installed `org.Hs.eg.db` and `GO.db`.
- Appendix A (an imputed-matrix branch and SingleR reference annotation) is not part of the paper and is skipped
  by default; run it with `Rscript run_pipeline.R 117 auto appendix` after a full run. It downloads reference
  datasets.
- The CORUM complex analysis of Section 3.4c is optional and not distributed. To include it, place
  `corum_humanComplexes.txt` in `data/corum/`.

---

## Data availability

The raw mass spectrometry files and the DIA-NN search are deposited in MassIVE under **MSV000100594**.

---

## License

The code is released under the [MIT License](LICENSE). The data in `data/` are described in
[`data/README.md`](data/README.md); the Human Protein Atlas file is redistributed under CC BY-SA 3.0.
