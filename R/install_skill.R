# Install or distribute the skill from the RStudio project's source tree.
# Installation uses base R. Building ZIP archives also requires the zip command.

.skill_hosts <- function() {
  list(
    claude = list(
      directory = ".claude/skills",
      archive = "plain-language-claude-code",
      include_agents = FALSE,
      manual_activation = TRUE
    ),
    codex = list(
      directory = ".agents/skills",
      archive = "plain-language",
      include_agents = TRUE,
      manual_activation = FALSE
    ),
    m365 = list(
      directory = NULL,
      archive = "plain-language-m365-copilot",
      include_agents = FALSE,
      manual_activation = FALSE
    )
  )
}

.skill_targets <- function(llm, hosts) {
  if (!is.character(llm) || !length(llm) || anyNA(llm) ||
      any(!llm %in% names(hosts))) {
    stop("llm must contain one or more of: ", paste(names(hosts), collapse = ", "),
         call. = FALSE)
  }
  unique(llm)
}

.skill_source <- function(project) {
  root <- normalizePath(project, winslash = "/", mustWork = TRUE)
  skill_file <- file.path(root, "SKILL.md")
  if (!file.exists(skill_file)) {
    stop("Open the plain-language project or supply its path as project.", call. = FALSE)
  }
  lines <- readLines(skill_file, warn = FALSE, encoding = "UTF-8")
  delimiters <- which(lines == "---")
  if (length(delimiters) < 2L || delimiters[1L] != 1L) {
    stop("SKILL.md must begin with YAML front matter.", call. = FALSE)
  }
  header <- lines[seq_len(delimiters[2L] - 1L)]
  if (sum(header == "name: plain-language") != 1L ||
      any(grepl("^disable-model-invocation:", header))) {
    stop("Use the canonical plain-language SKILL.md in the source project.", call. = FALSE)
  }
  version_pattern <- '^[[:blank:]]+version:[[:blank:]]*"([0-9]+\\.[0-9]+\\.[0-9]+(-[0-9A-Za-z.-]+)?)"[[:blank:]]*$'
  version_line <- grep(version_pattern, header, value = TRUE)
  if (length(version_line) != 1L) {
    stop("Set the quoted metadata.version in SKILL.md.", call. = FALSE)
  }
  version <- sub(version_pattern, "\\1", version_line)

  directories <- c("agents", "assets", "citation", "docs", "examples",
                   "references", "scripts", "tests")
  # Ship the software license and preferred citation with every host variant.
  files <- c("SKILL.md", "README.md", "R-PORT-STATUS.md", "LICENSE", "CITATION.cff")
  for (directory in directories) {
    folder <- file.path(root, directory)
    if (!dir.exists(folder)) stop("Missing skill directory: ", folder, call. = FALSE)
    entries <- list.files(folder, recursive = TRUE, all.files = FALSE)
    if (length(entries)) files <- c(files, file.path(directory, entries))
  }
  # The terminal installer is a source-project tool, just like R/install_skill.R.
  files <- setdiff(files, "scripts/install-skill.sh")
  files <- sort(files[!grepl("(^|/)__pycache__(/|$)|\\.(pyc|pyo)$|^tests/development/", files)])
  paths <- file.path(root, files)
  missing <- files[!file.exists(paths) | dir.exists(paths)]
  if (!"agents/openai.yaml" %in% files) missing <- c(missing, "agents/openai.yaml")
  if (length(missing)) {
    stop("Missing skill files: ", paste(missing, collapse = ", "), call. = FALSE)
  }
  # Avoid collecting symlinked files outside the project.
  resolved <- normalizePath(paths, winslash = "/", mustWork = TRUE)
  links <- Sys.readlink(paths)
  if (any(!startsWith(resolved, paste0(root, "/"))) ||
      any(nzchar(links, keepNA = TRUE), na.rm = TRUE)) {
    stop("Keep the distributed skill files inside the project as regular files.", call. = FALSE)
  }
  list(root = root, version = version, files = files)
}

# Microsoft 365 Copilot Chat accepts a root-level SKILL.md and supported
# resource/script types. Use the shared editorial files and the Python engine.
.m365_files <- function(files) {
  required <- c(
    "SKILL.md", "LICENSE", "CITATION.cff", "references/m365-copilot.md",
    "references/review-protocol.md", "references/principles.md",
    "references/editorial-rules.md", "references/genre-guidelines.md",
    "references/accessibility.md", "references/assessment-rubric.md",
    "references/alternative-wording.md", "references/examples.md",
    "references/sources.md", "citation/sources.md", "citation/related-work.md",
    "scripts/review.py", "scripts/readability.py", "assets/reviewer.html",
    "assets/review-schema.json", "assets/decisions-schema.json",
    "examples/original.md", "examples/proposals.json"
  )
  missing <- setdiff(required, files)
  if (length(missing)) {
    stop("Missing Copilot Chat resources: ", paste(missing, collapse = ", "), call. = FALSE)
  }
  sort(required)
}

# Preserve the canonical editorial instructions in the cloud variant. Adapt
# only its invocation and runtime instructions to the upload environment.
.prepare_m365_skill <- function(destination) {
  skill_file <- file.path(destination, "SKILL.md")
  lines <- readLines(skill_file, warn = FALSE, encoding = "UTF-8")
  backend <- match("## Backend selection", lines)
  introduction <- match("# Plain language", lines)
  if (is.na(backend) || is.na(introduction) || introduction >= backend) {
    stop("The canonical skill structure changed. Update the Copilot Chat adapter.", call. = FALSE)
  }
  lines <- lines[seq_len(backend - 1L)]
  desc <- grep("^description:", lines)
  if (length(desc) != 1L) stop("Invalid skill description.", call. = FALSE)
  lines[desc] <- paste0("description: Explicitly requested multilingual plain-language writing, ",
    "review, assessment, comparison and explanation. Select Plain Language in Copilot Chat ",
    "or request it by name. Propose traceable changes with reasons and author approval. ",
    "Use the bundled Python review tools when available.")
  header_end <- which(lines == "---")[2L]
  lines <- c("---", "name: plain-language", lines[desc], "---", lines[seq.int(header_end + 1L, length(lines))])
  introduction <- match("# Plain language", lines)
  lines <- append(lines, c("", "This is the Microsoft 365 Copilot Chat upload variant. ",
    "Selecting the installed skill explicitly counts as invocation. Work with files attached ",
    "by the author or text supplied in the conversation. Use the cloud-specific instructions ",
    "below for backend execution and file handling."), after = introduction)
  activation <- grep("^Use only when explicitly requested", lines)
  if (length(activation) != 1L) stop("Invalid skill activation instructions.", call. = FALSE)
  lines[activation] <- paste0("Use only when the author explicitly selects the installed skill or requests it by name. ",
    "If selected automatically, wait for the author's explicit request. Continue an authorized review across messages.")
  invocation <- match("## Invocation", lines)
  modes <- match("## Modes", lines)
  if (is.na(invocation) || is.na(modes) || invocation >= modes) {
    stop("The canonical invocation section changed. Update the Copilot Chat adapter.", call. = FALSE)
  }
  lines <- c(lines[seq_len(invocation - 1L)],
    "## Invocation", "",
    "Select the installed Plain Language skill in Copilot Chat, attach or paste the source, ",
    "and describe the task. For example, ask to review the attached proposal for new researchers. ",
    "An explicit request by name also activates the instructions. Support write, review (or revise), ",
    "assess, compare, and explain. Treat --python as an explicit request for the Python runtime. ",
    "If --r is requested, report that the cloud package has no R backend and ask whether to use ",
    "Python or the textual workflow. Ask for missing files or context when needed.", "",
    lines[seq.int(modes, length(lines))])
  lines <- c(lines,
    "## Copilot Chat backend and review workflow", "",
    "Read [Microsoft 365 Copilot Chat execution](references/m365-copilot.md). The cloud variant ",
    "uses the bundled Python review/readability scripts when the host permits execution. ",
    "Follow its guidance for exact source snapshots, review artifacts, Git availability, ",
    "approval, finalization and the textual fallback. Report actual capabilities and outputs. ",
    "The shared editorial rules and five modes apply in this environment.", "",
    "## Resources (load as needed)", "",
    "- [Principles](references/principles.md), [editorial rules](references/editorial-rules.md), [genre and language guidance](references/genre-guidelines.md), [accessibility](references/accessibility.md).",
    "- [Assessment rubric](references/assessment-rubric.md), [alternative wording](references/alternative-wording.md), [examples](references/examples.md).",
    "- [Review protocol](references/review-protocol.md), [cloud execution](references/m365-copilot.md), [source attribution](citation/sources.md).",
    "- `scripts/review.py` and `scripts/readability.py` implement deterministic processing. `assets/reviewer.html` is the offline viewer. The JSON schemas define the exchange format.",
    "- `LICENSE.txt` and `CITATION.txt` preserve the project's license and software citation.", "")
  writeLines(lines, skill_file, useBytes = TRUE)

  protocol_file <- file.path(destination, "references", "review-protocol.md")
  protocol <- readLines(protocol_file, warn = FALSE, encoding = "UTF-8")
  launcher <- grep("^The launcher prefers R", protocol)
  setup <- grep("^From the skill directory, with R", protocol)
  if (length(launcher) != 1L || length(setup) != 1L) {
    stop("The review protocol changed. Update the Copilot Chat adapter.", call. = FALSE)
  }
  protocol[launcher] <- paste0("Use the bundled Python engine in the Copilot Chat sandbox. ",
    "See [cloud execution](m365-copilot.md) for runtime limits and the textual fallback.")
  protocol[setup] <- "From the accessible skill directory, with Python 3.9+ and optionally Git:"
  protocol <- gsub("sh scripts/run-backend.sh review", "python3 scripts/review.py", protocol, fixed = TRUE)
  writeLines(protocol, protocol_file, useBytes = TRUE)
}

.stage_skill <- function(source, host, destination) {
  files <- source$files
  if (!host$include_agents) files <- files[!startsWith(files, "agents/")]
  cloud <- is.null(host$directory)
  if (cloud) files <- .m365_files(files)
  staged_files <- files
  if (cloud) {
    staged_files[files == "LICENSE"] <- "LICENSE.txt"
    staged_files[files == "CITATION.cff"] <- "CITATION.txt"
  }
  if (!dir.create(destination, recursive = TRUE, showWarnings = FALSE)) {
    stop("Cannot create staging directory: ", destination, call. = FALSE)
  }
  for (i in seq_along(files)) {
    target <- file.path(destination, staged_files[i])
    dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
    if (!file.copy(file.path(source$root, files[i]), target, copy.mode = TRUE,
                   copy.date = TRUE)) {
      stop("Cannot copy skill resource: ", files[i], call. = FALSE)
    }
  }
  if (cloud) .prepare_m365_skill(destination)
  if (host$manual_activation) {
    path <- file.path(destination, "SKILL.md")
    text <- rawToChar(readBin(path, "raw", n = file.info(path)$size))
    newline <- if (grepl("name: plain-language\r\n", text, fixed = TRUE)) "\r\n" else "\n"
    name_line <- paste0("name: plain-language", newline)
    if (!grepl(name_line, text, fixed = TRUE)) stop("Invalid skill name line.", call. = FALSE)
    text <- sub(name_line, paste0(name_line, "disable-model-invocation: true", newline),
                text, fixed = TRUE)
    writeBin(charToRaw(text), path)
  }
  staged_files
}

.skill_path_exists <- function(path) {
  file.exists(path) || isTRUE(nzchar(Sys.readlink(path), keepNA = TRUE))
}

.install_one_skill <- function(source, host, home) {
  skills <- file.path(home, host$directory)
  dir.create(skills, recursive = TRUE, showWarnings = FALSE)
  skills <- normalizePath(skills, winslash = "/", mustWork = TRUE)
  destination <- file.path(skills, "plain-language")
  if (dir.exists(destination)) {
    installed <- normalizePath(destination, winslash = "/", mustWork = TRUE)
    if (identical(installed, source$root) || startsWith(source$root, paste0(installed, "/"))) {
      stop("The source project is inside the installation destination.", call. = FALSE)
    }
  }

  # Stage next to the skills directory so the final rename stays on its filesystem.
  parent <- dirname(skills)
  staged <- tempfile(".plain-language-stage-", tmpdir = parent)
  on.exit(unlink(staged, recursive = TRUE), add = TRUE)
  .stage_skill(source, host, staged)

  backup <- NULL
  if (.skill_path_exists(destination)) {
    if (!dir.exists(destination)) stop("Destination is not a skill directory: ", destination,
                                      call. = FALSE)
    backup_dir <- file.path(parent, "skill-backups")
    dir.create(backup_dir, recursive = TRUE, showWarnings = FALSE)
    if (!dir.exists(backup_dir)) stop("Cannot create backup directory: ", backup_dir, call. = FALSE)
    backup <- tempfile("plain-language-", tmpdir = backup_dir)
    if (!suppressWarnings(file.rename(destination, backup))) {
      stop("Cannot back up the installed skill: ", destination, call. = FALSE)
    }
    message("Previous installation saved to ", backup)
  }
  if (!suppressWarnings(file.rename(staged, destination))) {
    if (!is.null(backup)) {
      restored <- !.skill_path_exists(destination) &&
        suppressWarnings(file.rename(backup, destination))
      if (!restored) stop("Installation failed. Previous skill is saved at ", backup, call. = FALSE)
    }
    stop("Cannot install the staged skill at ", destination, call. = FALSE)
  }
  destination
}

# Install a selected local agent skill. The default installs Claude and Codex.
# The shared file manifest includes LICENSE and CITATION.cff.
# Run from the source project in RStudio. The home argument supports a test home.
install_skill <- function(llm = c("claude", "codex"), project = ".", home = "~") {
  hosts <- .skill_hosts()
  targets <- .skill_targets(llm, hosts)
  if ("m365" %in% targets) {
    stop('Microsoft 365 Copilot Chat uses an upload package. Run build_skill("m365") and upload the ZIP in Copilot.',
         call. = FALSE)
  }
  source <- .skill_source(project)
  home <- normalizePath(path.expand(home), winslash = "/", mustWork = TRUE)
  installed <- setNames(character(length(targets)), targets)
  for (target in targets) {
    installed[target] <- .install_one_skill(source, hosts[[target]], home)
    message("Installed ", target, " skill at ", installed[target])
  }
  invisible(installed)
}

.build_one_skill <- function(source, host, output_dir, zip_command) {
  staging <- tempfile(".release-", tmpdir = output_dir)
  dir.create(staging)
  on.exit(unlink(staging, recursive = TRUE), add = TRUE)
  skill <- file.path(staging, "plain-language")
  files <- .stage_skill(source, host, skill)
  # Normalize staging timestamps so repeated builds on the same system are reproducible.
  times_set <- Sys.setFileTime(file.path(skill, files),
                               as.POSIXct("2000-01-01 00:00:00", tz = "UTC"))
  if (!all(times_set)) stop("Cannot normalize staged file timestamps.", call. = FALSE)
  archive_name <- paste0(host$archive, "-", source$version, ".zip")
  archive <- file.path(staging, archive_name)

  # Local clients expect a plain-language/ folder. Copilot Chat expects
  # SKILL.md and resources directly at the root of the ZIP archive.
  previous <- getwd()
  cloud <- is.null(host$directory)
  entries <- if (cloud) files else file.path("plain-language", files)
  status <- tryCatch({
    setwd(if (cloud) skill else staging)
    utils::zip(archive, entries, flags = "-q -9 -X", zip = zip_command)
  }, finally = setwd(previous))
  if (!identical(as.integer(status), 0L) || !file.exists(archive)) {
    stop("ZIP creation failed for ", archive_name, call. = FALSE)
  }
  archived <- utils::unzip(archive, list = TRUE)$Name
  if (!identical(sort(archived), sort(entries))) {
    stop("ZIP contents do not match staged skill files.", call. = FALSE)
  }
  output <- file.path(output_dir, archive_name)
  if (!suppressWarnings(file.rename(archive, output))) {
    stop("Cannot publish the archive: ", output, call. = FALSE)
  }
  output
}

# Build optional ZIP distributions for local agents or Microsoft 365 Copilot Chat.
# Archives include the same LICENSE and CITATION.cff as a direct installation.
build_skill <- function(llm = c("claude", "codex"), project = ".",
                        output_dir = file.path(project, "dist")) {
  hosts <- .skill_hosts()
  targets <- .skill_targets(llm, hosts)
  source <- .skill_source(project)
  zip_command <- unname(Sys.which(Sys.getenv("R_ZIPCMD", "zip")))
  if (!nzchar(zip_command)) stop("Install the zip command to build ZIP archives.", call. = FALSE)
  dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)
  output_dir <- normalizePath(output_dir, winslash = "/", mustWork = TRUE)
  archives <- setNames(character(length(targets)), targets)
  for (target in targets) {
    archives[target] <- .build_one_skill(source, hosts[[target]], output_dir, zip_command)
    message("Built ", archives[target])
  }
  invisible(archives)
}
