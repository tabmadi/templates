#!/usr/bin/env bash
# Compares the shared files of every template on the Nix baseline with github-project-template,
# the source of the convention. A template without flake.nix is not on the baseline, so it is skipped.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE="$ROOT/templates/github-project-template"

# Files that every template holds unchanged: the shared-file list of the source, which its projects also keep, plus the files
# that a template keeps and a project rewrites.
mapfile -t SHARED < <(grep -v -e '^#' -e '^$' "$SOURCE/template/shared.txt")
SHARED+=(LICENSE .github/SECURITY.md template/shared.txt)

# A platform keeps its long form of ADR-0001. Its section of shared terms still matches the source.
# A platform also keeps a long form of some base ADRs. Each holds every rule line of the base ADR, word for word.
declare -A LONG_FORM=(
  [sovereign-platform-template]="docs/adr/0002-tool-adoption.md docs/adr/0112-release-and-versioning.md docs/adr/0202-secrets.md docs/adr/0203-policy-enforcement.md docs/adr/0602-behaviour-requirements.md docs/adr/0701-product-design-and-discovery.md"
  [nextjs-mvp-template]="docs/adr/0112-release-and-versioning.md docs/adr/0203-policy-enforcement.md docs/adr/0602-behaviour-requirements.md"
)
PLATFORM=(nextjs-mvp-template sovereign-platform-template)
ADR_0001=docs/adr/0001-documentation-conventions.md
# A platform can add its own package rules and custom managers to the Renovate config, such as a hold on a major
# that its stack cannot take yet. Without those additions, the file still matches the source.
RENOVATE=.github/renovate.json
# A template can add its own lines after the shared lines of .gitattributes, such as a Linguist rule for a file that
# only its stack generates.
GITATTRIBUTES=.gitattributes
# Each repo states its own security standing in one section of SECURITY.md. The rest of the file matches the source.
SECURITY=.github/SECURITY.md
# agent-template shares the agent layer too, so its shared-file list is the list of the source plus these lines.
AGENT_SHARED=(docs/adr/0800-agent-workflow.md docs/agent-session.md)
# Sovereign runs Renovate for GitHub and Forgejo, with its own groups, per its ADR-0117.
OWN_RENOVATE_RUN=(.config/renovate-global.json .github/workflows/renovate.yml)

# Prints a Renovate config without the package rules that the source does not have, and without custom managers.
renovate_shared() {
  jq -S --slurpfile src "$SOURCE/$RENOVATE" \
    '.packageRules |= map(select(. as $r | $src[0].packageRules | index([$r]))) | del(.customManagers)' "$1"
}

# Prints a SECURITY.md without its section of security standing.
without_standing() {
  awk '/^## Security standing$/ { skip = 1; next } skip && /^## / { skip = 0 } !skip' "$1"
}

# Prints the section of shared terms of an ADR-0001: from its heading to the next heading.
shared_terms() {
  awk '/^### Shared terms$/ { on = 1 } on && /^##/ && !/^### Shared terms$/ { exit } on' "$1"
}

# Prints each rule line of the base ADR $1 that the long form $2 does not hold.
missing_rules() {
  local line
  while IFS= read -r line; do
    grep -qxF -- "$line" "$2" || echo "$line"
  done < <(awk '/^## Rules$/ { on = 1; next } on && /^- /' "$1")
}

drift=0
checked=0
for repo in "$ROOT"/templates/*; do
  name="${repo#"$ROOT"/}"
  [[ "$repo" == "$SOURCE" || ! -f "$repo/flake.nix" ]] && continue
  platform=0
  for p in "${PLATFORM[@]}"; do [[ "$name" == "templates/$p" ]] && platform=1; done
  for f in "${SHARED[@]}"; do
    if [[ " ${LONG_FORM[${name#templates/}]:-} " == *" $f "* ]]; then
      if [[ -n "$(missing_rules "$SOURCE/$f" "$repo/$f")" ]]; then
        echo "$name: $f does not hold every rule of the base ADR"
        drift=1
      fi
      continue
    fi
    if [[ "$name" == "templates/sovereign-platform-template" && " ${OWN_RENOVATE_RUN[*]} " == *" $f "* ]]; then
      [[ -f "$repo/$f" ]] || { echo "$name: $f is missing"; drift=1; }
      continue
    fi
    if [[ $platform -eq 1 && "$f" == "$ADR_0001" ]]; then
      if [[ "$(shared_terms "$SOURCE/$f")" != "$(shared_terms "$repo/$f")" ]]; then
        echo "$name: the shared terms of $f differ from github-project-template"
        drift=1
      fi
      continue
    fi
    if [[ $platform -eq 1 && "$f" == "$RENOVATE" && -f "$repo/$f" ]]; then
      if [[ "$(renovate_shared "$SOURCE/$f")" != "$(renovate_shared "$repo/$f")" ]]; then
        echo "$name: $f, without its own package rules, differs from github-project-template"
        drift=1
      fi
      continue
    fi
    if [[ "$f" == "$SECURITY" && -f "$repo/$f" ]]; then
      if [[ "$(without_standing "$SOURCE/$f")" != "$(without_standing "$repo/$f")" ]]; then
        echo "$name: $f, without its security standing, differs from github-project-template"
        drift=1
      fi
      continue
    fi
    if [[ "$f" == "$GITATTRIBUTES" && -f "$repo/$f" ]]; then
      if [[ "$(head -n "$(wc -l <"$SOURCE/$f")" "$repo/$f")" != "$(cat "$SOURCE/$f")" ]]; then
        echo "$name: $f does not start with the lines of github-project-template"
        drift=1
      fi
      continue
    fi
    if [[ "$name" == "templates/agent-template" && "$f" == template/shared.txt ]]; then
      if [[ "$({ cat "$SOURCE/$f"; printf '%s\n' "${AGENT_SHARED[@]}"; } | grep -v -e '^#' -e '^$' | sort)" != "$(grep -v -e '^#' -e '^$' "$repo/$f" | sort)" ]]; then
        echo "$name: $f is not the list of github-project-template plus the agent layer"
        drift=1
      fi
      continue
    fi
    if [[ ! -f "$repo/$f" ]]; then
      echo "$name: $f is missing"
      drift=1
    elif ! cmp -s "$SOURCE/$f" "$repo/$f"; then
      echo "$name: $f differs from github-project-template"
      drift=1
    fi
  done
  checked=$((checked + 1))
done

# The tools are not templates, but they carry the same issue forms, pull request template, and labels.
for repo in "$ROOT"/tools/*; do
  for f in .github/ISSUE_TEMPLATE/bug_report.yml .github/ISSUE_TEMPLATE/chore.yml \
    .github/ISSUE_TEMPLATE/feature_request.yml .github/PULL_REQUEST_TEMPLATE.md .github/labels.yml; do
    if ! cmp -s "$SOURCE/$f" "$repo/$f"; then
      echo "${repo#"$ROOT"/}: $f differs from github-project-template"
      drift=1
    fi
  done
done

# agent-template is python-template with the agent layer added. Every other file matches python-template, except
# the files that carry the name of the template, and the security standing, whose agent row applies.
PYTHON="$ROOT/templates/python-template"
AGENT="$ROOT/templates/agent-template"
OWN_FILES=(AGENTS.md README.md .gitignore flake.nix flake.lock pyproject.toml uv.lock docs/adr/README.md
  template/AGENTS.md template/adr/0000-template-contract.md template/scope.nix template/shared.txt
  docs/reference/security-standing.md)
if [[ -d "$AGENT" ]]; then
  while IFS= read -r f; do
    [[ " ${OWN_FILES[*]} " == *" $f "* ]] && continue
    if [[ ! -f "$AGENT/$f" ]]; then
      echo "templates/agent-template: $f is missing"
      drift=1
    elif [[ "$f" == "$SECURITY" ]]; then
      if [[ "$(without_standing "$PYTHON/$f")" != "$(without_standing "$AGENT/$f")" ]]; then
        echo "templates/agent-template: $f, without its security standing, differs from python-template"
        drift=1
      fi
    elif ! cmp -s "$PYTHON/$f" "$AGENT/$f"; then
      echo "templates/agent-template: $f differs from python-template"
      drift=1
    fi
  done < <(git -C "$PYTHON" ls-files)
fi

if [[ $drift -eq 0 ]]; then
  echo "No drift. Templates checked against github-project-template: $checked."
fi
exit $drift
