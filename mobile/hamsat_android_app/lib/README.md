# Flutter source layout

Keep the current entry point stable while the project is being organized.

Planned source boundaries:

```text
lib/
  main.dart
  app/
    app.dart
    navigation/
  core/
    config/
    theme/
    errors/
    network/
    permissions/
    shared/
  features/
    auth/
    home/
    rooms/
    voice/
    gifts/
    messages/
    moments/
    profile/
    wallet_store/
    agencies/
    admin/
```

Rules:

- `main.dart` should only initialize Flutter and start the app; move responsibilities out gradually, with tests.
- Put reusable design tokens and shared widgets in `core`, not feature-specific business logic.
- A feature owns its screens, state/controller logic and repository boundary.
- Do not let widgets call Supabase or LiveKit directly.
- Avoid circular imports between features. Shared contracts belong in `core`.
- Keep Arabic labels and the HAMSAT dark/gold design system centralized rather than duplicating constants.
- Do not add a state-management or routing package until the foundation is reviewed and the choice is documented.
