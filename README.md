# Aging organoids 30 weeks: single-cell proteomics pipeline

Analysis code and input data for the single-cell proteomics of 30-week human brain organoids.

## Requirements

R 4.5.2 and Bioconductor 3.22:

```r
install.packages("BiocManager")
BiocManager::install(version = "3.22")
BiocManager::install(c(
  "scp", "QFeatures", "SingleCellExperiment", "scater", "scran", "scuttle", "bluster",
  "slingshot", "TrajectoryUtils", "UCell", "clusterProfiler", "enrichplot", "AnnotationDbi",
  "org.Hs.eg.db", "GO.db", "ComplexHeatmap", "impute", "arrow", "tidyverse", "circlize",
  "ggrepel", "igraph", "mclust", "patchwork", "RColorBrewer", "viridis", "uwot", "rmarkdown"))
```

A full run takes about 2 hours, 12 GB of RAM and 6 GB of disk. The KEGG and WikiPathways enrichment needs
internet access.

## Run

```bash
Rscript run_pipeline.R            # full run
Rscript run_pipeline.R auto       # resume after the last checkpoint
Rscript run_pipeline.R list       # list the sessions
Rscript run_pipeline.R 12 12      # run one session
```

Results are written to `results/` (`Figures/`, `Tables/`, `Objects/`). The checkpoints in `_ckpt/` can be
deleted after the run.

## Data

- `data/diann/`: DIA-NN 2.2.0 reports of the 293 single-cell runs and 6 blanks. Raw files: MassIVE MSV000100594.
- `data/sampleAnnotation.csv`: run and cellenONE isolation metadata.
- `data/hpa/subcellular_location.tsv`: Human Protein Atlas subcellular locations (CC BY-SA 3.0).

## License

MIT
