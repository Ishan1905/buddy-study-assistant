# AGENTS.md — Repository Invariants for BuDDy (AI Study Assistant)

These rules are always active for every change in this repository.

## State Management (Riverpod 3.x Only)
- Use hand-written `Notifier`, `AsyncNotifier`, and `StreamNotifier` with unified `Ref`.
- Do **NOT** import `package:flutter_riverpod/legacy.dart` (`StateProvider`, `StateNotifierProvider`, `ChangeNotifierProvider`).
- Do **NOT** use `FamilyNotifier` variants or add `build_runner` / `riverpod_generator` code-gen.
- Guard every `ref` read/write after an `await` gap with `if (!ref.mounted) return;`.
- Account for Riverpod 3.x's `==` filtering, pause-when-unmounted behavior, and default auto-retry:
  - Disable retry (`retry: (retryCount, error) => null`) on non-idempotent AI calls and Firestore write controllers.

## Dependencies & Prohibited Packages
- Never use deprecated `google_generative_ai` (use `firebase_ai` + `firebase_app_check`).
- Never use discontinued `flutter_markdown` (use `flutter_markdown_plus`).
- In `flutter_markdown_plus`, always use `MarkdownBody` (never `Markdown`) inside `ListView` / chat bubbles to prevent nested scroll errors.

## Security & Secrets
- Never hardcode API keys, App Check debug tokens, or Firebase credentials.
- REST AI fallback reads its key only from `String.fromEnvironment('AI_API_KEY')` (`--dart-define=AI_API_KEY=...`).
- Keep the Gemini model name in a **single constant** inside `lib/core/constants/app_constants.dart`.

## Firestore & Architecture
- Scope every Firestore path strictly under `users/{uid}/` (no top-level shared collections).
- Always use valid even-segment document paths (`users/{uid}`, `users/{uid}/tasks/{taskId}`, `users/{uid}/notes/{noteId}`, `users/{uid}/study_sessions/{sessionId}`, `users/{uid}/chat_messages/{messageId}`).
- Keep widget files modular and reuse shared components from `lib/core/widgets/`.
- Zero `// TODO` stubs; run `flutter analyze` after major milestones.
