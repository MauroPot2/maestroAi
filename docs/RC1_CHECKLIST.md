# RC1 acceptance gates
- Verify CI analyze/tests/build and installer artifact.
- On a clean Windows x64 user account install as non-admin, create two fictional profiles, exercise full workspace, download model with consent, disconnect internet and generate locally.
- Export backup to USB, restore into another fictional profile, verify timetable, documents, evaluations and images; wrong password must leave existing data intact.
- Test restart, profile isolation, uninstall/reinstall preserving data, upgrade from previous build, SmartScreen and disk space.
- Review third-party redistribution notices, dependencies, security audit, backup recovery and real-school privacy/authorization before production. Unsigned RC is for development acceptance only.
- macOS release packaging/signing not included. No automatic backup or completed guided recovery in RC1.