# Press TAB in a real interactive zsh (zle + compsys) driven through zsh/zpty.
# usage: zsh -f zsh_tab.zsh <completion-script> <bin-dir> <typed-line>
# Prints the command line as zsh redrew it after one TAB (escape sequences stripped).
script=$1; bindir=$2; line=$3
zmodload zsh/zpty
zpty z "zsh -f -i"
zpty -w z "PATH=$bindir:\$PATH; PS1='READY> '; autoload -U compinit; compinit -u -D; source $script; print MARK_\$((40+2))"
zpty -r -m z out '*MARK_42*'
zpty -r -m z out '*READY> *'
sleep 1
zpty -w -n z "$line"$'\t'
sleep 2
all=""
while zpty -rt z chunk; do all+=$chunk; done
print -r -- "$all" | tr -d '\r' | perl -pe 's/\e\[[0-9;?]*[a-zA-Z]//g; s/\s+$/\n/' | grep -v '^$' | tail -1
zpty -d z
