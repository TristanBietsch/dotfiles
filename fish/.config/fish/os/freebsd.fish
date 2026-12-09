# FreeBSD-only shell setup. Sourced by conf.d/env.fish.
# 1Password has no FreeBSD build; keys and git signing go through ssh-agent.

# Same verb as macOS.
command -q xdg-open; and alias open='xdg-open'
