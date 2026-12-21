#!/usr/bin/env Rscript
# Experimental R port of readability.py. Approximate metrics, not objectives.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
source(file.path(dirname(normalizePath(script, mustWork = TRUE)), "common.R"), encoding = "UTF-8")

prose <- function(text) {
  replace <- stringi::stri_replace_all_regex
  text <- replace(text, "(?s)\\A---\\s*\\n.*?\\n---\\s*\\n", "")
  text <- replace(text, "(?ms)^\\s*(```|~~~).*?\\n.*?^\\s*\\1[^\\n]*", "")
  text <- replace(text, "`[^`\\n]+`", " ")
  text <- replace(text, "!?\\[([^\\]]*)\\]\\([^\\n)]*\\)", "$1")
  text <- replace(text, "https?://\\S+", " ")
  text <- replace(text, "(?m)^\\s*(?:#{1,6}\\s+|[-*+]\\s+|\\d+[.)]\\s+|>\\s*)", "")
  stringi::stri_trim_both(text)
}
syllables <- function(words) {
  w <- stringi::stri_trans_tolower(words, locale = "en")
  w <- stringi::stri_replace_all_regex(w, "^['’]+|['’]+$", "")
  n <- stringi::stri_count_regex(w, "[aeiouy]+")
  pmax(1L, n - as.integer(endsWith(w, "e") & !endsWith(w, "le") & !endsWith(w, "ye") & n > 1L))
}
metrics <- function(text, language) {
  clean <- prose(text)
  # Python's Unicode word class minus decimal digits and underscore.
  letter <- "[\\p{L}\\p{Nl}\\p{No}]"
  words <- stringi::stri_extract_all_regex(clean, paste0(letter, "+(?:['’]", letter, "+)*"), omit_no_match = TRUE)[[1L]]
  normalized <- stringi::stri_replace_all_regex(clean, "(?i)\\b(Mr|Mrs|Ms|Dr|Prof|vs|etc|Fig)\\.", "$1")
  normalized <- stringi::stri_replace_all_regex(normalized, "(?<=\\d)\\.(?=\\d)", "")
  sentences <- stringi::stri_split_regex(normalized, "[.!?]+(?:[\"”’')\\]]*)\\s*")[[1L]]
  paragraphs <- stringi::stri_split_regex(clean, "\\n\\s*\\n")[[1L]]
  w <- length(words); s <- sum(stringi::stri_detect_regex(sentences, letter)); p <- sum(stringi::stri_detect_regex(paragraphs, letter))
  english <- strsplit(tolower(language), "-", fixed = TRUE)[[1L]][1L] == "en"
  out <- list(language = language, method = "heuristic Markdown stripping and tokenization; English syllable approximation",
    words_approx = w, sentences_approx = s, paragraphs_approx = p,
    mean_words_per_sentence = if (s) round(w/s, 2) else NULL,
    mean_words_per_paragraph = if (p) round(w/p, 2) else NULL,
    flesch_reading_ease_approx = NULL, flesch_kincaid_grade_approx = NULL,
    warnings = list("Not a validated Markdown parser or measure of actual comprehension. Code, abbreviations, headings, lists, and technical terms may distort counts."))
  if (!isTRUE(english)) {
    out$warnings <- c(out$warnings, list("English formulas disabled for this language. Token counts may also be unsuitable for its writing system."))
  } else if (w && s) {
    y <- sum(syllables(words))
    out$flesch_reading_ease_approx <- round(206.835 - 1.015*w/s - 84.6*y/w, 2)
    out$flesch_kincaid_grade_approx <- round(0.39*w/s + 11.8*y/w - 15.59, 2)
    if (w < 100L) out$warnings <- c(out$warnings, list("Short sample: formula estimates are particularly unstable."))
  }
  out
}
main <- function(args) {
  if (!length(args) || any(args %in% c("--help", "-h"))) {
    cat("Usage: Rscript --vanilla scripts/readability.R ORIGINAL [SUGGESTED] --language LANG\n"); return(invisible(NULL))
  }
  need_packages(c("jsonlite", "stringi"))
  if (identical(args, "--check-deps")) { cat("R readability dependencies available.\n"); return(invisible(NULL)) }
  p <- parse_cli(args, "--language"); language <- required_opt(p, "--language")
  check(length(p$pos) %in% c(1L, 2L), "Expected ORIGINAL [SUGGESTED]")
  # Python readability uses universal newline translation (review.R does not).
  read_prose <- function(path) stringi::stri_replace_all_regex(read_text(path), "\\r\\n?", "\n")
  result <- list(original = metrics(read_prose(p$pos[1L]), language))
  if (length(p$pos) == 2L) result$suggested <- metrics(read_prose(p$pos[2L]), language)
  cat(jsonlite::toJSON(result, auto_unbox = TRUE, null = "null", digits = NA, pretty = TRUE), "\n", sep = "")
}
cli_main(main)
