## run_pipeline.R -- staged runner for Aging_organoids_30weeks_pipeline.Rmd
## ============================================================================================================
## Usage (from any folder; the runner works in the folder that contains it):
##   Rscript run_pipeline.R                    the whole analysis from scratch (same as "all")
##   Rscript run_pipeline.R all                the whole analysis from scratch
##   Rscript run_pipeline.R list               the session index (the START / STOP arguments)
##   Rscript run_pipeline.R START|auto [STOP]  run sessions START..STOP in one R process
##        START     1-based session index to start at; "auto" = resume after the last checkpoint
##        STOP      session index to stop after (default: the last session)
##
## The code chunks of the Rmd are grouped by their top-level "# Session" header and run in order inside a
## dedicated environment; that environment is saved to _ckpt/after_NN.RData after every session, so a run can be
## resumed (`Rscript run_pipeline.R auto`). On resume the checkpoint is loaded first and the preamble and Session 0
## are re-run, because a checkpoint does not keep the attached packages.
##
## The scplainer model fit of Session 6 followed by APCA can fragment the R heap and crash a long process. "all"
## therefore runs Session 6 in its own R process and, if a step fails, retries it once in a fresh process from the
## last checkpoint (the fitted model is cached in results/Objects/).
## ============================================================================================================

self <- normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))
setwd(dirname(self))
RMD   <- "Aging_organoids_30weeks_pipeline.Rmd"
CKDIR <- "_ckpt"
args  <- commandArgs(trailingOnly = TRUE)
if (!length(args)) args <- "all"
if (!(args[[1]] %in% c("all", "list", "auto") || !is.na(suppressWarnings(as.integer(args[[1]])))))
  stop("usage: Rscript run_pipeline.R [all] | list | START|auto [STOP]")

latest_ckpt <- function(dir) {
  fs <- list.files(dir, pattern = "^after_\\d+\\.RData$")
  if (!length(fs)) return(0L)
  max(as.integer(sub("^after_(\\d+)\\.RData$", "\\1", fs)))
}

## ---- parse the Rmd into (header, code) chunks in document order -----------------------------------------------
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
P <- parse_rmd(RMD); chunks <- P$chunks; hdrs <- P$hdrs; sess_order <- P$sess_order
last <- length(sess_order)

## ============================================================================================================
## "list": the session index (the START / STOP arguments)
## ============================================================================================================
if (identical(args[[1]], "list")) {
  cat(RMD, "\n")
  for (k in seq_along(sess_order)) cat(sprintf("  [%2d] %s\n", k, sess_order[[k]]))
  quit(status = 0L)
}

## ============================================================================================================
## "all": from scratch, one R process per group of sessions (Session 6 on its own)
## ============================================================================================================
if (identical(args[[1]], "all")) {
  rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
  t0 <- Sys.time()
  unlink(CKDIR, recursive = TRUE)   # checkpoints of an earlier run must not be resumed; the cached model fit is kept
  i6 <- grep("^Session 6\\b", sess_order)
  groups <- list(c(1L, i6 - 1L), c(i6, i6), c(i6 + 1L, last))
  cat(sprintf("\n=== %s (%d sessions; the scplainer fit, session %d, runs in its own process)\n", RMD, last, i6))
  for (g in groups) {
    for (attempt in 1:2) {
      start <- if (attempt == 1L) g[1] else latest_ckpt(CKDIR) + 1L
      if (start > g[2]) break
      cat(sprintf("--- sessions %d-%d (attempt %d), %s\n", start, g[2], attempt, format(Sys.time(), "%H:%M:%S")))
      st <- system2(rscript, c(shQuote(self), start, g[2]))
      if (identical(as.integer(st), 0L)) break
      if (attempt == 2L) stop(sprintf("sessions %d-%d failed twice; see the log above. Resume with: Rscript run_pipeline.R auto", start, g[2]))
      cat("--- failed; retrying once in a fresh R process from the last checkpoint\n")
    }
  }
  cat(sprintf("\nALL DONE in %.1f h\n", as.numeric(difftime(Sys.time(), t0, units = "hours"))))
  quit(status = 0L)
}

## ============================================================================================================
## sessions START..STOP in this process
## ============================================================================================================
dir.create(CKDIR, showWarnings = FALSE)
START <- if (identical(args[[1]], "auto")) latest_ckpt(CKDIR) + 1L else as.integer(args[[1]])
STOPa <- if (length(args) >= 2 && !is.na(suppressWarnings(as.integer(args[[2]])))) as.integer(args[[2]]) else last
penv  <- new.env(parent = globalenv())              # pipeline objects, kept apart from the runner's control state

cat(sprintf("%s: %d chunks in %d sessions\n", RMD, length(chunks), last))
for (k in seq_along(sess_order)) cat(sprintf("  [%2d] %s\n", k, sess_order[[k]]))
cat(sprintf("Running sessions %d .. %d\n\n", START, STOPa))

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
  cat(sprintf("[%2d] RUN   %s\n", k, hdr)); flush.console()
  ts <- Sys.time()
  ok <- run_one(hdr)
  dt <- round(as.numeric(difftime(Sys.time(), ts, units = "secs")), 1)
  if (!ok) {
    cat(sprintf("\n[%2d] FAILED after %ss; fix the cause and resume with: Rscript run_pipeline.R %d\n", k, dt, k))
    quit(status = 1L)
  }
  checkpoint(k)
  cat(sprintf("[%2d] OK    %ss  (checkpoint %s/after_%02d.RData)\n\n", k, dt, CKDIR, k))
}
cat(sprintf("DONE in %.1f min\n", as.numeric(difftime(Sys.time(), t0, units = "mins"))))
