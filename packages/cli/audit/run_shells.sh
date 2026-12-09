#!/bin/sh
# Load the generated completion scripts into real shells and check what TAB produces.
#   sh packages/cli/audit/run_shells.sh
# Shells: bash, zsh (zle + compsys via zpty), fish (`complete -C`), PowerShell (`TabExpansion2`),
# Elvish (registered arg-completer called inside an interactive session). A shell that is not
# installed is reported as NOT RUN. Override binaries with FISH=, PWSH=, ELVISH=.
set -u
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
OUT=$(mktemp -d "${TMPDIR:-/tmp}/cli-shells.XXXXXX")
trap 'rm -rf "$OUT"' EXIT
BIN="$OUT/bin"
mkdir -p "$BIN"
pionc build -o "$BIN/pdemo" "$HERE/shell_demo" >/dev/null || { echo "build failed"; exit 1; }
PATH="$BIN:$PATH"; export PATH
fail=0
check() { # label got want
  if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1"; echo "  want: $(printf '%s' "$3" | tr '\n' '|')"; echo "  got:  $(printf '%s' "$2" | tr '\n' '|')"; fail=1; fi
}
gen() { pdemo __gen "$1" "$2" > "$OUT/$1.$2"; }
for sh in bash zsh fish powershell elvish; do gen $sh static; gen $sh dynamic; done
NL='
'
# ---- bash ----
if command -v bash >/dev/null; then
  bash_dyn() { # line words... ; prints COMPREPLY
    bash -c '
      source "$1"; shift
      COMP_LINE="$1"; COMP_POINT=${#COMP_LINE}; shift
      COMP_WORDS=("$@"); COMP_CWORD=$(( $# - 1 ))
      _pdemo_dyn; printf "%s\n" "${COMPREPLY[@]}"' _ "$OUT/bash.dynamic" "$@"
  }
  check "bash dynamic: subcommand prefix" "$(bash_dyn 'pdemo ru' pdemo ru)" "run"
  check "bash dynamic: --color= value (COMP_WORDBREAKS split)" "$(bash_dyn 'pdemo --color=n' pdemo --color = n)" "never"
  check "bash dynamic: positional values with a space" "$(bash_dyn 'pdemo run ' pdemo run '')" "alpha${NL}beta${NL}gamma ray"
  check "bash dynamic: flag prefix" "$(bash_dyn 'pdemo --verb' pdemo --verb)" "--verbose"
  check "bash static: subcommand prefix" "$(bash -c 'source "$1"; COMP_WORDS=(pdemo ru); COMP_CWORD=1; _pdemo; printf "%s\n" "${COMPREPLY[@]}"' _ "$OUT/bash.static")" "run"
else echo "NOT RUN bash (not installed)"; fi
# ---- zsh ----
if command -v zsh >/dev/null; then
  check "zsh dynamic: TAB completes subcommand" "$(zsh -f "$HERE/tools/zsh_tab.zsh" "$OUT/zsh.dynamic" "$BIN" 'pdemo dep')" "pdemo deploy"
  check "zsh dynamic: TAB completes option value" "$(zsh -f "$HERE/tools/zsh_tab.zsh" "$OUT/zsh.dynamic" "$BIN" 'pdemo --color=ne')" "pdemo --color=never"
  printf '%s\n' 'compdef _pdemo pdemo' >> "$OUT/zsh.static"
  check "zsh static: TAB completes subcommand" "$(zsh -f "$HERE/tools/zsh_tab.zsh" "$OUT/zsh.static" "$BIN" 'pdemo dep')" "pdemo deploy"
else echo "NOT RUN zsh (not installed)"; fi
# ---- fish ----
FISH=${FISH:-$(command -v fish || true)}
if [ -n "$FISH" ] && [ -x "$FISH" ]; then
  fishc() { "$FISH" --no-config -c "source $1; complete -C'$2'"; }
  check "fish dynamic: subcommand with description" "$(fishc "$OUT/fish.dynamic" 'pdemo ru')" "run	Run a job"
  check "fish dynamic: option value" "$(fishc "$OUT/fish.dynamic" 'pdemo --color ne')" "never"
  check "fish dynamic: positional values" "$(fishc "$OUT/fish.dynamic" 'pdemo run g')" "gamma ray"
  check "fish static: subcommand" "$(fishc "$OUT/fish.static" 'pdemo dep')" "deploy	Deploy it"
else echo "NOT RUN fish (not installed)"; fi
# ---- PowerShell ----
PWSH=${PWSH:-$(command -v pwsh || true)}
if [ -n "$PWSH" ] && [ -x "$PWSH" ]; then
  psc() { cp "$1" "$1.ps1"; "$PWSH" -NoProfile -NonInteractive -c ". '$1.ps1'; \$r = TabExpansion2 -inputScript '$2' -cursorColumn ${#2}; \$r.CompletionMatches | ForEach-Object { \$_.CompletionText }"; }
  check "powershell static: subcommand" "$(psc "$OUT/powershell.static" 'pdemo ru')" "run"
  check "powershell static: nested subcommand flags" "$(psc "$OUT/powershell.static" 'pdemo run --j')" "--jobs"
  check "powershell dynamic: subcommand" "$(psc "$OUT/powershell.dynamic" 'pdemo ru')" "run"
  check "powershell dynamic: option value" "$(psc "$OUT/powershell.dynamic" 'pdemo --color ne')" "never"
  check "powershell dynamic: value with a space is quoted" "$(psc "$OUT/powershell.dynamic" 'pdemo run g')" "'gamma ray'"
else echo "NOT RUN powershell (not installed)"; fi
# ---- Elvish ----
ELVISH=${ELVISH:-$(command -v elvish || true)}
if [ -n "$ELVISH" ] && [ -x "$ELVISH" ]; then
  elc() { python3 -I "$HERE/tools/elvish_complete.py" "$ELVISH" "$@"; }
  check "elvish static: root candidates include subcommand" "$(elc "$OUT/elvish.static" "$BIN" pdemo '' | grep -x run)" "run"
  check "elvish static: subcommand level" "$(elc "$OUT/elvish.static" "$BIN" pdemo run '' | grep -x -- --jobs)" "--jobs"
  check "elvish dynamic: subcommand prefix" "$(elc "$OUT/elvish.dynamic" "$BIN" pdemo ru)" "run"
  check "elvish dynamic: option value" "$(elc "$OUT/elvish.dynamic" "$BIN" pdemo --color ne)" "never"
else echo "NOT RUN elvish (not installed)"; fi
exit $fail
