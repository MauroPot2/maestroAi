# Security status — Alpha 8 preview

Demo database remains plaintext. Do not enter actual pupil data. AES-256-GCM logical backup uses random salt and PBKDF2-HMAC-SHA256 600,000 iterations; authentication precedes restore. Restore uses a transaction and fixed table/column allowlists. No plaintext backup file is written. Backup overwrites one local file after confirmation via button; no external drive picker yet.

Not a production security release. SQLCipher native builds, key management, application lock, encrypted active archive, automatic pre-transition backup, retention, tamper/corruption tests and authorization remain blocking. No claims of GDPR compliance.
