# Linux-only shell setup (Arch, NixOS). Sourced by conf.d/env.fish.

# 1Password SSH agent: enable it in 1Password > Settings > Developer.
test -S $HOME/.1password/agent.sock; and set -gx SSH_AUTH_SOCK $HOME/.1password/agent.sock

# Same verb as macOS.
command -q xdg-open; and alias open='xdg-open'
