# ClipSight

![ClipSight Hero](assets/hero.png)

**100% local macOS clipboard manager + offline Apple Vision OCR.**  
Keeps your clipboard history strictly on-device (`0600` local storage) with optional secret filtering and one-click offline OCR (`⌥⇧O`) using Apple's Neural Engine.

---

## Features

- **Optional Secret Filter (User-Controlled):** Saves everything by default so nothing you copy is silently lost. Optionally enable **Redact** or **Skip** in Settings to filter API keys, JWTs, private keys, Bearer tokens, and password-manager `ConcealedType` entries.
- **One-Click Offline Screen OCR:** Select any screen area → Apple Vision (`VNRecognizeTextRequest`, accurate mode, TR + EN) extracts text locally and copies it straight to your clipboard.
- **OCR from Clipboard Image:** Already copied a screenshot? Extract its text with one click.
- **Fast Search, Pinning & Smart Filters:** Filter by All, Pinned, OCR, or Code/URLs. Zero cloud sync, zero telemetry.
- **Native Swift & Ultra-Light:** Lazy-created popover, ~15 MB RAM, 0.0% idle CPU, Turkish & English UI.

## Install

Download the latest `.dmg` from **[GitHub Releases](https://github.com/tugayoktayokay/clipsight/releases)**, drag **ClipSight.app** to **Applications**, and launch.

> **First launch (macOS Gatekeeper):** Since this free open-source build is ad-hoc signed (not Apple notarized), macOS will warn on first open. Run once in Terminal:
> ```bash
> xattr -dr com.apple.quarantine /Applications/ClipSight.app
> ```
> Or open **System Settings → Privacy & Security → Open Anyway**.

## Build from Source

```bash
git clone https://github.com/tugayoktayokay/clipsight.git
cd clipsight
swift test
./scripts/package_app.sh
```

## License

MIT © [Tugay Oktay Okay](https://github.com/tugayoktayokay)
