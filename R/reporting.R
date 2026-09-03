.sh_object_metadata <- function(x) {
  if (.sh_is_data(x) || .sh_is_design(x) || .sh_is_plan(x) || .sh_is_reference(x) || .sh_is_scores(x) || .sh_is_mds(x) ||
      .sh_is_functions(x) || .sh_is_index(x) || .sh_is_model(x) || .sh_is_uncertainty(x) ||
      .sh_is_monitoring(x) || .sh_is_spatial(x) || .sh_is_biology(x) || .sh_is_diagnosis(x) ||
      .sh_is_report(x)) return(x@metadata)
  if (.sh_is_indicator(x)) return(list(package_version = .sh_package_version, source = "indicator_definition", indicator = x@name, domain = x@domain, unit = x@unit, direction = x@direction))
  list(package_version = .sh_package_version, source = "plain_object")
}

.sh_flatten_metadata <- function(x, prefix = "") {
  if (!is.list(x)) return(data.frame(key = sub("\\.$", "", prefix), value = paste(as.character(x), collapse = "; "), stringsAsFactors = FALSE))
  rows <- list()
  for (nm in names(x)) {
    key <- if (nzchar(prefix)) paste0(prefix, ".", nm) else nm
    val <- x[[nm]]
    if (is.list(val) && length(val) && !is.data.frame(val)) rows[[length(rows) + 1L]] <- .sh_flatten_metadata(val, key)
    else rows[[length(rows) + 1L]] <- data.frame(key = key, value = paste(as.character(val), collapse = "; "), stringsAsFactors = FALSE)
  }
  if (!length(rows)) return(data.frame(key = character(), value = character(), stringsAsFactors = FALSE))
  do.call(rbind, rows)
}

#' Extract package-object provenance
#'
#' @param x An agriSoilHealth object.
#' @return A two-column data frame of provenance keys and values.
#' @export
soilhealth_provenance <- function(x) {
  out <- .sh_flatten_metadata(.sh_object_metadata(x))
  rownames(out) <- NULL
  out
}

#' Convert agriSoilHealth objects to interoperable data frames
#'
#' @param x An agriSoilHealth object.
#' @param part Object component to extract. `auto` returns the principal table.
#' @return A plain data frame suitable for downstream packages.
#' @export
soilhealth_as_tidy <- function(x, part = c("auto", "data", "summary", "scores", "selected", "index",
                                           "estimates", "diagnosis", "components", "drivers", "limitations",
                                           "uncertainty", "files")) {
  part <- match.arg(part)
  pick <- function(auto, choices) {
    target <- if (part == "auto") auto else part
    if (!target %in% names(choices)) stop(paste0("Part `", target, "` is not available for this object."), call. = FALSE)
    as.data.frame(choices[[target]], stringsAsFactors = FALSE)
  }
  if (.sh_is_data(x)) return(pick("data", list(data = x@data)))
  if (.sh_is_reference(x)) return(pick("summary", list(data = x@data, summary = x@summary)))
  if (.sh_is_scores(x)) return(pick("scores", list(scores = x@scores)))
  if (.sh_is_mds(x)) return(pick("selected", list(selected = x@selected, summary = x@candidates)))
  if (.sh_is_functions(x)) return(pick("scores", list(scores = x@scores)))
  if (.sh_is_index(x)) return(pick("index", list(index = x@index)))
  if (.sh_is_model(x)) return(pick("data", list(data = x@analysis_data)))
  if (.sh_is_uncertainty(x)) return(pick("estimates", list(estimates = x@estimates, data = x@draws)))
  if (.sh_is_monitoring(x)) return(pick("estimates", list(estimates = x@estimates, data = x@observations, summary = x@changes)))
  if (.sh_is_spatial(x)) {
    choices <- list(data = as.data.frame(x@data), estimates = if (is.null(x@predictions)) data.frame() else as.data.frame(x@predictions), summary = x@diagnostics)
    return(pick("data", choices))
  }
  if (.sh_is_biology(x)) return(pick("estimates", list(estimates = x@estimates, data = x@data)))
  if (.sh_is_diagnosis(x)) return(pick("diagnosis", list(diagnosis = x@diagnosis, components = x@components,
    drivers = x@drivers, limitations = x@limitations, uncertainty = x@uncertainty)))
  if (.sh_is_report(x)) return(pick("files", list(files = x@files)))
  if (is.data.frame(x)) return(as.data.frame(x, stringsAsFactors = FALSE))
  stop("Unsupported object for `soilhealth_as_tidy()`.", call. = FALSE)
}

#' Extract a standard table from a diagnosis or package object
#'
#' @param x An agriSoilHealth object.
#' @param type Requested table.
#' @return A plain data frame.
#' @export
soilhealth_table <- function(x, type = c("auto", "diagnosis", "components", "drivers", "limitations", "uncertainty", "provenance")) {
  type <- match.arg(type)
  if (type == "provenance") return(soilhealth_provenance(x))
  if (.sh_is_diagnosis(x)) {
    if (type == "auto") type <- "diagnosis"
    return(soilhealth_as_tidy(x, part = type))
  }
  if (type != "auto") stop("Named diagnosis tables require a SoilHealthDiagnosis object.", call. = FALSE)
  soilhealth_as_tidy(x, part = "auto")
}

.sh_plot_one_id <- function(x, id) {
  id_col <- x@metadata$id_col
  if (is.null(id)) id <- as.character(x@diagnosis[[id_col]][1L])
  id <- as.character(id)[1L]
  if (!id %in% as.character(x@diagnosis[[id_col]])) stop("Unknown diagnosis identifier for plotting.", call. = FALSE)
  list(id_col = id_col, id = id)
}

#' Plot diagnostic soil-health profiles
#'
#' Uses base R graphics and returns the plotted data invisibly. The plots are
#' diagnostic displays, not inferential evidence.
#'
#' @param x A `SoilHealthDiagnosis` object.
#' @param type `profile`, `drivers`, or `limitations`.
#' @param id Identifier to display. Defaults to the first diagnosis unit.
#' @param ... Additional arguments passed to `barplot()`.
#' @return The plotted data, invisibly.
#' @export
soilhealth_plot <- function(x, type = c("profile", "drivers", "limitations"), id = NULL, ...) {
  if (!.sh_is_diagnosis(x)) stop("`x` must be a SoilHealthDiagnosis object.", call. = FALSE)
  type <- match.arg(type); key <- .sh_plot_one_id(x, id); id_col <- key$id_col; id <- key$id
  if (type == "profile") {
    d <- x@components[as.character(x@components[[id_col]]) == id, , drop = FALSE]
    d <- d[order(d$score, decreasing = TRUE), , drop = FALSE]
    graphics::barplot(d$score, names.arg = d$component, las = 2, ylim = c(0, 1),
                      ylab = "Score", main = paste("Soil-health profile:", id), ...)
  } else if (type == "drivers") {
    d <- x@drivers[as.character(x@drivers[[id_col]]) == id, , drop = FALSE]
    d <- d[order(d$attained_contribution, decreasing = TRUE), , drop = FALSE]
    graphics::barplot(d$attained_contribution, names.arg = d$component, las = 2,
                      ylab = "Weighted attained contribution", main = paste("Diagnostic contributions:", id), ...)
  } else {
    d <- x@limitations[as.character(x@limitations[[id_col]]) == id, , drop = FALSE]
    d <- d[order(d$limiting_pressure, decreasing = TRUE), , drop = FALSE]
    graphics::barplot(d$limiting_pressure, names.arg = d$component, las = 2,
                      ylab = "Weighted limiting pressure", main = paste("Diagnostic limitations:", id), ...)
  }
  invisible(d)
}

.sh_md_escape <- function(x) {
  x <- ifelse(is.na(x), "", as.character(x))
  x <- gsub("\\|", "\\\\|", x)
  gsub("[\r\n]+", " ", x)
}

.sh_md_table <- function(d, max_rows = 100L) {
  d <- as.data.frame(d, stringsAsFactors = FALSE)
  if (!nrow(d)) return("_No rows available._")
  d <- head(d, max_rows)
  vals <- lapply(d, .sh_md_escape)
  hdr <- paste0("| ", paste(names(d), collapse = " | "), " |")
  sep <- paste0("| ", paste(rep("---", ncol(d)), collapse = " | "), " |")
  rows <- vapply(seq_len(nrow(d)), function(i) paste0("| ", paste(vapply(vals, function(z) z[i], character(1)), collapse = " | "), " |"), character(1))
  paste(c(hdr, sep, rows), collapse = "\n")
}

.sh_report_markdown <- function(x, title) {
  if (!.sh_is_diagnosis(x)) stop("Reports require a SoilHealthDiagnosis object.", call. = FALSE)
  expl <- soilhealth_explain(x)
  prov <- soilhealth_provenance(x)
  parts <- c(
    paste0("# ", title),
    "",
    "This report preserves the component profile and does not manufacture an integrated index. Diagnostic drivers are descriptive attributions, not causal effects.",
    "",
    "## Integrated diagnosis", "", .sh_md_table(x@diagnosis), "",
    "## Interpretation", "", .sh_md_table(expl), "",
    "## Component profile", "", .sh_md_table(x@components), "",
    "## Diagnostic drivers", "", .sh_md_table(x@drivers), "",
    "## Limiting components", "", .sh_md_table(x@limitations), ""
  )
  if (nrow(x@uncertainty)) parts <- c(parts, "## Uncertainty", "", .sh_md_table(x@uncertainty), "")
  parts <- c(parts, "## Provenance", "", .sh_md_table(prov), "")
  paste(parts, collapse = "\n")
}

.sh_html_escape <- function(x) {
  x <- ifelse(is.na(x), "", as.character(x))
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  gsub('"', "&quot;", x, fixed = TRUE)
}

.sh_html_table <- function(d, max_rows = 100L) {
  d <- as.data.frame(d, stringsAsFactors = FALSE)
  if (!nrow(d)) return("<p><em>No rows available.</em></p>")
  d <- head(d, max_rows)
  th <- paste0("<th>", vapply(names(d), .sh_html_escape, character(1)), "</th>", collapse = "")
  tr <- vapply(seq_len(nrow(d)), function(i) {
    cells <- vapply(d, function(z) .sh_html_escape(z[i]), character(1))
    paste0("<tr>", paste0("<td>", cells, "</td>", collapse = ""), "</tr>")
  }, character(1))
  paste0("<table><thead><tr>", th, "</tr></thead><tbody>", paste(tr, collapse = ""), "</tbody></table>")
}

.sh_report_files <- function(path, format) {
  data.frame(path = normalizePath(path, winslash = "/", mustWork = FALSE), format = format,
             exists = file.exists(path), stringsAsFactors = FALSE)
}

#' Generate an auditable soil-health report
#'
#' Markdown and HTML are generated without mandatory external reporting
#' packages. DOCX and PDF use optional `rmarkdown` and the local Pandoc/LaTeX
#' toolchain when available.
#'
#' @param x A `SoilHealthDiagnosis` object.
#' @param format `markdown`, `html`, `docx`, or `pdf`.
#' @param file Output file. A temporary path is created when omitted.
#' @param title Report title.
#' @param overwrite Allow replacement of an existing file.
#' @return A `SoilHealthReport` object.
#' @export
soilhealth_report <- function(x, format = c("markdown", "html", "docx", "pdf"), file = NULL,
                              title = "agriSoilHealth diagnostic report", overwrite = FALSE) {
  if (!.sh_is_diagnosis(x)) stop("`x` must be a SoilHealthDiagnosis object.", call. = FALSE)
  format <- match.arg(format)
  ext <- c(markdown = ".md", html = ".html", docx = ".docx", pdf = ".pdf")[[format]]
  if (is.null(file)) file <- tempfile("agriSoilHealth-report-", fileext = ext)
  if (file.exists(file) && !isTRUE(overwrite)) stop("Output file already exists; set `overwrite = TRUE` to replace it.", call. = FALSE)
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  md <- .sh_report_markdown(x, title)
  if (format == "markdown") {
    writeLines(md, file, useBytes = TRUE)
  } else if (format == "html") {
    expl <- soilhealth_explain(x); prov <- soilhealth_provenance(x)
    css <- "body{font-family:Arial,sans-serif;margin:2rem;line-height:1.4}table{border-collapse:collapse;width:100%;margin-bottom:1.5rem}th,td{border:1px solid #ccc;padding:.35rem;text-align:left}th{background:#f3f3f3}h1,h2{margin-top:1.4rem}.note{padding:.75rem;background:#f7f7f7;border-left:4px solid #777}"
    body <- c(
      paste0("<h1>", .sh_html_escape(title), "</h1>"),
      "<p class=\"note\">The report preserves component profiles. Diagnostic drivers are descriptive attributions and are not causal effects.</p>",
      "<h2>Integrated diagnosis</h2>", .sh_html_table(x@diagnosis),
      "<h2>Interpretation</h2>", .sh_html_table(expl),
      "<h2>Component profile</h2>", .sh_html_table(x@components),
      "<h2>Diagnostic drivers</h2>", .sh_html_table(x@drivers),
      "<h2>Limiting components</h2>", .sh_html_table(x@limitations)
    )
    if (nrow(x@uncertainty)) body <- c(body, "<h2>Uncertainty</h2>", .sh_html_table(x@uncertainty))
    body <- c(body, "<h2>Provenance</h2>", .sh_html_table(prov))
    html <- paste0("<!doctype html><html><head><meta charset=\"utf-8\"><title>", .sh_html_escape(title), "</title><style>", css, "</style></head><body>", paste(body, collapse = "\n"), "</body></html>")
    writeLines(html, file, useBytes = TRUE)
  } else {
    .sh_require_namespace("rmarkdown", paste0(format, " reporting"))
    rmd <- tempfile("agriSoilHealth-report-", fileext = ".Rmd")
    on.exit(unlink(rmd), add = TRUE)
    yaml <- c("---", paste0('title: "', gsub('"', "'", title, fixed = TRUE), '"'),
              if (format == "docx") "output: word_document" else "output: pdf_document", "---", "")
    writeLines(c(yaml, md), rmd, useBytes = TRUE)
    rmarkdown::render(rmd, output_file = basename(file), output_dir = dirname(file), quiet = TRUE, envir = new.env(parent = baseenv()))
  }
  SoilHealthReport(
    sections = list(diagnosis = x@diagnosis, explanation = soilhealth_explain(x)),
    tables = list(components = x@components, drivers = x@drivers, limitations = x@limitations, uncertainty = x@uncertainty),
    files = .sh_report_files(file, format),
    format = format,
    metadata = utils::modifyList(.sh_default_metadata("diagnostic_report"), list(title = title, self_contained_html = format == "html"))
  )
}

#' Create a static self-contained diagnostic dashboard
#'
#' This is a portable HTML snapshot, not a reactive application. It is designed
#' for audit and sharing without introducing a dashboard framework dependency.
#'
#' @param x A `SoilHealthDiagnosis` object.
#' @param file Output HTML file.
#' @param title Dashboard title.
#' @param overwrite Allow replacement.
#' @return A `SoilHealthReport` object with format `dashboard`.
#' @export
soilhealth_dashboard <- function(x, file = NULL, title = "agriSoilHealth diagnostic dashboard", overwrite = FALSE) {
  if (!.sh_is_diagnosis(x)) stop("`x` must be a SoilHealthDiagnosis object.", call. = FALSE)
  if (is.null(file)) file <- tempfile("agriSoilHealth-dashboard-", fileext = ".html")
  if (file.exists(file) && !isTRUE(overwrite)) stop("Output file already exists; set `overwrite = TRUE` to replace it.", call. = FALSE)
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  id_col <- x@metadata$id_col
  cards <- vapply(seq_len(nrow(x@diagnosis)), function(i) {
    r <- x@diagnosis[i, , drop = FALSE]
    score <- if (is.finite(r$overall_score)) format(round(r$overall_score, 3), nsmall = 3) else "profile only"
    paste0("<div class=\"card\"><strong>", .sh_html_escape(r[[id_col]]), "</strong><div class=\"score\">", score,
           "</div><div>", .sh_html_escape(r$overall_condition), "</div></div>")
  }, character(1))
  css <- "body{font-family:Arial,sans-serif;margin:2rem}.cards{display:flex;flex-wrap:wrap;gap:.75rem}.card{border:1px solid #bbb;border-radius:6px;padding:1rem;min-width:160px}.score{font-size:1.6rem;margin:.3rem 0}table{border-collapse:collapse;width:100%;margin:1rem 0}th,td{border:1px solid #ccc;padding:.35rem;text-align:left}th{background:#f2f2f2}.note{padding:.75rem;background:#f7f7f7;border-left:4px solid #777}"
  html <- paste0("<!doctype html><html><head><meta charset=\"utf-8\"><title>", .sh_html_escape(title), "</title><style>", css,
    "</style></head><body><h1>", .sh_html_escape(title), "</h1><p class=\"note\">Static audit snapshot. Diagnostic attribution is non-causal and no overall index is manufactured when one was not supplied.</p><div class=\"cards\">",
    paste(cards, collapse = ""), "</div><h2>Main limitations</h2>", .sh_html_table(x@limitations),
    "<h2>Diagnostic drivers</h2>", .sh_html_table(x@drivers), "<h2>Interpretation</h2>", .sh_html_table(soilhealth_explain(x)),
    "<h2>Provenance</h2>", .sh_html_table(soilhealth_provenance(x)), "</body></html>")
  writeLines(html, file, useBytes = TRUE)
  SoilHealthReport(
    sections = list(diagnosis = x@diagnosis),
    tables = list(drivers = x@drivers, limitations = x@limitations),
    files = .sh_report_files(file, "dashboard"),
    format = "dashboard",
    metadata = utils::modifyList(.sh_default_metadata("diagnostic_dashboard"), list(title = title, interactive = FALSE, self_contained = TRUE))
  )
}

.sh_export_tables <- function(x) {
  if (.sh_is_diagnosis(x)) {
    tabs <- list(diagnosis = x@diagnosis, components = x@components, drivers = x@drivers,
                 limitations = x@limitations, uncertainty = x@uncertainty,
                 provenance = soilhealth_provenance(x))
    return(Filter(function(z) ncol(as.data.frame(z)) > 0L, tabs))
  }
  list(data = soilhealth_as_tidy(x), provenance = soilhealth_provenance(x))
}

#' Export analysis objects for interoperable downstream use
#'
#' @param x An agriSoilHealth object.
#' @param path Output directory for `csv_bundle` or file path for `rds`.
#' @param format `csv_bundle` or `rds`.
#' @param overwrite Allow replacement of existing output.
#' @return A `SoilHealthReport` object recording exported files.
#' @export
soilhealth_export <- function(x, path, format = c("csv_bundle", "rds"), overwrite = FALSE) {
  format <- match.arg(format)
  if (missing(path) || length(path) != 1L || is.na(path) || !nzchar(path)) stop("`path` must be one non-empty output path.", call. = FALSE)
  if (format == "rds") {
    if (file.exists(path) && !isTRUE(overwrite)) stop("RDS output already exists; set `overwrite = TRUE` to replace it.", call. = FALSE)
    dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
    saveRDS(x, path)
    files <- .sh_report_files(path, "rds")
  } else {
    if (file.exists(path) && !dir.exists(path)) stop("CSV bundle `path` exists and is not a directory.", call. = FALSE)
    existing <- if (dir.exists(path)) list.files(path, all.files = FALSE, full.names = TRUE) else character()
    if (length(existing) && !isTRUE(overwrite)) stop("CSV bundle directory is not empty; set `overwrite = TRUE` to replace bundle files.", call. = FALSE)
    if (length(existing) && isTRUE(overwrite)) unlink(existing, recursive = TRUE, force = TRUE)
    dir.create(path, recursive = TRUE, showWarnings = FALSE)
    tabs <- .sh_export_tables(x)
    files_vec <- character()
    for (nm in names(tabs)) {
      f <- file.path(path, paste0(nm, ".csv"))
      utils::write.csv(as.data.frame(tabs[[nm]], stringsAsFactors = FALSE), f, row.names = FALSE, na = "")
      files_vec <- c(files_vec, f)
    }
    manifest <- file.path(path, "EXPORT_MANIFEST.txt")
    writeLines(c(paste0("agriSoilHealth version: ", .sh_package_version),
                 "Format: csv_bundle", paste0("Files: ", paste(basename(files_vec), collapse = ", "))), manifest)
    files_vec <- c(files_vec, manifest)
    files <- data.frame(path = normalizePath(files_vec, winslash = "/", mustWork = FALSE), format = c(rep("csv", length(files_vec) - 1L), "manifest"), exists = file.exists(files_vec), stringsAsFactors = FALSE)
  }
  SoilHealthReport(
    sections = list(), tables = list(), files = files, format = "export_bundle",
    metadata = utils::modifyList(.sh_default_metadata("interoperability_export"), list(export_format = format))
  )
}
