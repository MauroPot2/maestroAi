# Alpha 10 — Document engine

Structured Ollama output validated against Dart domain rules. Text-based blocks, editable title/instructions, individual regeneration from the assistant session, ordering, deletion, manual creation, SQLite drafts, A4 preview, student/teacher variants, PDF, DOCX and print. Explicit review before export/print. Documents stored in schema v4 and included in encrypted backup; older backups preserve existing documents.

Limitations: text tables and drawing placeholders, no embedded images, no rich DOCX styling, no automatic math truth validation, no retry/batching, no streaming, no automatic Ollama server/cloud configuration. Review required; plaintext active demo database, no actual student data. macOS generated runner requires network.client, files.user-selected.read-write and print entitlements; CI adds them, local runner must be configured manually.

CI and real model structured-output smoke test required.
