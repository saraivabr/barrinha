<p align="center"><img src="docs/assets/barrinha.gif" width="100%" alt="Barrinha reacting to selected text on a Mac"></p>

# Selecting is pointing. Your Mac never paid attention.

[Português](README.md)

**Barrinha ("little bar") is an open source macOS app: select any text and it offers only what makes sense for it.**

| You select | It notices | It offers |
|---|---|---|
| "I'll send the proposal tomorrow" (in Portuguese) | a promise | **Remind me** |
| `rm -rf old-photos` | a destructive command | **Rehearse** before running |
| `password: …` | a secret | **Keep in the vault** |
| "Delivered in 24 hours" | it breaks one of your own rules | **1 rule** |

Fifteen tools behind one gesture, in about 2,000 lines of Swift with zero dependencies. Nothing leaves your Mac just because you selected text: detection is local, and the tools that use AI run only when you click, through your own Claude Code login.

The interface and the promise detection are in **Brazilian Portuguese** for now. Translations are welcome.

## Install

**[Download Barrinha for Mac](https://github.com/saraivabr/barrinha/releases/latest/download/Barrinha.dmg)** (Apple Silicon and Intel, macOS 14 or later). Open it and drag Barrinha to Applications.

The first time, macOS says it could not verify the app, because it is not notarized by Apple yet. Close the warning, go to **System Settings → Privacy & Security**, click **Open Anyway**, then turn Barrinha on under **Accessibility**.

Or build your own with [Xcode 26](https://developer.apple.com/xcode/):

```bash
git clone https://github.com/saraivabr/barrinha.git
cd barrinha
./montar.sh --instalar
open ~/Applications/Barrinha.app
```

Then allow it in **System Settings → Privacy & Security → Accessibility**. It targets macOS 14 and later, but has only been tested on macOS 26.

Read [SECURITY.md](SECURITY.md) (Portuguese) before using it with sensitive text. Barrinha was written from scratch and is not affiliated with Apple or with [PopClip](https://www.popclip.app), which popularized the selection bar.

[MIT License](LICENSE) · Made in Brazil 🇧🇷
