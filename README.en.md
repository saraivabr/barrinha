<p align="center"><img src="docs/assets/bluemark.png" width="100%" alt="Three selected texts, each with the Bluemark bar above it: a promise offers Remind me, a command that deletes offers Rehearse, and a password offers Keep in vault"></p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#what-leaves-your-mac">What leaves your Mac</a> ·
  <a href="#fifteen-tools-one-gesture">The 15 tools</a> ·
  <a href="docs/CONFIGURE.md">Make it yours</a> ·
  <a href="README.md">Português</a>
</p>

# Bluemark

**Mark what matters.**

Every day you select dozens of pieces of text. A date. A command. A promise you made to someone. Each selection says the same thing: *this matters*.

And your computer turns it blue, and waits.

Bluemark is a free, open source Mac app that reads what you marked and offers only what makes sense for it.

| You select | It notices | It offers |
|---|---|---|
| "I'll send the proposal tomorrow" | a promise | **Remind me** |
| `rm -rf old-photos` | a command that deletes | **Rehearse** before you run it |
| a password | a secret | **Keep it in the vault** |
| "Delivered in 24 hours" | it breaks a rule you wrote | **1 rule** |

Copy, paste, translate, explain, search and fix are there too, one click away.

It speaks English and Brazilian Portuguese, following your Mac. In Portuguese it is called **Barrinha**, "little bar". It recognizes promises, passwords and phone numbers in both languages at once.

## Install

### [Download for Mac](https://github.com/saraivabr/barrinha/releases/latest/download/Bluemark.dmg)

Apple Silicon and Intel, macOS 14 or later. Open the file and drag Bluemark to Applications.

**The first time**, macOS says it could not verify the app. That is expected: it does not have Apple's paid certificate yet.

1. Close the warning, open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**.
2. On the same screen, open **Accessibility** and turn Bluemark on. This is what lets it read your selection.

Now select any text, or press **⌃⌥P**.

The installer is built by GitHub from this code. Check yours: `gh attestation verify Bluemark.dmg --repo saraivabr/barrinha`

<details>
<summary>Build it yourself</summary>

With [Xcode 26](https://developer.apple.com/xcode/):

```bash
git clone https://github.com/saraivabr/barrinha.git
cd barrinha
./montar.sh --instalar
open ~/Applications/Barrinha.app
```

The project keeps its original name in the code, so the file is `Barrinha.app`; Finder shows it as Bluemark on a Mac in English.

After an update or a rebuild, macOS treats it as a new app: remove it from the Accessibility list and add it again.
</details>

## What leaves your Mac

**Selecting text sends nothing.** Detection runs on your Mac, with simple rules you can read in [`Detector.swift`](Sources/BarrinhaCore/Detector.swift).

| When you click | What leaves | Where it goes |
|---|---|---|
| Copy, paste, vault, rule check | nothing | |
| Explain, or any tool that uses AI | the text, with recognized secrets masked | Claude, on your account |
| Person lookup and time machine, for the summary | the excerpts found, also masked | Claude, on your account |
| Send to an AI | the text, with recognized secrets masked | ChatGPT, Claude or Muse, on your account |
| Hear it first | the text | ElevenLabs, on your account |
| Search, or translate in the browser | the text | the site it opens |
| Send to my agent | the masked text and where it came from | the program you set up |

No server, no sign-up, no analytics. Secret detection covers common formats, not all of them: read [SECURITY.md](SECURITY.md) (in Portuguese).

## Fifteen tools, one gesture

| | |
|---|---|
| **Work** | |
| Send to my agent | becomes a task for your agent, with the link and the source app |
| Right place | a phone number, link, error or profile, each with its own actions |
| Lasso | gathers pieces from several apps into one request |
| Do the same | you change one item by hand, it repeats the change in the others |
| Promise | what you agreed to becomes a reminder |
| **Content** | |
| Make a Reel | hook, spoken script and image ideas |
| Hear it first | the text in your voice, with the parts that stumble |
| Thumb test | where people stop reading |
| Said it before? | searches your own scripts and captions |
| **Memory and protection** | |
| Guardian | checks the text against your rules |
| X-ray | who the person is and what is still pending |
| Time machine | where you have seen this before |
| Vault | keeps the password and pastes it without showing it |
| **Command and AI** | |
| Rehearsal | what a command does, before you run it |
| Pass the baton | a summary to continue in another AI |

Several of the AI tools need [Claude Code](https://claude.com/claude-code) installed and signed in. Hear it first needs an ElevenLabs account. The bar, detection and vault need nothing. [Set up your rules, your agent and your voice](docs/CONFIGURE.md).

## Help it notice more

- **Tell us [what you select every day](https://github.com/saraivabr/barrinha/issues)** that your Mac ignores. No code needed.
- **Teach it a new pattern.** The rules live in [`Detector.swift`](Sources/BarrinhaCore/Detector.swift), with tests for both languages.
- **Fix our English.** Every text sits next to its Portuguese pair: `L("Lembrar", "Remind me")`.

## When not to use it

- **You want something polished and supported today.** [PopClip](https://www.popclip.app) has been around for more than ten years, has hundreds of extensions, and popularized the selection bar.
- **You are on Windows or Linux.** This version is made for macOS, and has only been tested on macOS 26.

Bluemark was written from scratch, in Swift with zero dependencies. It is not affiliated with Apple, PopClip or any other company named Bluemark.

---

<p align="center">Made in Brazil 🇧🇷 by <a href="https://saraiva.ai">Fellipe Saraiva</a> · <a href="LICENSE">MIT License</a></p>
