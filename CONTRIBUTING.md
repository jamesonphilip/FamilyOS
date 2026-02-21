# Contributing

## Local Development
1. Install dependencies:
   - Xcode 15+
   - XcodeGen
2. Configure secrets in `App/Config/Secrets.xcconfig`.
3. Generate project:
   - `xcodegen generate`
4. Run app and tests in Xcode.

## Coding Standards
- Swift + SwiftUI + async/await.
- MVVM separation:
  - No backend calls directly in views.
  - ViewModels consume protocol abstractions.
- Favor small, composable view files.
- Keep models Codable and aligned with Supabase schema.

## Pull Requests
- Include summary and test results.
- Document any schema/policy changes.
- Update docs when setup/architecture/security behavior changes.
