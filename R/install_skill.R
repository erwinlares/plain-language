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

.stage_skill <- function(source, host, destination) {
  files <- source$files
  if (!host$include_agents) files <- files[!startsWith(files, "agents/")]
  if (!dir.create(destination, recursive = TRUE, showWarnings = FALSE)) {
    stop("Cannot create staging directory: ", destination, call. = FALSE)
  }
  for (relative in files) {
    target <- file.path(destination, relative)
    dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
    if (!file.copy(file.path(source$root, relative), target, copy.mode = TRUE,
                   copy.date = TRUE)) {
      stop("Cannot copy skill resource: ", relative, call. = FALSE)
    }
  }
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
  files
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

# Install an individual agent's skill or install it for both agents.
# The shared file manifest includes LICENSE and CITATION.cff.
# Run from the source project in RStudio. The home argument supports a test home.
install_skill <- function(llm = c("claude", "codex"), project = ".", home = "~") {
  hosts <- .skill_hosts()
  targets <- .skill_targets(llm, hosts)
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

  previous <- getwd()
  entries <- file.path("plain-language", files)
  status <- tryCatch({
    setwd(staging)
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

# Build optional ZIP distributions for sharing. Local installation needs no ZIPs.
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
