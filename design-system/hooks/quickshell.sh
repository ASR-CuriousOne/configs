#!/usr/bin/env bash
# Restart the Quickshell bar after Theme.qml changes (tokens.toml edits only:
# theme switches just rewrite theme.json, which the bar fades to). A full restart is used
# instead of hot-reload because hot-reload keeps the old Theme singleton cached
# when new tokens are added (properties come out undefined -> white bar).
pgrep -x quickshell >/dev/null || exit 0
pkill -x quickshell
sleep 0.4
quickshell -d >/dev/null 2>&1
exit 0
