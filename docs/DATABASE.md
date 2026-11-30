# Storage decision — Alpha 3

SQLite through sqlite3 FFI, with native libraries via sqlite3_flutter_libs. Direct SQL is an incremental proof of concept behind repository interfaces; Drift integration is not yet implemented. Schema version 1 uses a transactional bootstrap and foreign keys. Reopening is tested.

The database is named maestro_demo_v1.sqlite in the application support directory. It is NOT encrypted. Do not enter actual student information, including in observations. Real-data mode must use a separate encrypted database, with verified SQLCipher, key management, lock, encrypted backup and school authorization. Never silently migrate demonstration data into the real archive.

Current class fixtures and teaching periods are fixed. No real student CRUD or editable rubric persistence yet.