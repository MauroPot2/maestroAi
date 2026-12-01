#!/bin/bash
set -euo pipefail
label=it.maestroai.ollama
domain="gui/$(id -u)"
if launchctl print "$domain/$label" >/dev/null 2>&1; then launchctl bootout "$domain/$label"; fi
rm -f "$HOME/Library/LaunchAgents/$label.plist"
echo "Servizio rimosso; modelli conservati."
