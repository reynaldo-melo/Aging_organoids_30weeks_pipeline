# Software versions

The results of the paper were produced with **R 4.5.2** (2025-10-31, Windows) and **Bioconductor 3.22**.
DIA-NN 2.2.0 was used for the database search; its reports are provided in `data/diann/`.

Install the packages with:

```r
install.packages("BiocManager")
BiocManager::install(version = "3.22")
BiocManager::install(c(
  "scp", "QFeatures", "SingleCellExperiment", "scater", "scran", "scuttle", "bluster", "slingshot",
  "TrajectoryUtils", "UCell", "AUCell", "SingleR", "celldex", "clusterProfiler", "enrichplot", "GSEABase",
  "AnnotationDbi", "org.Hs.eg.db", "GO.db", "ComplexHeatmap", "impute",
  "arrow", "tidyverse", "circlize", "ggrepel", "igraph", "mclust", "patchwork", "pheatmap",
  "RColorBrewer", "viridis", "uwot", "Rtsne", "rmarkdown"))
## only for Appendix A (not part of the paper):
BiocManager::install(c("scRNAseq", "zellkonverter"))
```

`scplainer` is part of the `scp` package.

## Versions used

### Bioconductor

| Package | Version |
|---------|---------|
| AnnotationDbi | 1.72.0 |
| AUCell | 1.32.0 |
| bluster | 1.20.0 |
| celldex | 1.20.0 |
| clusterProfiler | 4.18.4 |
| ComplexHeatmap | 2.26.1 |
| enrichplot | 1.30.5 |
| GO.db | 3.22.0 |
| GSEABase | 1.72.0 |
| impute | 1.84.0 |
| org.Hs.eg.db | 3.22.0 |
| QFeatures | 1.20.0 |
| scater | 1.38.0 |
| scp | 1.20.0 |
| scran | 1.38.1 |
| scuttle | 1.20.0 |
| SingleCellExperiment | 1.32.0 |
| SingleR | 2.12.0 |
| slingshot | 2.18.0 |
| TrajectoryUtils | 1.18.0 |
| UCell | 2.14.0 |
| scRNAseq (Appendix A only) | 2.24.0 |
| zellkonverter (Appendix A only) | 1.20.1 |

### CRAN

| Package | Version |
|---------|---------|
| arrow | 23.0.1.2 |
| BiocManager | 1.30.27 |
| circlize | 0.4.18 |
| dplyr | 1.1.4 |
| ggplot2 | 4.0.0 |
| ggrepel | 0.9.6 |
| igraph | 2.2.1 |
| knitr | 1.50 |
| MASS | 7.3.65 |
| mclust | 6.1.2 |
| mgcv | 1.9.4 |
| patchwork | 1.3.2 |
| pheatmap | 1.0.13 |
| RColorBrewer | 1.1.3 |
| readr | 2.1.5 |
| rmarkdown | 2.30 |
| Rtsne | 0.17 |
| scales | 1.4.0 |
| stringr | 1.6.0 |
| tibble | 3.3.0 |
| tidyr | 1.3.1 |
| tidyverse | 2.0.0 |
| uwot | 0.2.4 |
| viridis | 0.6.5 |
