#!/bin/sh
# Run the README's walkthrough with the batfiles on PATH, or the one named by
# $BATFILES, and check the results. Everything happens in a temporary
# directory, on a copy of this repository, without network access.

set -eu

bat="${BATFILES:-batfiles}"
source="$(cd "$(dirname "$0")/.." && pwd)"
demo="$(mktemp -d)"
trap 'rm -rf "$demo"' EXIT

mkdir "$demo/repo" "$demo/home"
(cd "$source" && tar -cf - --exclude=.git .) | (cd "$demo/repo" && tar -xf -)
cd "$demo/repo"

export HOME="$demo/home" GIT_CONFIG_NOSYSTEM=1
git init -q
save() {
	git add -A
	git -c user.name=Demo -c user.email=demo@example.com commit -qm "$1"
}
save "Sample"

export BATFILES_DIR="$demo/repo" BATFILES_HOME="$demo/home"
export BATFILES_CONFIG_DIR="$demo/config" BATFILES_CACHE_DIR="$demo/cache"
export BATFILES_STATE_DIR="$demo/state"
export BATFILES_VAR_SHARED_URL="$demo/repo" EDITOR=vim
installed="$BATFILES_HOME/.config/shared-dotfiles-demo"
out=

fail() {
	printf 'FAILED: %s\n' "$1" >&2
	printf 'last output:\n%s\n' "$out" >&2
	exit 1
}

# Run batfiles, keeping what it printed in $out.
run() {
	printf '+ batfiles %s\n' "$*"
	out="$("$bat" "$@" 2>&1)" || fail "batfiles $* exited with an error"
}

says() {
	case "$out" in
	*"$1"*) ;;
	*) fail "expected the output to contain: $1" ;;
	esac
}

never_says() {
	case "$out" in
	*"$1"*) fail "expected the output not to contain: $1" ;;
	esac
}

# files <directory> <name>...: the directory holds exactly these.
files() {
	directory="$1"
	shift
	[ "$(cd "$installed/$directory" && printf '%s ' *)" = "$* " ] || fail "$directory does not hold exactly: $*"
}

prompt() {
	grep -qF "[$2]" "$installed/$1/prompt.sh" || fail "the prompt of $1 is not for $2"
}

message="Open a new shell."
run --version
printf '%s\n' "$out"

# On its own: nothing needs a permission.
run sync --dry-run
says "would run reload"
[ ! -e "$installed" ] || fail "the preview installed something"
run sync
never_says "warning"
files . about.txt aliases.sh editor.sh prompt.sh
grep -qF "git version" "$installed/about.txt" || fail "about.txt has no Git version"
run sync
[ -z "$out" ] || fail "expected no output"
rm -rf "$installed"

# Included three times.
cp -R examples/leaf "$demo/leaf"
export BATFILES_DIR="$demo/leaf"
run sync --dry-run
says "is not materialized"
run sync
files plain aliases.sh prompt.sh
files work aliases.sh editor.sh prompt.sh
files trusted about.txt aliases.sh editor.sh prompt.sh
prompt plain personal
prompt work work
prompt trusted personal
grep -qF "'vim'" "$installed/work/editor.sh" || fail "work was not given the editor"
says "run trusted.reload"
says "$message"

# Without permission, three things are skipped, each with its reason.
says "template plain.editor "
says "allow-env-templates = true"
says "template plain.about "
says "run plain.reload "
says "allow-commands = true"
never_says "work.editor (group work.editor): when"
[ "$(printf '%s\n' "$out" | grep -c '^warning:')" = 3 ] || fail "expected three warnings"

# Unchanged repeat: only the same three warnings.
run sync
[ "$(printf '%s\n' "$out" | grep -vc '^warning:')" = 0 ] || fail "an unchanged sync did something"

# An update of the shared repository.
echo "alias gl='git log --oneline'" >>shell/aliases.sh
save "Add an alias"
run sync
for inclusion in plain work trusted; do
	grep -q "alias gl=" "$installed/$inclusion/aliases.sh" || fail "$inclusion did not get the update"
done

# One run's value overrides every inclusion's.
run sync --var PROFILE=laptop
says "$message"
prompt plain laptop
prompt work laptop
prompt trusted laptop
run sync
says "$message"
prompt plain personal
prompt work work

# One included action.
rm "$installed/work/prompt.sh"
run apply-action --id work.prompt
prompt work work

echo "All checks passed."
