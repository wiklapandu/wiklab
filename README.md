# Wiklab 🧪

Ever copied something, then copied something else, and the first thing was just… gone? Yeah. Me too.

And if you came from Windows, you've probably tried to cut a file in Finder with ⌘X and nothing happened. Mac just doesn't do that.

Wiklab fixes both. It's a small free app that lives at the top of your screen (next to the Wi-Fi and battery icons) and quietly:

- 📋 **Remembers everything you copy.** Text, pictures, files, links. Press **Option + V** (⌥V) to bring any of it back.
- ✂️ **Lets you cut and paste files in Finder.** ⌘X, go to another folder, ⌘V. Done. Changed your mind? ⌘Z puts them back.
- 🔒 **Keeps it all on your Mac.** Nothing gets uploaded anywhere, and passwords from your password manager are never saved.

<p align="center">
  <img src="assets/demo.gif" width="480" alt="Wiklab history panel: moving through clips, image preview, search, filters and clear all">
</p>

<p align="center"><a href="assets/demo.mp4">Watch the demo as MP4</a></p>

> **Quick key guide:** ⌘ is the **Command** key, ⌥ is **Option**, ⌫ is **Delete**. They're all next to your space bar (well, except Delete).

## 📦 Install it

1. Download **[Wiklab.dmg](https://github.com/wiklapandu/wiklab/releases/latest/download/Wiklab.dmg)**.
2. Open it and drag **Wiklab** into your **Applications** folder.
3. Open Wiklab.

**"macOS says it can't open it!"** Totally normal. Apple hasn't given Wiklab its official stamp yet, so your Mac is being a bit protective. Try opening it once, then go to **System Settings › Privacy & Security**, scroll down and click **Open Anyway**. You only do this once.

Using Homebrew? Then this is all you need:

```bash
brew install --cask wiklapandu/wiklab/wiklab
```

### One permission, and why

<img src="assets/screenshots/onboarding.png" width="460" alt="Welcome window asking for Accessibility access">

To paste for you and to cut files in Finder, Wiklab has to press keys on your behalf. macOS calls this **Accessibility** permission. The welcome window walks you through it: **System Settings › Privacy & Security › Accessibility**, then turn on Wiklab.

Don't want to? That's fine. Your copy history still works without it.

## 🎯 How to use it

### Paste something you copied earlier

1. Press **⌥V** anywhere. Your history pops up right at your mouse.
2. Click what you want, or move with the **↑ ↓** arrow keys and press **Return**. It gets pasted where you were typing.
3. In a hurry? **⌘1** to **⌘9** pastes one of the top nine right away.

<img src="assets/screenshots/history-panel.png" width="420" alt="History panel with text, image, files and link clips">

### Find something you copied

Just start typing to search. Or tap **All / Text / Images / Files / Links** to only show one kind. **⌘F** jumps straight to the search box.

<img src="assets/screenshots/search.png" width="420" alt="Searching for git in the history panel">

### Peek at a picture

Move to a picture with **↑ ↓** and a big preview shows up, so you know it's the right one.

<img src="assets/screenshots/image-preview.png" width="420" alt="Image clip selected with a large preview">

### Cut and move files in Finder

1. Pick some files in Finder and press **⌘X**. A little popup shows what you cut.
2. Open the folder where they should go and press **⌘V**. They move there.
3. Oops? Press **Esc** to cancel. Already moved? **⌘Z** in Finder brings them back.

<img src="assets/screenshots/finder-cut.png" width="420" alt="Popup saying 3 files cut, open a folder and press ⌘V">

### Delete stuff from your history

- Point at an item (or select it) and click its trash button, or press **⌘⌫**.
- Want a fresh start? The trash button at the top clears everything. Don't worry, it asks first.

<img src="assets/screenshots/clear-history.png" width="420" alt="Header asking Delete all 7? with Delete and Cancel">

### Move it, resize it

Drag the top bar to move the window around. Drag the right edge, the bottom, or the bottom-right corner to make it bigger or smaller. Wiklab remembers the size you like.

### Make it yours

In Settings you can change the shortcut, choose how many items to keep, turn Finder cut on or off, start Wiklab when your Mac turns on, pause it, or tell it to ignore certain apps.

<img src="assets/screenshots/settings.png" width="560" alt="Settings window, General tab">

## 🙋 Quick questions

**Is it safe? Does it spy on me?**
Nope. Everything stays on your Mac, nothing is sent anywhere. Passwords copied from password managers are skipped automatically, and you can pause Wiklab or block specific apps whenever you want.

**Is it free?**
Yes, completely. No ads, no account, no catch.

**Will it work on my Mac?**
If your Mac runs macOS 14 Sonoma or newer, yes. Both new (Apple chip) and older (Intel) Macs work.

## ☕ Support

Wiklab is free, and it'll stay that way. If it saves you some time and you feel like saying thanks, you can [buy me a coffee on Saweria](https://saweria.co/wiklapandu) or scan the QR code (QRIS, e-wallets, bank transfer). You can also [open the live QR code](https://saweria.co/widgets/qr?streamKey=68588d5cd941fff933a79489a4de867d).

<a href="https://saweria.co/widgets/qr?streamKey=68588d5cd941fff933a79489a4de867d"><img src="assets/saweria-qr.png" width="200" alt="Saweria QR code for supporting Wiklab"></a>

## 🛠️ For developers

### Command line

To get the `wiklab` command after installing from the DMG:

```bash
sudo mkdir -p /usr/local/bin && sudo ln -sf /Applications/Wiklab.app/Contents/Resources/wiklab /usr/local/bin/wiklab
```

```bash
wiklab            # open Settings
wiklab history    # open the clipboard history panel
```

### Build from source

```bash
brew install xcodegen
xcodegen generate
open Wiklab.xcodeproj    # then ⌘R
```

Set `DEVELOPMENT_TEAM` in `project.yml` to your own Apple team ID. `scripts/readme-media.sh` regenerates the screenshots and demo; `scripts/release.sh` publishes a release and updates the Homebrew cask.

## License

[MIT](LICENSE). The bundled fonts (Fraunces, IBM Plex Sans, IBM Plex Mono) are under the SIL Open Font License; their license files are in `Wiklab/Resources/Fonts/`.
