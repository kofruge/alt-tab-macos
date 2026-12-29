# Incidental Notes

- `LicenseManagerTests` currently has 27 failing tests on `master-mini-mode` because commit `71061988` unlocked all Pro features in `src/pro/license/LicenseManager.swift` without updating `src/pro/license/LicenseManagerTests.swift`.
- `ai/build.sh` lacks the executable bit (`chmod +x`), unlike `ai/test.sh`.
