#!/bin/sh
# pi runs every shell command through fish (hard rule, see AGENTS.md). PATH picks the fish.
# No fallback: if fish is missing, commands fail instead of running in another shell.
exec fish "$@"
