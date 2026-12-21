#!/usr/bin/env Rscript
# Experimental R port of review.py. Protocol v1; no LLM calls.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
root <- dirname(dirname(normalizePath(script, mustWork = TRUE)))
source(file.path(root, "scripts", "common.R"), encoding = "UTF-8")

VERSION <- 1L
STATUSES <- c("pending", "accepted", "rejected", "deferred")
SEVERITIES <- c("critical", "major", "minor")
CATEGORIES <- c("audience-alignment", "semantic-fidelity", "relevance", "linguistic-clarity",
  "terminological-consistency", "discourse-coherence", "information-architecture",
  "actionability", "accessibility", "factual-accuracy", "authorial-voice")

sha <- function(text) digest::digest(charToRaw(enc2utf8(text)), algo = "sha256", serialize = FALSE)
fingerprint <- function(review) {
  review["review_id"] <- NULL
  sha(canonical_json(review))
}
text_field <- function(obj, key, nonempty = FALSE) {
  x <- get_field(obj, key)
  check(is.character(x) && length(x) == 1L && !is.na(x) &&
    (!nonempty || nzchar(stringi::stri_trim_both(x))), paste("Invalid", key))
  check(!anyNA(utf8ToInt(enc2utf8(x))), paste("Invalid UTF-8 in", key))
  x
}
integer_scalar <- function(x) is.integer(x) && length(x) == 1L && !is.na(x)
member <- function(x, choices) is.character(x) && length(x) == 1L && !is.na(x) && x %in% choices
size <- function(x) nchar(x, type = "chars")
# All protocol positions are zero-based, half-open Unicode code-point offsets.
slice <- function(x, start, end = size(x)) {
  if (start >= end) return("")
  substr(x, start + 1L, end)
}
patch_path <- function(value) {
  check(is.character(value) && length(value) == 1L && !is.na(value) && nzchar(value), "Missing patch path")
  parts <- strsplit(value, "/", fixed = TRUE)[[1L]]
  check(!startsWith(value, "/") && !endsWith(value, "/") &&
    !grepl("//", value, fixed = TRUE) && !any(parts %in% c("", ".", "..")) &&
    !any(utf8ToInt(value) %in% c(9L, 10L, 13L, 92L)) &&
    !grepl("^[A-Za-z]:", value), "Patch path must be a normalized relative POSIX file path")
  value
}
find_start <- function(source, proposal) {
  original <- text_field(proposal, "original")
  if ("start" %in% names(proposal)) {
    check(!"occurrence" %in% names(proposal), "Use start or occurrence, not both")
    start <- proposal$start
    check(integer_scalar(start) && start >= 0L && start <= size(source), "Invalid start offset")
    check(identical(slice(source, start, start + size(original)), original), "Original does not match start offset")
    return(start)
  }
  check(nzchar(original), "An insertion requires an explicit start offset")
  locations <- stringi::stri_locate_all_fixed(source, original,
    opts_fixed = stringi::stri_opts_fixed(overlap = TRUE))[[1L]]
  matches <- as.integer(locations[!is.na(locations[, 1L]), 1L] - 1L)
  check(length(matches) > 0L, "Original excerpt not found; use exact source text")
  if ("occurrence" %in% names(proposal)) {
    n <- proposal$occurrence
    check(integer_scalar(n) && n >= 1L && n <= length(matches), "Invalid occurrence (1-based)")
    return(matches[n])
  }
  check(length(matches) == 1L, "Ambiguous excerpt; specify occurrence or start")
  matches[1L]
}
validate_review <- function(review) {
  check(is_object(review) && identical(get_field(review, "schema_version"), VERSION), "Unsupported review schema")
  source <- text_field(review, "source")
  check(identical(sha(source), get_field(review, "source_sha256")), "Source fingerprint mismatch")
  patch_path(get_field(review, "source_path"))
  check(identical(fingerprint(review), get_field(review, "review_id")), "Review fingerprint mismatch")
  check(is_object(get_field(review, "context")), "Invalid context")
  for (key in c("audience", "purpose", "genre", "language")) text_field(review$context, key, TRUE)
  check(is_array(get_field(review, "advisories")), "Invalid advisories")
  for (a in review$advisories) {
    check(is_object(a), "Invalid advisory")
    for (key in c("location", "impact", "action", "verification")) text_field(a, key, TRUE)
  }
  check(is_array(get_field(review, "changes")), "Invalid changes")
  ids <- character(); previous_start <- -1L; previous_end <- 0L
  for (c in review$changes) {
    check(is_object(c), "Invalid change")
    cid <- text_field(c, "id", TRUE)
    check(!cid %in% ids, paste("Duplicate change ID:", cid)); ids <- c(ids, cid)
    start <- get_field(c, "start"); end <- get_field(c, "end")
    check(integer_scalar(start) && integer_scalar(end) && start >= 0L && start <= end && end <= size(source), paste(cid, "invalid range"))
    check(start > previous_start && start >= previous_end, paste(cid, "overlapping, duplicate-start, or unsorted changes"))
    original <- text_field(c, "original"); suggested <- text_field(c, "suggested")
    check(identical(slice(source, start, end), original), paste(cid, "original mismatch"))
    check(!identical(original, suggested), paste(cid, "no-op change"))
    text_field(c, "rationale", TRUE)
    check(member(get_field(c, "category"), CATEGORIES), paste(cid, "invalid category"))
    check(member(get_field(c, "severity"), SEVERITIES), paste(cid, "invalid severity"))
    previous_start <- start; previous_end <- end
  }
  review
}
make_review <- function(source, source_path, proposals) {
  check(is_object(proposals) && is_array(get_field(proposals, "changes")), "Expected proposals object with changes array")
  changes <- lapply(seq_along(proposals$changes), function(i) {
    p <- proposals$changes[[i]]
    check(is_object(p), "Invalid proposal")
    start <- find_start(source, p)
    list(id = get_field(p, "id", sprintf("PL-%03d", i)), start = start,
      end = as.integer(start + size(p$original)), original = p$original,
      suggested = get_field(p, "suggested"), rationale = get_field(p, "rationale"),
      category = get_field(p, "category"), severity = get_field(p, "severity", "minor"))
  })
  changes <- changes[order(vapply(changes, function(c) c$start, integer(1)))]
  review <- list(schema_version = VERSION, source_path = patch_path(source_path), source = source,
    source_sha256 = sha(source), context = get_field(proposals, "context"),
    advisories = get_field(proposals, "advisories", list()), changes = changes)
  review$review_id <- fingerprint(review)
  validate_review(review)
}
assemble <- function(review, decisions) {
  chunks <- character(2L * length(review$changes) + 1L); pos <- 0L; i <- 1L
  for (c in review$changes) {
    chunks[i] <- slice(review$source, pos, c$start)
    d <- get_field(decisions, c$id, list(status = "pending"))
    chunks[i + 1L] <- if (d$status == "accepted") get_field(d, "replacement", c$suggested) else c$original
    pos <- c$end; i <- i + 2L
  }
  chunks[i] <- slice(review$source, pos)
  paste0(chunks, collapse = "")
}
all_proposed <- function(review) {
  ids <- vapply(review$changes, function(c) c$id, "")
  assemble(review, setNames(lapply(ids, function(id) list(status = "accepted")), ids))
}
validate_decisions <- function(review, data, allow_pending = FALSE) {
  check(is_object(data) && identical(get_field(data, "schema_version"), VERSION), "Unsupported decisions schema")
  check(identical(get_field(data, "review_id"), review$review_id) &&
    identical(get_field(data, "source_sha256"), review$source_sha256), "Decisions belong to a different review or source")
  check(is_array(get_field(data, "decisions")), "Invalid decisions")
  ids <- vapply(review$changes, function(c) c$id, ""); result <- list()
  for (d in data$decisions) {
    check(is_object(d), "Invalid decision")
    cid <- text_field(d, "id")
    check(cid %in% ids && !cid %in% names(result), paste("Unknown or duplicate decision:", cid))
    check(member(get_field(d, "status"), STATUSES), paste(cid, "invalid decision status"))
    if ("replacement" %in% names(d)) {
      check(d$status == "accepted", paste(cid, "replacement requires accepted status"))
      text_field(d, "replacement")
    }
    if ("comment" %in% names(d)) text_field(d, "comment")
    result[[cid]] <- d
  }
  if (!allow_pending) check(all(vapply(ids, function(id) {
    member(get_field(get_field(result, id, list()), "status"), c("accepted", "rejected", "deferred"))
  }, logical(1))), "Pending decisions remain; use --allow-pending only for an explicitly requested partial result")
  result
}
git_patch <- function(original, revised, name) {
  git <- Sys.which("git")
  if (!nzchar(git)) return(NULL)
  tmp <- tempfile("plain-language-"); check(dir.create(tmp), "Cannot create temporary directory")
  on.exit(unlink(tmp, recursive = TRUE), add = TRUE)
  for (side in c("a", "b")) {
    path <- file.path(tmp, side, name)
    dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
    write_new(path, if (side == "a") original else revised)
  }
  stdout <- file.path(tmp, "stdout"); stderr <- file.path(tmp, "stderr")
  res <- processx::run(git, c("-c", "core.autocrlf=false", "diff", "--no-index", "--no-color",
    "--no-ext-diff", "--no-textconv", "--binary", "--no-prefix", "--", paste0("a/", name), paste0("b/", name)),
    wd = tmp, stdout = stdout, stderr = stderr, error_on_status = FALSE)
  check(res$status %in% c(0L, 1L), paste("Git diff failed:", read_text(stderr)))
  read_text(stdout)
}
render_reviewer <- function(review) {
  template <- read_text(file.path(root, "assets", "reviewer.html"))
  marker <- '<script type="application/json" id="embedded-review">null</script>'
  check(stringi::stri_count_fixed(template, marker) == 1L, "Invalid reviewer template")
  safe <- canonical_json(review)
  safe <- stringi::stri_replace_all_fixed(safe, c("&", "<", ">"), c("\\u0026", "\\u003c", "\\u003e"), vectorize_all = FALSE)
  stringi::stri_replace_first_fixed(template, marker, paste0('<script type="application/json" id="embedded-review">', safe, '</script>'))
}
# Resolve the parent (including symlinks) for comparing new output paths.
new_path <- function(path) file.path(normalizePath(dirname(path), mustWork = TRUE), basename(path))
usage <- function() cat(paste0("Usage:\n",
  "  Rscript --vanilla scripts/review.R build SOURCE PROPOSALS --out DIR [--patch-path PATH]\n",
  "  Rscript --vanilla scripts/review.R validate REVIEW\n",
  "  Rscript --vanilla scripts/review.R apply SOURCE REVIEW DECISIONS --output FILE [--patch FILE] [--allow-pending]\n",
  "  Rscript --vanilla scripts/review.R --check-deps\n"))
main <- function(args) {
  if (!length(args) || any(args %in% c("--help", "-h"))) { usage(); return(invisible(NULL)) }
  need_packages(c("jsonlite", "digest", "stringi", "processx"))
  if (identical(args, "--check-deps")) { cat("R backend dependencies available.\n"); return(invisible(NULL)) }
  cmd <- args[1L]; args <- args[-1L]
  if (cmd == "build") {
    p <- parse_cli(args, c("--out", "--patch-path")); check(length(p$pos) == 2L, "Expected SOURCE PROPOSALS")
    out <- required_opt(p, "--out"); source <- read_text(p$pos[1L])
    review <- make_review(source, get_field(p$opts, "--patch-path", basename(p$pos[1L])), read_json(p$pos[2L]))
    suggested <- all_proposed(review); patch <- git_patch(source, suggested, review$source_path); html <- render_reviewer(review)
    check(suppressWarnings(dir.create(out, recursive = TRUE)), paste("Cannot create new review directory:", out))
    write_new(file.path(out, "review.json"), paste0(canonical_json(review), "\n"))
    write_new(file.path(out, "suggested.md"), suggested)
    write_new(file.path(out, "review.html"), html)
    if (!is.null(patch)) write_new(file.path(out, "proposed.patch"), patch)
    cat(length(review$changes), "proposed changes; source unchanged. Review:", file.path(out, "review.html"), "\n")
    if (is.null(patch)) cat("Git unavailable; no patch generated.\n")
  } else if (cmd == "validate") {
    p <- parse_cli(args); check(length(p$pos) == 1L, "Expected REVIEW")
    validate_review(read_json(p$pos[1L])); cat("Review valid.\n")
  } else if (cmd == "apply") {
    p <- parse_cli(args, c("--output", "--patch"), "--allow-pending")
    check(length(p$pos) == 3L, "Expected SOURCE REVIEW DECISIONS")
    output <- required_opt(p, "--output"); patch_out <- p$opts[["--patch"]]
    review <- validate_review(read_json(p$pos[2L])); source <- read_text(p$pos[1L])
    check(identical(sha(source), review$source_sha256) && identical(source, review$source), "Stale source: create a new review; no output written")
    decisions <- validate_decisions(review, read_json(p$pos[3L]), isTRUE(p$opts[["--allow-pending"]]))
    result <- assemble(review, decisions); patch <- NULL
    if (!is.null(patch_out)) {
      check(new_path(patch_out) != new_path(output), "Output and patch must be distinct")
      check(!file.exists(patch_out), "Patch output already exists")
      patch <- git_patch(source, result, review$source_path)
    }
    write_new(output, result)
    if (!is.null(patch)) write_new(patch_out, patch)
    if (!is.null(patch_out) && is.null(patch)) cat("Git unavailable; no approved patch generated.\n")
    cat("Reviewed copy:", output, "; original unchanged.\n")
  } else stop(paste("Unknown command:", cmd), call. = FALSE)
}
cli_main(main)
