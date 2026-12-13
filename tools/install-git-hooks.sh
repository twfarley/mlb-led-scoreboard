#!/bin/sh
#
# Installs this fork's git hooks and the config they read.
#
# Hooks are not tracked by git, so a fresh clone starts unprotected. Run this
# once after cloning.

set -e

repo=$(git rev-parse --show-toplevel)
cd "$repo"

hook=$(git rev-parse --git-path hooks/pre-push)
mkdir -p "$(dirname "$hook")"

# Keep a copy of anything that was already there. A clone made through a GUI
# client usually arrives with the stock git-lfs hook, and this repo tracks no
# LFS patterns, so replacing it costs nothing -- but say so rather than losing
# it quietly.
if [ -e "$hook" ] && ! cmp -s tools/pre-push "$hook"; then
    cp "$hook" "$hook.replaced"
    echo "kept the previous hook as $hook.replaced"
fi

cp tools/pre-push "$hook"
chmod +x "$hook"
echo "installed $hook"

# Branches that are the head of an open upstream pull request. Pushing these
# runs CI in the upstream org and mails the maintainers, so the hook refuses
# them. Add a branch here (and re-run) whenever you open a new upstream PR, and
# take it out once the PR is merged or closed -- a closed PR's head no longer
# triggers anything, and leaving it listed just gets in your way.
#
#   fix/news-countdown-stale-today  PR #795, open
#
# Gone from this list: feature/config-web-editor (#765, closed) and
# feature/verbose-128x64 (#786, merged).
BLOCKED="fix/news-countdown-stale-today"

# Reconcile rather than append, so taking a branch out of BLOCKED and re-running
# actually unblocks it. --unset-all exits 5 when the key is absent, which set -e
# would treat as fatal.
git config --unset-all fork.noPushBranches 2>/dev/null || true

for branch in $BLOCKED; do
    git config --add fork.noPushBranches "$branch"
    echo "blocked from pushing: $branch"
done

# Belt and braces: upstream should never be a push target.
if [ "$(git remote get-url --push upstream 2>/dev/null)" != "DISABLE" ]; then
    git remote set-url --push upstream DISABLE
    echo "set upstream push url to DISABLE"
fi

echo
echo "current guards:"
echo "  upstream push url : $(git remote get-url --push upstream 2>/dev/null)"
echo "  blocked branches  : $(git config --get-all fork.noPushBranches | tr '\n' ' ')"
