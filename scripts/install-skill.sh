#!/bin/sh
# Install Plain Language for Codex, Claude Code, or both from the source project.
set -eu

usage() {
    cat <<'USAGE'
Usage: sh scripts/install-skill.sh [claude | codex | both]
       sh scripts/install-skill.sh claude codex

Installs the selected skill from this project using the R installer.
The default installs Claude Code and Codex.
For Microsoft 365 Copilot Chat, run build_skill("m365") in R and upload the ZIP.
USAGE
}

case "${1-}" in
    -h|--help)
        usage
        exit 0
        ;;
    both)
        if [ "$#" -ne 1 ]; then
            usage >&2
            exit 2
        fi
        set -- claude codex
        ;;
esac

if [ "$#" -eq 0 ]; then
    set -- claude codex
fi

for target in "$@"; do
    case "$target" in
        claude|codex) ;;
        m365)
            printf '%s\n' 'Microsoft 365 Copilot Chat requires a ZIP upload. Run build_skill("m365") in R.' >&2
            exit 2
            ;;
        *)
            printf 'Unknown agent: %s\n' "$target" >&2
            usage >&2
            exit 2
            ;;
    esac
done

# Resolve the project from the script location, independent of the current directory.
project_dir=$(CDPATH= cd "$(dirname "$0")/.." && pwd -P)
if [ ! -f "$project_dir/R/install_skill.R" ]; then
    printf '%s\n' 'Place install-skill.sh in the scripts/ directory of the plain-language source project.' >&2
    exit 1
fi

if ! command -v Rscript >/dev/null 2>&1; then
    printf '%s\n' 'Rscript is required for the project installer. Install R and make Rscript available on PATH.' >&2
    exit 69
fi

# Use the same manifest, host configuration, and backup process as RStudio.
exec Rscript --vanilla -e '
    args <- commandArgs(trailingOnly = TRUE)
    project <- args[[1L]]
    source(file.path(project, "R", "install_skill.R"))
    install_skill(llm = args[-1L], project = project)
' "$project_dir" "$@"
