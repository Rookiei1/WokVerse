# WokVerse Release Guide

Single-target iPhone 2D life-simulation game (`WokVerse.xcodeproj` / scheme `WokVerse`):

- **Bundle ID**: `com.rookiei1.wokverse`
- **SKU**: `wokverse-iphone-001`
- **Apple Team ID**: `NGV55K28X8`
- **Version**: `1.0.0` (build numbers auto-increment from TestFlight / workflow run)
- **Pricing & Distribution**: Free (US\$0), global distribution excluding China mainland (`CHN`)
- **Localization**: Native 9 languages (`en`, `zh-Hans`, `zh-Hant`, `ja`, `ko`, `ar` RTL, `es`, `fr`, `de`) via `Localizable.xcstrings` and `InfoPlist.xcstrings`
- **Privacy**: `PrivacyInfo.xcprivacy` (`NSPrivacyTracking = false`, zero collected data), `ITSAppUsesNonExemptEncryption = false`
- **Support & Privacy URLs**: `https://kuris.cloud/wokverse/` · `https://kuris.cloud/wokverse/privacy.html` · `support@kuris.cloud`
- **Toolchain**: `macos-15`, Xcode 26.x, Fastlane `2.241.0`, Ruby `3.3`
- **Private signing store**: `Rookiei1/nofap-signing`, branch `signing-assets-v2`, Distribution certificate `WUS3HDT696`

## Required Repository Secrets (identical to Filter / NoFap)

| Secret | Purpose |
| --- | --- |
| `ASC_KEY_ID` | App Store Connect team API Key ID |
| `ASC_ISSUER_ID` | Matching team Issuer ID |
| `ASC_PRIVATE_KEY` | Complete matching `.p8` PEM private key |
| `MATCH_PASSWORD_NEXT` | Password for the existing `signing-assets-v2` ciphertext (mapped to `MATCH_PASSWORD`) |
| `SIGNING_CERTIFICATE_ID` | `WUS3HDT696` |
| `SIGNING_STORE_URL` | `git@github.com:Rookiei1/nofap-signing.git` |
| `SIGNING_DEPLOY_KEY` | Read-only SSH deploy key for `Rookiei1/nofap-signing` |

## Release Steps

1. Push `WokVerse/` to public repo `https://github.com/Rookiei1/WokVerse` and confirm `WokVerse - iOS Build & Tests` passes.
2. Register Bundle ID `com.rookiei1.wokverse` & create App Store Connect record `WokVerse` (`wokverse-iphone-001`).
3. Run `WokVerse - Upload TestFlight`: `diagnose` → `bootstrap` → `release`.
