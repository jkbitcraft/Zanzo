# Release APKs

Built locally — **not committed** to Git (see `.gitignore`).

| File | Version | Notes |
|------|---------|--------|
| `app-release-v2.apk` | `2.0.0+2` | V2 — offline queue, optimistic U&D, fonts, responsive nav, tests |

Build:

```bash
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk releases/app-release-v2.apk
```

Upload `app-release-v2.apk` to the [course app store](http://3.104.146.108/app/6a0edec6112a5a5a3901e28a) (replace V1 listing if required).
