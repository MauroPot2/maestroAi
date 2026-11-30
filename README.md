# Maestro AI

Workspace didattico locale per insegnanti della scuola primaria. Progetto in sviluppo.

## Alpha 0.1.0

Shell Flutter, navigazione, tema Material 3 e consultazione dimostrativa dei sei giudizi sintetici. Il prospetto dimostrativo non sostituisce i criteri ufficiali dell'istituto.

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
