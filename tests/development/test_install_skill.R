# Run from the plain-language project root: Rscript --vanilla tests/development/test_install_skill.R
source("R/install_skill.R")

run_installer_tests <- function() {
  project <- normalizePath(".", winslash = "/")
  sandbox <- tempfile("plain language installation ")
  dir.create(sandbox)
  on.exit(unlink(sandbox, recursive = TRUE), add = TRUE)
  home <- file.path(sandbox, "test home")
  dir.create(home)
  original <- .skill_source(project)
  attribution_files <- c("LICENSE", "CITATION.cff")
  stopifnot(all(attribution_files %in% original$files),
            file.exists(file.path(project, "scripts/install-skill.sh")),
            !"scripts/install-skill.sh" %in% original$files)
  canonical_digest <- tools::md5sum(file.path(project, original$files))
  previous_dist <- list.files(file.path(project, "dist"), recursive = TRUE)

  # Invalid names fail before touching either host directory.
  invalid <- try(install_skill("unknown", project, home), silent = TRUE)
  stopifnot(inherits(invalid, "try-error"), !dir.exists(file.path(home, ".agents")),
            !dir.exists(file.path(home, ".claude")))

  codex <- install_skill("codex", project, home)
  stopifnot(dir.exists(codex[["codex"]]), !dir.exists(file.path(home, ".claude")),
            identical(previous_dist, list.files(file.path(project, "dist"), recursive = TRUE)))
  installed <- install_skill(c("claude", "codex"), project, home)
  stopifnot(identical(names(installed), c("claude", "codex")))
  stopifnot(file.exists(file.path(installed[["codex"]], "agents/openai.yaml")),
            !dir.exists(file.path(installed[["claude"]], "agents")))
  for (target in installed) {
    stopifnot(all(file.exists(file.path(target, attribution_files))),
              identical(unname(tools::md5sum(file.path(project, attribution_files))),
                        unname(tools::md5sum(file.path(target, attribution_files)))))
    stopifnot(!file.exists(file.path(target, "scripts/install-skill.sh")),
              !dir.exists(file.path(target, "R")),
              !dir.exists(file.path(target, "tests/development")),
              !file.exists(file.path(target, "plain-language.Rproj")))
  }
  code_files <- original$files[!startsWith(original$files, "agents/") &
                                 original$files != "SKILL.md"]
  stopifnot(identical(unname(tools::md5sum(file.path(installed[["codex"]], code_files))),
                      unname(tools::md5sum(file.path(installed[["claude"]], code_files)))))
  codex_skill <- readLines(file.path(installed[["codex"]], "SKILL.md"), warn = FALSE)
  claude_skill <- readLines(file.path(installed[["claude"]], "SKILL.md"), warn = FALSE)
  stopifnot(!any(codex_skill == "disable-model-invocation: true"),
            sum(claude_skill == "disable-model-invocation: true") == 1L,
            identical(codex_skill, claude_skill[claude_skill != "disable-model-invocation: true"]))

  # Reinstalling preserves the previous installation outside skill discovery.
  writeLines("user change", file.path(installed[["codex"]], "local-note.md"))
  install_skill("codex", project, home)
  backups <- list.dirs(file.path(home, ".agents/skill-backups"), recursive = FALSE, full.names = TRUE)
  stopifnot(!file.exists(file.path(installed[["codex"]], "local-note.md")),
            any(file.exists(file.path(backups, "local-note.md"))))
  stopifnot(identical(canonical_digest, tools::md5sum(file.path(project, original$files))))

  if (nzchar(Sys.which(Sys.getenv("R_ZIPCMD", "zip")))) {
    output_dir <- file.path(sandbox, "release archives")
    archives <- build_skill(c("claude", "codex"), project, output_dir)
    stopifnot(all(file.exists(archives)))
    for (agent in names(archives)) {
      unpacked <- file.path(sandbox, paste0("unpacked-", agent))
      dir.create(unpacked)
      utils::unzip(archives[[agent]], exdir = unpacked)
      actual <- list.files(file.path(unpacked, "plain-language"), recursive = TRUE)
      expected <- list.files(installed[[agent]], recursive = TRUE)
      stopifnot(all(attribution_files %in% actual), identical(actual, expected),
                identical(unname(tools::md5sum(file.path(unpacked, "plain-language", actual))),
                          unname(tools::md5sum(file.path(installed[[agent]], expected)))))
    }
    first <- tools::md5sum(archives)
    stopifnot(identical(first, tools::md5sum(build_skill(c("claude", "codex"), project, output_dir))))
  } else {
    message("ZIP checks skipped because zip is unavailable.")
  }
  message("Installer checks passed.")
}

run_installer_tests()
