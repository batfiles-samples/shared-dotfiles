# shared-dotfiles

Dotfiles that several people or machines share, installed with
[batfiles](https://github.com/abatkin/batfiles). Use this repository on its own,
or include it from a repository of your own and decide how much it may do.

| File | Installed by | Included, it needs |
| --- | --- | --- |
| [`aliases.sh`](shell/aliases.sh) | A link to this repository | Nothing |
| [`prompt.sh`](shell/prompt.sh.tmpl) | A template that uses `PROFILE` | Nothing |
| [`editor.sh`](editor/editor.sh.tmpl) | A template that uses your `$EDITOR` | `allow-env-templates` |
| [`about.txt`](about/about.txt.tmpl) | A template that uses the output of `git --version` | `allow-dynamic-vars` |
| | A command that runs when the prompt changes | `allow-commands` |

Read [`batfiles.toml`](batfiles.toml), and then
[`examples/leaf/batfiles.toml`](examples/leaf/batfiles.toml), the repository that
includes it. Everything installs under `~/.config/shared-dotfiles-demo`, which no
real program reads.

## Before you start

- [batfiles](https://github.com/abatkin/batfiles/blob/main/docs/guides/install.md)
  on your `PATH`, and Git.
- Linux or macOS. Symlink actions fail on Windows.
- Network access for the first `git clone` only.

## Try it in a temporary directory

`BATFILES_HOME` moves only the destinations. Set the other three as well, so the
trial does not use your real configuration, cache, or action history. The last
line makes the example include your checkout instead of the published repository,
so that you can change it later:

```sh
git clone https://github.com/batfiles-samples/shared-dotfiles.git
cd shared-dotfiles
demo="$(mktemp -d)"
export BATFILES_DIR="$PWD" BATFILES_HOME="$demo/home"
export BATFILES_CONFIG_DIR="$demo/config" BATFILES_CACHE_DIR="$demo/cache"
export BATFILES_STATE_DIR="$demo/state"
export BATFILES_VAR_SHARED_URL="$PWD" EDITOR=vim
```

### On its own

```sh
batfiles sync --dry-run
batfiles sync
batfiles sync
```

The preview lists five actions. The first sync does them, and the second prints
nothing. A repository you sync directly needs no permissions: it is yours, and
all of it runs.

### Included from another repository

Use a copy of the example, since a sync clones into it:

```sh
cp -R examples/leaf "$demo/leaf"
export BATFILES_DIR="$demo/leaf"
batfiles sync --dry-run
batfiles sync
```

The preview warns that the remotes are not materialized. A dry run fetches
nothing, so until the first sync it cannot list what they would install.

The example includes this repository three times, so you can compare:

```sh
ls "$BATFILES_HOME"/.config/shared-dotfiles-demo/*/
cat "$BATFILES_HOME"/.config/shared-dotfiles-demo/*/prompt.sh
```

| Inclusion | What the example gives it | Installed |
| --- | --- | --- |
| `plain` | No permissions | `aliases.sh`, `prompt.sh` |
| `work` | No permissions, `install-groups = ["shell", "editor"]`, and its own `PROFILE` and `FAVORITE_EDITOR` | `aliases.sh`, `prompt.sh` for `work`, `editor.sh` |
| `trusted` | All three permissions | All four files, and the command runs |

For `plain`, each sync says what it skipped and why. Shortened:

```text
warning: template plain.editor: ... `FAVORITE_EDITOR` has no value (reads `env`, which ... may do only if ... sets `allow-env-templates = true`)
warning: template plain.about: ... `GIT_VERSION` is not declared.
warning: run plain.reload - skipped: remote `shared` does not set `allow-commands = true`
```

`work` has none of these warnings, although it has no permissions either. It
leaves out the groups that need them, and gets its editor another way.

## Decide what to allow

Start with no permissions, and add one only when you want what it is for.

| Permission | Lets the included repository | Without it |
| --- | --- | --- |
| `allow-env-templates` | Read any environment variable, which it could then send to a server | Its templates cannot read `env` |
| `allow-dynamic-vars` | Run commands to work out variables, **in dry runs too** | Those variables do not exist |
| `allow-commands` | Run commands when you sync | Its `run` actions are skipped |

A permission belongs to the remote, so it covers every inclusion of it.

**To share one value, pass it instead.** `work` gets your editor from this line,
which your own repository evaluates:

```toml
FAVORITE_EDITOR = "${env.EDITOR}"
```

**Permissions are not the whole story.** An included repository can always read
your repository's variables and choose where its files go. Include only
repositories you trust, and keep private values out of variables. For passing
lists and tables, see
[coding-agents](https://github.com/batfiles-samples/coding-agents#include-it-from-another-repository).

## Change something

Change a shared file and commit it, as someone else on your team might. Then
sync the including repository:

```sh
echo "alias gl='git log --oneline'" >> shell/aliases.sh
git -c user.name=Demo -c user.email=demo@example.com commit -qam "Add an alias"
batfiles sync
tail -n 1 "$BATFILES_HOME/.config/shared-dotfiles-demo/plain/aliases.sh"
```

Both remotes are updated, and the links show the new alias at once.

A sync takes whatever is on the shared repository's default branch. To review
updates first, set `ref` on the remote to a commit, and change it when you are
ready.

A value set for the machine or for one run overrides every inclusion's own:

```sh
batfiles sync --var PROFILE=laptop
batfiles sync
```

The first rewrites all three prompts, and the second puts them back. Each rewrite
leaves a backup of the old file beside it. The command runs both times, for
`trusted` only.

To run one included action, put its inclusion's `id` in front:

```sh
batfiles apply-action --id work.prompt
```

## Clean up

```sh
rm -rf "$demo"
unset demo BATFILES_DIR BATFILES_HOME BATFILES_CONFIG_DIR BATFILES_CACHE_DIR BATFILES_STATE_DIR BATFILES_VAR_SHARED_URL
```

## Use it for real

- In your own repository, declare one remote and include it once. Copy the
  `shared` remote and the `plain` or `work` inclusion from the example, and add
  `remotes/` to `.gitignore`.
- In the repository you share, make anything that needs a permission optional,
  as the `when` conditions here do. Then it still works for people who do not
  grant it.
- An included repository's own remotes are ignored, so a shared repository can
  install only its own files.

## Reference

[Share configuration](https://github.com/abatkin/batfiles/blob/main/docs/guides/composition.md) ·
[`include-remote`](https://github.com/abatkin/batfiles/blob/main/docs/actions/include-remote.md) ·
[Git remotes](https://github.com/abatkin/batfiles/blob/main/docs/remotes.md#git) ·
[variable precedence](https://github.com/abatkin/batfiles/blob/main/docs/environment.md#variable-precedence) ·
[what is not sandboxed](https://github.com/abatkin/batfiles/blob/main/docs/safety.md#what-is-not-sandboxed)
