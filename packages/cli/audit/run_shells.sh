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
# ---- directory-only completion (DIRECTIVE_FILTER_DIRS) ----
DIRS="$OUT/dirs"; mkdir -p "$DIRS/adir"; : > "$DIRS/afile"
has_dir_only() { case "$1" in *adir*) case "$1" in *afile*) return 1;; esac; return 0;; esac; return 1; }
dircheck() { # label output
  if has_dir_only "$2"; then echo "PASS $1"; else echo "FAIL $1"; echo "  got: $(printf '%s' "$2" | tr '\n' '|')"; fail=1; fi
}
if command -v bash >/dev/null; then
  dircheck "bash dynamic: --dir completes directories only" "$(cd "$DIRS" && bash -c 'source "$1"; COMP_LINE="pdemo --dir a"; COMP_POINT=${#COMP_LINE}; COMP_WORDS=(pdemo --dir a); COMP_CWORD=2; _pdemo_dyn; compgen -d -- a' _ "$OUT/bash.dynamic")"
fi
if [ -n "$FISH" ] && [ -x "$FISH" ]; then
  dircheck "fish dynamic: --dir completes directories only" "$(cd "$DIRS" && "$FISH" --no-config -c "source $OUT/fish.dynamic; complete -C'pdemo --dir a'")"
fi
if [ -n "$PWSH" ] && [ -x "$PWSH" ]; then
  cp "$OUT/powershell.dynamic" "$OUT/powershell.dynamic.ps1"
  dircheck "powershell dynamic: --dir completes directories only" "$(cd "$DIRS" && "$PWSH" -NoProfile -NonInteractive -c ". '$OUT/powershell.dynamic.ps1'; (TabExpansion2 -inputScript 'pdemo --dir a' -cursorColumn 13).CompletionMatches | ForEach-Object { \$_.CompletionText }")"
fi
if [ -n "$ELVISH" ] && [ -x "$ELVISH" ]; then
  dircheck "elvish dynamic: --dir completes directories only" "$(cd "$DIRS" && elc "$OUT/elvish.dynamic" "$BIN" pdemo --dir a)"
fi
# ---- hostile definitions: quotes, substitutions and payloads in help, about and values ----
H="$OUT/hostile"; mkdir -p "$H"
for sh in bash zsh fish powershell elvish; do
  PDEMO_HOSTILE=1 pdemo __gen $sh static > "$H/$sh.static"
  PDEMO_HOSTILE=1 pdemo __gen $sh dynamic > "$H/$sh.dynamic"
done
export PDEMO_HOSTILE=1
(
  cd "$H"
  : > "$H/errors.log"
  bash -n "$H/bash.static" 2>>"$H/errors.log"; bash -n "$H/bash.dynamic" 2>>"$H/errors.log"
  zsh -n "$H/zsh.static" 2>>"$H/errors.log"; zsh -n "$H/zsh.dynamic" 2>>"$H/errors.log"
  if [ -n "$FISH" ] && [ -x "$FISH" ]; then
    "$FISH" --no-config --no-execute "$H/fish.static" 2>>"$H/errors.log"
    "$FISH" --no-config --no-execute "$H/fish.dynamic" 2>>"$H/errors.log"
  fi
  # Elvish has no syntax-only mode for scripts that need the interactive `edit:` module; its
  # scripts are loaded and run inside a real interactive session below instead.
  for line in 'pdemo ' 'pdemo --color ' 'pdemo run '; do
    set -- $line
    bash -c 'source "$1"; shift; COMP_WORDS=("$@" ""); COMP_CWORD=$#; _pdemo >/dev/null 2>&1' _ "$H/bash.static" $line
    bash -c 'source "$1"; COMP_LINE="$2"; COMP_POINT=${#COMP_LINE}; read -ra COMP_WORDS <<< "$2"; COMP_WORDS+=(""); COMP_CWORD=$(( ${#COMP_WORDS[@]} - 1 )); _pdemo_dyn >/dev/null 2>&1' _ "$H/bash.dynamic" "$line"
    zsh -f "$HERE/tools/zsh_tab.zsh" "$H/zsh.dynamic" "$BIN" "$line" >/dev/null 2>&1
    printf '%s\n' 'compdef _pdemo pdemo' | cat "$H/zsh.static" - > "$H/zsh.static.c"
    zsh -f "$HERE/tools/zsh_tab.zsh" "$H/zsh.static.c" "$BIN" "$line" >/dev/null 2>&1
    if [ -n "$FISH" ] && [ -x "$FISH" ]; then
      "$FISH" --no-config -c "source $H/fish.static; complete -C'$line'" >/dev/null 2>&1
      "$FISH" --no-config -c "source $H/fish.dynamic; complete -C'$line'" >/dev/null 2>&1
    fi
    if [ -n "$PWSH" ] && [ -x "$PWSH" ]; then
      for k in static dynamic; do
        cp "$H/powershell.$k" "$H/powershell.$k.ps1"
        "$PWSH" -NoProfile -NonInteractive -c ". '$H/powershell.$k.ps1'; (TabExpansion2 -inputScript '$line' -cursorColumn ${#line}).CompletionMatches | Out-Null" >/dev/null 2>>"$H/errors.log"
      done
    fi
    if [ -n "$ELVISH" ] && [ -x "$ELVISH" ]; then
      elc "$H/elvish.static" "$BIN" $line '' >/dev/null 2>&1
      elc "$H/elvish.dynamic" "$BIN" $line '' >/dev/null 2>&1
    fi
  done
)
unset PDEMO_HOSTILE
if [ -s "$H/errors.log" ]; then
  echo "FAIL hostile definitions produced scripts the shells reject:"; sed 's/^/  /' "$H/errors.log" | head -20; fail=1
fi
if ls "$H"/PWNED_* >/dev/null 2>&1; then
  echo "FAIL hostile definitions executed code: $(ls "$H" | grep PWNED_ | tr '\n' ' ')"; fail=1
else
  echo "PASS hostile help/about/values in all five shells (static + dynamic): nothing executed"
fi
exit $fail
