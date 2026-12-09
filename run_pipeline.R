## run_pipeline.R -- staged runner for the two analysis notebooks of this repository
## ============================================================================================================
##   131  Aging_organoids_30weeks_restructured.Rmd      131 cells after the standard QC (run first: the 117-cell
##                                                     notebook reads its missing-value module M5 and cluster numbering)
##   117  Aging_organoids_30weeks_restructured_117.Rmd  117 cells after the nucleus gate: the results of the paper
##
## Usage (from any folder; the runner works in the folder that contains it):
##   Rscript run_pipeline.R all                                 both notebooks from scratch, 131 then 117
##   Rscript run_pipeline.R 131|117 [START|auto] [STOP] [appendix]
##        START     1-based session index to start at (default 1); "auto" = resume after the last checkpoint
##        STOP      session index to stop after (default: the last session before the appendix)
##        appendix  also run Appendix A (downloads reference datasets; failures there are tolerated)
##
## The code chunks of the Rmd are grouped by their top-level "# Session" header and run in order inside a
## dedicated environment; that environment is saved to _ckpt_<131|117>/after_NN.RData after every session, so
## a run can be resumed (`Rscript run_pipeline.R 117 auto`). On resume the checkpoint is loaded first and the
## preamble and Session 0 are re-run, because a checkpoint does not keep the attached packages.
##
## The scplainer model fits (Sessions 6 and 9) followed by APCA / differential analysis can fragment the R heap and
## crash a long process. "all" therefore runs each heavy session in its own R process and, if a step fails, retries
## it once in a fresh process from the last checkpoint (the fitted models are cached in results_*/Objects/).
## ============================================================================================================

self <- normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))
setwd(dirname(self))
RMDS  <- c("131" = "Aging_organoids_30weeks_restructured.Rmd", "117" = "Aging_organoids_30weeks_restructured_117.Rmd")
args  <- commandArgs(trailingOnly = TRUE)
if (!length(args) || !args[[1]] %in% c("all", "list", names(RMDS)))
  stop("usage: Rscript run_pipeline.R all | list | 131 [START|auto] [STOP] [appendix] | 117 [START|auto] [STOP] [appendix]")

is_appendix <- function(h) grepl("^Appendix", h)
ckdir       <- function(p) paste0("_ckpt_", p)
latest_ckpt <- function(dir) {
  fs <- list.files(dir, pattern = "^after_\\d+\\.RData$")
  if (!length(fs)) return(0L)
  max(as.integer(sub("^after_(\\d+)\\.RData$", "\\1", fs)))
}

## ---- parse an Rmd into (header, code) chunks in document order ------------------------------------------------
parse_rmd <- function(rmd) {
  lines <- readLines(rmd, warn = FALSE, encoding = "UTF-8")
  chunks <- list(); cur_hdr <- "(preamble)"; i <- 1L; n <- length(lines)
  while (i <= n) {
    ln <- lines[[i]]
    if (grepl("^#\\s+", ln)) {                       # top-level markdown header
      cur_hdr <- sub("^#\\s+", "", ln)
    } else if (grepl("^```\\{r", ln)) {              # code chunk
      j <- i + 1L
      while (j <= n && !grepl("^```\\s*$", lines[[j]])) j <- j + 1L
      code <- if (j - 1L >= i + 1L) lines[(i + 1L):(j - 1L)] else character(0)
      if (!grepl("eval\\s*=\\s*FALSE", ln)) chunks[[length(chunks) + 1L]] <- list(hdr = cur_hdr, code = code)
      i <- j
    }
    i <- i + 1L
  }
  hdrs <- vapply(chunks, function(c) c$hdr, character(1))
  list(chunks = chunks, hdrs = hdrs, sess_order = unique(hdrs))
}

## ============================================================================================================
## "list": the session index of each notebook (the START / STOP arguments)
## ============================================================================================================
if (identical(args[[1]], "list")) {
  for (p in names(RMDS)) {
    so <- parse_rmd(RMDS[[p]])$sess_order
    cat(sprintf("%s  %s\n", p, RMDS[[p]]))
    for (k in seq_along(so)) cat(sprintf("  [%2d] %s%s\n", k, so[[k]], if (is_appendix(so[[k]])) "   (only with 'appendix')" else ""))
  }
  quit(status = 0L)
}

## ============================================================================================================
## "all": both notebooks from scratch, one R process per group of sessions
## ============================================================================================================
if (identical(args[[1]], "all")) {
  rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
  t0 <- Sys.time()
  for (p in names(RMDS)) {
    unlink(ckdir(p), recursive = TRUE)   # checkpoints of an earlier run must not be resumed; the cached model fits are kept
    so   <- parse_rmd(RMDS[[p]])$sess_order
    i6   <- grep("^Session 6\\b", so); i9 <- grep("^Session 9\\b", so)
    last <- max(which(!is_appendix(so)))
    groups <- list(c(1L, i6 - 1L), c(i6, i6), c(i6 + 1L, i9 - 1L), c(i9, i9), c(i9 + 1L, last))
    cat(sprintf("\n=== %s: %s (%d sessions; heavy sessions %d and %d run in their own process)\n", p, RMDS[[p]], last, i6, i9))
    for (g in groups) {
      for (attempt in 1:2) {
        start <- if (attempt == 1L) g[1] else latest_ckpt(ckdir(p)) + 1L
        if (start > g[2]) break
        cat(sprintf("--- %s sessions %d-%d (attempt %d), %s\n", p, start, g[2], attempt, format(Sys.time(), "%H:%M:%S")))
        st <- system2(rscript, c(shQuote(self), p, start, g[2]))
        if (identical(as.integer(st), 0L)) break
        if (attempt == 2L) stop(sprintf("%s sessions %d-%d failed twice; see the log above. Resume with: Rscript run_pipeline.R %s auto",
                                        p, start, g[2], p))
        cat("--- failed; retrying once in a fresh R process from the last checkpoint\n")
      }
    }
  }
  cat(sprintf("\nALL DONE in %.1f h\n", as.numeric(difftime(Sys.time(), t0, units = "hours"))))
  quit(status = 0L)
}

## ============================================================================================================
## one notebook, staged
## ============================================================================================================
PIPE  <- args[[1]]
RMD   <- RMDS[[PIPE]]
CKDIR <- ckdir(PIPE)
dir.create(CKDIR, showWarnings = FALSE)
rest  <- args[-1]
START <- if (length(rest) >= 1) { if (identical(rest[[1]], "auto")) latest_ckpt(CKDIR) + 1L else as.integer(rest[[1]]) } else 1L
STOPa <- if (length(rest) >= 2 && !is.na(suppressWarnings(as.integer(rest[[2]])))) as.integer(rest[[2]]) else NA_integer_
RUN_APPENDIX <- "appendix" %in% rest

penv <- new.env(parent = globalenv())               # pipeline objects, kept apart from the runner's control state
P <- parse_rmd(RMD); chunks <- P$chunks; hdrs <- P$hdrs; sess_order <- P$sess_order
if (is.na(STOPa)) STOPa <- max(which(!is_appendix(sess_order)))

cat(sprintf("%s: %d chunks in %d sessions\n", RMD, length(chunks), length(sess_order)))
for (k in seq_along(sess_order)) cat(sprintf("  [%2d] %s\n", k, sess_order[[k]]))
cat(sprintf("Running sessions %d .. %d (appendix = %s)\n\n", START, STOPa, RUN_APPENDIX))

run_one <- function(hdr) {
  code <- unlist(lapply(chunks[hdrs == hdr], function(c) c$code))
  if (!length(code)) { cat("  (no code)\n"); return(invisible(TRUE)) }
  expr <- tryCatch(parse(text = code, encoding = "UTF-8"),
                   error = function(e) { cat("  PARSE ERROR:", conditionMessage(e), "\n"); NULL })
  if (is.null(expr)) return(FALSE)
  ok <- TRUE
  withCallingHandlers(
    tryCatch(eval(expr, envir = penv),
      error = function(e) {
        ok <<- FALSE
        cat("  >>> ERROR:", conditionMessage(e), "\n")
        cc <- conditionCall(e)
        if (!is.null(cc)) cat("  >>> in call:", paste(deparse(cc), collapse = " "), "\n")
      }),
    warning = function(w) invokeRestart("muffleWarning"))
  ok
}

## resume: load the checkpoint, then re-run the preamble and Session 0 (packages, parameters and the save helpers)
if (START > 1L) {
  ck <- file.path(CKDIR, sprintf("after_%02d.RData", START - 1L))
  if (!file.exists(ck)) stop("Cannot resume: missing checkpoint ", ck)
  cat("Loading checkpoint:", ck, "\n"); load(ck, envir = penv)
  for (b in 1:2) {
    cat(sprintf("[%2d] BOOT  %s\n", b, sess_order[[b]]))
    if (!run_one(sess_order[[b]])) stop("Bootstrap failed at: ", sess_order[[b]])
  }
}

checkpoint <- function(k) save(list = ls(penv, all.names = TRUE), envir = penv, file = file.path(CKDIR, sprintf("after_%02d.RData", k)))

t0 <- Sys.time()
for (k in seq_along(sess_order)) {
  if (k < START || k > STOPa) next
  hdr <- sess_order[[k]]
  if (is_appendix(hdr) && !RUN_APPENDIX) { cat(sprintf("[%2d] SKIP  %s\n", k, hdr)); next }
  cat(sprintf("[%2d] RUN   %s\n", k, hdr)); flush.console()
  ts <- Sys.time()
  ok <- run_one(hdr)
  dt <- round(as.numeric(difftime(Sys.time(), ts, units = "secs")), 1)
  if (!ok) {
    if (is_appendix(hdr)) { cat(sprintf("[%2d] FAIL (tolerated, appendix) %ss\n\n", k, dt)); next }
    cat(sprintf("\n[%2d] FAILED after %ss; fix the cause and resume with: Rscript run_pipeline.R %s %d\n", k, dt, PIPE, k))
    quit(status = 1L)
  }
  checkpoint(k)
  cat(sprintf("[%2d] OK    %ss  (checkpoint %s/after_%02d.RData)\n\n", k, dt, CKDIR, k))
}
cat(sprintf("DONE in %.1f min\n", as.numeric(difftime(Sys.time(), t0, units = "mins"))))
