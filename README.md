# ClipSight

![ClipSight Hero](assets/hero.png)

**Privacy-first 100% local macOS clipboard manager + offline Apple Vision OCR.**  
Never leaks API keys, JWTs, private keys, or IBANs to disk. Extract text from any screenshot, PDF, or video frame in one click using Apple's on-device Neural Engine.

---

## Features

- **Automatic Secret Shield:** Detects & skips (or redacts) OpenAI/GitHub/AWS/Google/Slack API keys, JWTs, PEM private keys, Bearer tokens, and IBANs. Also respects password manager `ConcealedType` / `TransientType` pasteboard flags.
- **One-Click Offline Screen OCR:** Select any screen area → Apple Vision (`VNRecognizeTextRequest`, accurate mode, TR + EN) extracts text locally and copies it straight to your clipboard.
- **OCR from Clipboard Image:** Already copied a screenshot? Extract its text with one click.
- **Fast Search, Pinning & Smart Filters:** Filter by All, Pinned, OCR, or Code/URLs. Zero cloud sync, zero telemetry.
- **Native Swift & Ultra-Light:** Lazy-created popover, ~15 MB RAM, 0.0% idle CPU, Turkish & English UI.

## Install

Download the latest `.dmg` from **[GitHub Releases](https://github.com/tugayoktayokay/clipsight/releases)**, drag **ClipSight.app** to **Applications**, and launch.

> If macOS Gatekeeper warns on first open, right-click → **Open** (or run `xattr -cr /Applications/ClipSight.app`).

## Build from Source

```bash
git clone https://github.com/tugayoktayokay/clipsight.git
cd clipsight
swift test
./scripts/package_app.sh
```

## License

MIT © [Tugay Oktay Okay](https://github.com/tugayoktayokay)
