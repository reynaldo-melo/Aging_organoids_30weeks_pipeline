# Single-cell proteomics of 30-week human brain organoids: analysis pipeline

Code and input data for the single-cell proteomics analysis of 30-week WT83 human brain organoids
(cellenONE isolation, Orbitrap Astral DIA, DIA-NN 2.2.0; analysis in R with `scp`, `scplainer`, `scran`,
`slingshot` and `UCell`). The manuscript has been submitted; the citation will be added on publication.

**Author:** Reynaldo M. Melo (Scripps Research)

---

## Contents

| Path | Description |
|------|-------------|
| `Aging_organoids_30weeks_pipeline.Rmd` | **The analysis of the paper**, as one notebook. Sessions 1-5: import, QC and the nucleus-content index, then the 131 cells that pass the standard QC (Figures 1E, 2, S1, S2), whose missing-value analysis reveals 14 nucleus-free particles. These are removed (Section 5.6), and Sessions 6-10 analyse the 117 remaining cells: compositional model, clustering and cluster labels, cell identity, markers and trajectory (Figures 3-6, S3-S6). Session 11 writes the content of Supplementary Tables S2 and S3. |
| `run_pipeline.R` | Staged runner: runs each `# Session` of the notebook in order, saves a checkpoint after every session and can resume. |
| `data/` | Input data: DIA-NN reports of the single-cell and blank runs, the sample annotation and the Human Protein Atlas subcellular locations (see [`data/README.md`](data/README.md)). |
| `PACKAGES.md` | R, Bioconductor and package versions used for the paper. |

---

## Requirements

- **R 4.5.2** with **Bioconductor 3.22**. The package versions are listed in [`PACKAGES.md`](PACKAGES.md).
- Tested on Windows 11 with 32 GB of RAM (a run peaks at about 12 GB). A full run needs about 6 GB of free disk
  space: 1 GB for the results and up to 5 GB for the checkpoints, which can be deleted once the run is complete.
- Internet access for the KEGG and WikiPathways enrichment of Session 9.

---

## How to run

From the repository folder:

```bash
Rscript run_pipeline.R              # the whole analysis from scratch
```

A run from scratch takes about 2 hours, most of it in the permutation tests of Session 5 and the `scplainer` model
fit and APCA of Session 6. Each session's state is saved to `_ckpt/`, so an interrupted run can be resumed:

```bash
Rscript run_pipeline.R auto         # resume after the last checkpoint
Rscript run_pipeline.R 12 12        # re-run one session (here Session 10, the trajectory)
```

`Rscript run_pipeline.R list` prints the session index. The scplainer model fit followed by APCA can fragment
the R heap and crash a long process, so the runner runs Session 6 in its own R process and retries a failed step
once from the last checkpoint. The fitted model is cached in `results/Objects/` (`sce_minimal.rds`,
`sce_S6_postfit.rds`), so a retry does not refit it. Later runs also reuse these files: delete them, or the
whole `results` folder, to refit.

The notebook can also be knitted to HTML once a run has finished. Knitting reuses the cached model fit:

```r
rmarkdown::render("Aging_organoids_30weeks_pipeline.Rmd")
```

On the first run, Session 1 converts each `data/diann/*/report.parquet` into the TSV export
`report_arrow/part-0.tsv` that the notebook reads (`arrow::write_tsv_dataset`). This export is byte-identical
to the files used for the paper.

---

## Output

| Folder | Content |
|--------|---------|
| `results/` | `Figures/` (300-dpi PNG and vector PDF), `Tables/` (CSV) and `Objects/` (RDS). Files of Sessions 3-5 describe the 131 QC-passed cells (and every dispensed event for the nucleus index); files of Sessions 6-11 describe the 117 cells. |
| `results/Tables/Table_S2_*.csv`, `Table_S3_*.csv` | Content of Supplementary Tables S2 and S3, one file per sheet; Session 11 of the notebook defines the columns. |

The figures of the paper were assembled from these outputs by layout scripts that are not part of this
repository.

---

## Notes on reproducibility

- Random steps use fixed seeds: Louvain clustering, UMAP, the cluster sweeps, the permutation tests and the
  trajectory robustness scans.
- The four cluster labels are assigned from the content of the clusters (Section 7.3): the Louvain community
  that holds both the astroglial and the cycling programme is split two ways by Ward, and the groups are named
  astroglia (1), neurons (2), cycling (3) and splicing (4). The paper calls them 3.2, 2, 3.1 and 1.
- The KEGG and WikiPathways enrichment of Session 9 is fetched from the web at run time, so those results
  follow the current database release. The GO analyses use the installed `org.Hs.eg.db` and `GO.db`.

---

## Data availability

The raw mass spectrometry files and the DIA-NN search are deposited in MassIVE under **MSV000100594**.

---

## License

The code is released under the [MIT License](LICENSE). The data in `data/` are described in
[`data/README.md`](data/README.md); the Human Protein Atlas file is redistributed under CC BY-SA 3.0.
