Sys.setenv(
  TAR = Sys.which("tar"),
  "_R_CHECK_STOP_ON_INVALID_NUMERIC_VERSION_INPUTS_" = "false"
)
repos <- c(CRAN = "https://cloud.r-project.org")
options(repos = repos)

message("R version: ", R.version.string)
if (requireNamespace("rstan", quietly = TRUE)) {
  message("rstan version: ", packageVersion("rstan"))
}

install_tmbstan_from_url <- function(url, patch_legacy = FALSE) {
  message("Attempting tmbstan install from: ", url)
  tf <- tempfile(fileext = ".tar.gz")
  td <- tempfile("tmbstan_src_")
  dir.create(td, recursive = TRUE)
  on.exit(unlink(c(tf, td), recursive = TRUE, force = TRUE), add = TRUE)

  utils::download.file(url, tf, mode = "wb", quiet = FALSE)
  utils::untar(tf, exdir = td)
  pkg_dir <- file.path(td, "tmbstan")
  if (!dir.exists(pkg_dir)) {
    stop("Unpacked archive does not contain tmbstan/")
  }

  # Relax R (>= 4.5.x) metadata constraint in DESCRIPTION when running on R 4.2-4.4
  desc_file <- file.path(pkg_dir, "DESCRIPTION")
  if (file.exists(desc_file) && getRversion() < "4.5.0") {
    desc <- readLines(desc_file, warn = FALSE)
    desc <- gsub("R\\s*\\(>=\\s*4\\.[5-9][^)]*\\)", "R (>= 4.2.0)", desc)
    writeLines(desc, desc_file)
  }

  if (isTRUE(patch_legacy)) {
    # Fix R 4.4+ strictness on non-character numeric_version() inputs in legacy Stan build scripts
    r_files <- list.files(pkg_dir, pattern = "\\.[Rr]$|^configure$", recursive = TRUE, full.names = TRUE)
    for (f in r_files) {
      txt <- readLines(f, warn = FALSE)
      txt <- gsub("(numeric_version\\s*\\(\\s*)([0-9]+\\.[0-9]+)(\\s*\\))", '\\1"\\2"\\3', txt, perl = TRUE)
      txt <- gsub("(packageVersion\\([^)]+\\)\\s*(?:>=|<=|==|!=|>|<)\\s*)([0-9]+\\.[0-9]+)(?![0-9.\"'])", '\\1"\\2"', txt, perl = TRUE)
      writeLines(txt, f)
    }
    # Upgrade CXX14 -> CXX17 for compatibility with rstan >= 2.32 / StanHeaders >= 2.32
    mv_files <- list.files(file.path(pkg_dir, "src"), pattern = "^Makevars", full.names = TRUE)
    for (f in mv_files) {
      txt <- readLines(f, warn = FALSE)
      txt <- gsub("CXX14", "CXX17", txt, fixed = TRUE)
      writeLines(txt, f)
    }
  }

  utils::install.packages(pkg_dir, repos = NULL, type = "source")
  requireNamespace("tmbstan", quietly = TRUE)
}

if (!requireNamespace("tmbstan", quietly = TRUE)) {
  if (getRversion() >= "4.5.0") {
    try(remotes::install_cran("tmbstan", upgrade = "never"), silent = FALSE)
  }

  ap <- tryCatch(utils::available.packages(repos = repos, type = "source"), error = function(e) NULL)
  cran_current_url <- if (!is.null(ap) && "tmbstan" %in% rownames(ap)) {
    paste0(ap["tmbstan", "Repository"], "/tmbstan_", ap["tmbstan", "Version"], ".tar.gz")
  } else {
    NULL
  }

  candidates <- list(
    list(url = "https://cloud.r-project.org/src/contrib/Archive/tmbstan/tmbstan_1.1.0.tar.gz", legacy = FALSE),
    list(url = "https://cloud.r-project.org/src/contrib/Archive/tmbstan/tmbstan_1.2.0.tar.gz", legacy = FALSE)
  )
  if (!is.null(cran_current_url)) {
    candidates <- c(candidates, list(list(url = cran_current_url, legacy = FALSE)))
  }
  candidates <- c(candidates, list(
    list(url = "https://cloud.r-project.org/src/contrib/Archive/tmbstan/tmbstan_1.0.9.tar.gz", legacy = TRUE)
  ))

  for (cand in candidates) {
    if (requireNamespace("tmbstan", quietly = TRUE)) break
    tryCatch(
      install_tmbstan_from_url(cand$url, patch_legacy = cand$legacy),
      error = function(e) message("Candidate failed (", cand$url, "): ", conditionMessage(e))
    )
  }
}

if (!requireNamespace("tmbstan", quietly = TRUE)) {
  stop("tmbstan installation failed across all candidates")
}
message("tmbstan version: ", packageVersion("tmbstan"))

remotes::install_cran("hmmTMB", upgrade = "never")
if (!requireNamespace("hmmTMB", quietly = TRUE)) {
  stop("hmmTMB install failed")
}
message("hmmTMB version: ", packageVersion("hmmTMB"))

IRkernel::installspec(name = "ir", displayname = paste("R", getRversion()), user = FALSE)
