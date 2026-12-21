# Shared CLI and byte-safe I/O for the experimental R backend.
check <- function(ok, message) {
  if (!isTRUE(ok)) stop(message, call. = FALSE)
  invisible(TRUE)
}

need_packages <- function(packages) {
  missing <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
  check(!length(missing), paste0("Missing R packages: ", paste(missing, collapse = ", "),
    ". Install explicitly before using the R backend."))
}

read_text <- function(path) {
  check(file.exists(path) && !dir.exists(path), paste("Not a file:", path))
  con <- file(path, "rb")
  on.exit(close(con))
  bytes <- readBin(con, "raw", n = file.info(path)$size)
  check(!any(bytes == as.raw(0)), "Embedded NUL is not supported by R strings")
  text <- rawToChar(bytes)
  Encoding(text) <- "UTF-8"
  check(!is.na(iconv(text, from = "UTF-8", to = "UTF-8", sub = NA)), "Invalid UTF-8")
  text
}

# Publish a complete new file using an atomic hard link, never truncate an
# existing destination. Fail closed on filesystems without hard-link support.
write_new <- function(path, text) {
  parent <- dirname(path)
  check(dir.exists(parent), paste("Output directory does not exist:", parent))
  check(!file.exists(path) && !dir.exists(path), paste("Output already exists:", path))
  tmp <- tempfile(".plain-language-", tmpdir = parent)
  on.exit(unlink(tmp), add = TRUE)
  con <- file(tmp, "wb")
  tryCatch(writeBin(charToRaw(enc2utf8(text)), con), finally = close(con))
  check(suppressWarnings(file.link(tmp, path)),
    paste("Cannot publish new file (destination exists or hard links unsupported):", path))
  invisible(path)
}

read_json <- function(path) {
  jsonlite::parse_json(read_text(path), simplifyVector = FALSE)
}

# Match Python's compact ensure_ascii=False JSON for schema-v1 values.
# Floating-point extension metadata is intentionally rejected: jsonlite and
# Python need not preserve the same lexical representation of those numbers.
json_string <- function(x) {
  check(is.character(x) && length(x) == 1L && !is.na(x), "Invalid JSON string")
  cp <- utf8ToInt(enc2utf8(x))
  check(!anyNA(cp), "Invalid UTF-8 string")
  out <- intToUtf8(cp, multiple = TRUE)
  special <- which(cp < 32L | cp %in% c(34L, 92L))
  for (i in special) {
    out[i] <- switch(as.character(cp[i]),
      `8` = "\\b", `9` = "\\t", `10` = "\\n", `12` = "\\f", `13` = "\\r",
      `34` = '\\"', `92` = "\\\\", sprintf("\\u%04x", cp[i]))
  }
  paste0('"', paste0(out, collapse = ""), '"')
}

is_object <- function(x) is.list(x) && !is.null(names(x))
is_array <- function(x) is.list(x) && is.null(names(x))
get_field <- function(x, key, default = NULL) {
  if (key %in% names(x)) x[[key, exact = TRUE]] else default
}

canonical_json <- function(x) {
  if (is.null(x)) return("null")
  if (is_object(x)) {
    keys <- enc2utf8(names(x))
    check(!anyDuplicated(keys), "Duplicate JSON object keys")
    ix <- order(keys, method = "radix")
    pairs <- vapply(ix, function(i) paste0(json_string(keys[i]), ":", canonical_json(x[[i]])), "")
    return(paste0("{", paste(pairs, collapse = ","), "}"))
  }
  if (is_array(x)) return(paste0("[", paste(vapply(x, canonical_json, ""), collapse = ","), "]"))
  check(length(x) == 1L && !is.na(x), "Unsupported JSON value")
  if (is.character(x)) return(json_string(x))
  if (is.logical(x)) return(if (x) "true" else "false")
  if (is.integer(x)) return(as.character(x))
  stop("Unsupported numeric metadata: schema-v1 R backend accepts JSON integers only; use Python for floating-point or large-integer extensions", call. = FALSE)
}

# Exact CLI options, including --key=value and -- to end option parsing.
parse_cli <- function(args, values = character(), flags = character()) {
  pos <- character(); opts <- list(); i <- 1L; literal <- FALSE
  while (i <= length(args)) {
    a <- args[i]
    if (!literal && a == "--") {
      literal <- TRUE
    } else if (!literal && startsWith(a, "--")) {
      key <- sub("=.*$", "", a)
      check(key %in% c(values, flags), paste("Unknown option:", key))
      check(!key %in% names(opts), paste("Repeated option:", key))
      if (key %in% flags) {
        check(a == key, paste("Flag takes no value:", key)); opts[[key]] <- TRUE
      } else if (a != key) {
        opts[[key]] <- substring(a, nchar(key) + 2L)
      } else {
        i <- i + 1L
        check(i <= length(args) && !startsWith(args[i], "--"), paste("Missing value:", key))
        opts[[key]] <- args[i]
      }
    } else {
      pos <- c(pos, a)
    }
    i <- i + 1L
  }
  list(pos = pos, opts = opts)
}

required_opt <- function(parsed, key) {
  value <- parsed$opts[[key]]
  check(!is.null(value) && nzchar(value), paste("Required option:", key))
  value
}

cli_main <- function(main) {
  tryCatch(main(commandArgs(trailingOnly = TRUE)), error = function(e) {
    cat("Error: ", conditionMessage(e), "\n", sep = "", file = stderr())
    quit(save = "no", status = 1L)
  })
}
