# Working rules

1. Work only on `flutter/android-migration`.
2. Keep `hamsat-official` untouched.
3. Do not change Supabase schema, auth settings, RLS, storage or project URL as part of UI migration.
4. Do not replace or reconfigure the current LiveKit project without a verified reason.
5. Keep the current web shell available until native replacements are verified.
6. Migrate one feature at a time; do not mix unrelated page changes in one commit.
7. Before a build, run formatting, static analysis and tests.
8. Never mark a feature complete based only on a successful APK build.
9. Never commit signing keys, passwords, service-role keys or other secrets.
10. Record any intentional behavior change and get approval before changing the original HAMSAT experience.
