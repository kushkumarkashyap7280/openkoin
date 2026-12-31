# Version History

Every release of the app has its own markdown changelog file in this folder (`versions/vX.Y.Z.md`).
Do not delete or modify past release notes.

## Release Note Template

Copy this format when creating `versions/vX.Y.Z.md`:

```markdown
# vX.Y.Z (Build N)

- **Release Date:** YYYY-MM-DD
- **APK:** `openkoin-vX.Y.Z+N.apk`
- **Status:** Released

## Added
- New features added in this version.

## Changed
- Updates or improvements to existing behavior.

## Fixed
- Bug fixes included in this version.

## Removed
- Deprecated or removed features (if any).

## Verification
- Static analysis: `flutter analyze`
- Automated tests: `flutter test`

## Upgrade Notes
- Database / Excel template migration notes (write "None" if unchanged).
```
