#!/bin/bash
# Run manually as the logged-in user, never with sudo.
set -euo pipefail
if [[ "$(uname -s)" != Darwin || "$(id -u)" == 0 ]]; then
  echo "Eseguire su macOS come utente normale." >&2; exit 1
fi
ollama=""
for candidate in /opt/homebrew/bin/ollama /usr/local/bin/ollama /Applications/Ollama.app/Contents/Resources/ollama; do
  if [[ -x "$candidate" ]]; then ollama="$candidate"; break; fi
done
if [[ -z "$ollama" ]]; then echo "Ollama non installato." >&2; exit 1; fi
label="it.maestroai.ollama"
domain="gui/$(id -u)"
dir="$HOME/Library/LaunchAgents"
logs="$HOME/Library/Logs/MaestroAI"
plist="$dir/$label.plist"
mkdir -p "$dir" "$logs"
chmod 700 "$logs"
# Never stop or replace a different service occupying the port.
if ! launchctl print "$domain/$label" >/dev/null 2>&1; then
  if lsof -nP -iTCP:11435 -sTCP:LISTEN >/dev/null 2>&1; then
    echo "Porta 11435 occupata da un altro servizio. Nessun processo terminato." >&2; exit 1
  fi
fi
tmp="$(mktemp "$dir/.maestro-ollama.XXXXXX")"
trap 'rm -f "$tmp"' EXIT
cat > "$tmp" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>it.maestroai.ollama</string>
<key>ProgramArguments</key><array><string>PLACEHOLDER</string><string>serve</string></array>
<key>EnvironmentVariables</key><dict>
<key>OLLAMA_HOST</key><string>127.0.0.1:11435</string>
<key>OLLAMA_NO_CLOUD</key><string>1</string>
<key>OLLAMA_MODELS</key><string>PLACEHOLDER</string>
</dict>
<key>RunAtLoad</key><true/>
<key>KeepAlive</key><true/>
<key>ThrottleInterval</key><integer>10</integer>
<key>StandardOutPath</key><string>PLACEHOLDER</string>
<key>StandardErrorPath</key><string>PLACEHOLDER</string>
</dict></plist>
PLIST
/usr/libexec/PlistBuddy -c "Set :ProgramArguments:0 $ollama" "$tmp"
/usr/libexec/PlistBuddy -c "Set :EnvironmentVariables:OLLAMA_MODELS $HOME/.ollama/models" "$tmp"
/usr/libexec/PlistBuddy -c "Set :StandardOutPath $logs/ollama.out.log" "$tmp"
/usr/libexec/PlistBuddy -c "Set :StandardErrorPath $logs/ollama.err.log" "$tmp"
plutil -lint "$tmp"
chmod 600 "$tmp"
if launchctl print "$domain/$label" >/dev/null 2>&1; then launchctl bootout "$domain/$label"; fi
mv "$tmp" "$plist"
launchctl enable "$domain/$label"
launchctl bootstrap "$domain" "$plist"
for ((i=0;i<30;i++)); do
  if curl --noproxy '*' -fsS --connect-timeout 1 --max-time 2 http://127.0.0.1:11435/api/tags; then
    printf '\nServizio Maestro AI raggiungibile.\n'; exit 0
  fi
  sleep 1
done
echo "Servizio non raggiungibile. Controllare $logs/ollama.err.log" >&2
exit 1
