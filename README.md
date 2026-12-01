# Maestro AI

Workspace didattico locale per insegnanti della scuola primaria. Progetto in sviluppo.

## Alpha 0.1.0-alpha.12

Shell Flutter, navigazione, tema Material 3, consultazione dei sei giudizi sintetici e registro dimostrativo per classi 1–5. Osservazioni in itinere separate dai giudizi periodici e finali. Archivio dimostrativo SQLite persistente, non cifrato. Nessuna anagrafica reale. I due periodi sono esempi fissi, da rendere configurabili. Il prospetto dimostrativo non sostituisce i criteri ufficiali dell'istituto.

## Avvio in sviluppo

Richiede Flutter stable e la toolchain desktop della piattaforma (Xcode su macOS, Visual Studio con C++ su Windows).

```sh
flutter create --platforms=windows,macos --project-name maestro_ai .
flutter pub get
flutter analyze
flutter test
flutter run -d macos
```

Su Windows usare `flutter run -d windows`. I runner desktop vengono generati con Flutter; non sono ancora inclusi nel repository.

## Architettura

Flutter, Riverpod, GoRouter, organizzazione per feature e separazione domain/data/presentation. Persistenza cifrata e Ollama sono previsti negli sprint successivi.

- [Requisiti](docs/REQUIREMENTS.md)
- [Roadmap](docs/ROADMAP.md)

## Privacy

Non usare dati reali degli alunni in questa alpha. Nessun dato reale nel repository, nei test o nei log. L'app non è un registro elettronico ufficiale e non attribuisce giudizi automaticamente.

La licenza di distribuzione è ancora da definire.

CI: Flutter 3.50.1; le informazioni dell'analizzatore non bloccano temporaneamente la build per la migrazione Material UI. Warning ed errori rimangono bloccanti.

[Storage e limiti di sicurezza](docs/DATABASE.md)

Alpha 4: dashboard desktop adattiva, sidebar, consultazione classi dimostrative e anteprima richieste didattiche senza motore AI. [Ciclo scolastico](docs/SCHOOL_LIFECYCLE.md) · [Assistente locale](docs/LOCAL_AI.md)

Alpha 5–8 preview: annual demo enrollment, explicit class closure, archive browser, global versioned demo rubric, encrypted logical backup and restore. Active SQLite is plaintext: no actual student data allowed. Multi-school CRUD, full period/subject configuration, transfer/repetition workflow, archived judgment UI, SQLCipher/key storage, app lock, backup-before-transition and complete retention policy remain open. CI pending.

Alpha 9: first Ollama integration. Install Ollama separately, disable cloud (`OLLAMA_NO_CLOUD=1`, restart), pull `qwen3:4b-instruct`, detect models in Assistant and confirm local-only configuration. macOS sandbox network entitlement required; see docs/LOCAL_AI.md. Real-data mode remains blocked; no active database encryption yet.

Alpha 12: managed local engine, explicit model download and streamed document progress. Install Ollama separately; see docs/LOCAL_AI.md. Existing Ollama services are not stopped.
