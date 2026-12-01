# Assistente didattico locale

Interfaccia guidata per schede, verifiche, lezioni, semplificazione, giochi e rielaborazione. Classe di riferimento didattica indipendente da una classe registrata.

Ollama locale su loopback; nessun accesso al database degli alunni, rete esterna, comandi o file non selezionati. Verificare configurazione del motore e usare esclusivamente modelli locali, non cloud. Nessun dato personale nei prompt. Il modello non verifica notizie o normativa aggiornata e non attribuisce giudizi. Non garantisce correttezza: revisione umana obbligatoria.

Dart per matematica, soluzioni, impaginazione e operazioni deterministiche. AI per linguaggio, attività narrative e comprensione. Output strutturati e validazione prima della revisione. Modello da selezionare con benchmark sul PC reale.

Alpha 4 prepara soltanto richieste testuali in memoria. Nessuna connessione, generazione, accesso documentale o installazione Ollama è implementata.

## Alpha 9
GET /api/tags and POST /api/generate on fixed loopback only, direct proxy policy, redirects disabled, bounded response, timeout and cancel. Only selected allowlisted GGUF names with nonzero local size; this is not cryptographic attestation of the server/model. Disable Ollama cloud via OLLAMA_NO_CLOUD=1 or disable_ollama_cloud in server.json and restart; user confirmation required. Do not enter personal data. Output is plain-text draft, not validated educational content. Manual offline smoke test required. macOS sandbox requires com.apple.security.network.client in DebugProfile and Release entitlements. No server installation or model downloads from app.

## Alpha 12
A dedicated child Ollama service starts on entering the assistant. Absolute executable candidates from standard macOS/Windows locations and PATH; no shell execution. Loopback ephemeral port, OLLAMA_NO_CLOUD=1 and normal Ollama model store. Never kills existing services. Stops owned process on provider disposal. Explicit model pull with per-layer progress; requires Internet. Structured generation uses bounded NDJSON and displays characters/time, not a fabricated percentage. JSON validated before editor opens. No manual cloud checkbox. This is configuration, not cryptographic attestation or OS-level egress isolation. Port allocation has a bind/release race; startup probe is not authentication. Desktop sandbox subprocess execution, model directory permissions, GPU access, actual process shutdown and download must be smoke-tested on both operating systems. Ollama binary installation remains manual; no bundled installer. macOS additionally needs network.server for local child service. No real student data.

## Alpha 12 macOS fix
The macOS App Sandbox denies execution of external Homebrew Ollama. On macOS run `bash scripts/setup_ollama_macos.sh` once as the logged-in user. The LaunchAgent binds only 127.0.0.1:11435, sets OLLAMA_NO_CLOUD=1 and explicitly reuses ~/.ollama/models. It runs outside the app sandbox and stays running across app exits/login sessions. The app does not execute or kill it. Logs are local in ~/Library/Logs/MaestroAI. Remove with `bash scripts/remove_ollama_macos.sh`. Do not run both services for simultaneous downloads. Windows retains the managed child. The app cannot authenticate the service or attest cloud configuration; no real student data. Manual startup and sandbox smoke test still required. No extra macOS network.server permission required for this architecture.
