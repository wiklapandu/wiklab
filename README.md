# Wiklab

A macOS menu bar app that keeps your clipboard history and lets you cut and move files in Finder with ⌘X / ⌘V, like on Windows.

<p align="center">
  <img src="assets/demo.gif" width="480" alt="Wiklab history panel: moving through clips, image preview, search, filters and clear all">
</p>

<p align="center"><a href="assets/demo.mp4">Watch the demo as MP4</a></p>

- **Clipboard history:** text, rich text, images, files and links. Press **⌥V** (you can change it) to search and paste past copies.
- **Finder cut and move:** select files, press ⌘X, open another folder, press ⌘V to move them. Finder does the move, so ⌘Z still undoes it.
- **Private:** password-manager copies are never saved, you can ignore apps or pause, and your clipboard never leaves your Mac.

Requires macOS 14 Sonoma or later. Runs on Apple Silicon and Intel.

## Install

**With Homebrew:**

```bash
brew install --cask wiklapandu/wiklab/wiklab
```

**Without Homebrew:** download **[Wiklab.dmg](https://github.com/wiklapandu/wiklab/releases/latest/download/Wiklab.dmg)**, open it and drag **Wiklab** onto **Applications**. To get the `wiklab` command too, run `sudo mkdir -p /usr/local/bin && sudo ln -sf /Applications/Wiklab.app/Contents/Resources/wiklab /usr/local/bin/wiklab`.

Wiklab isn't notarized yet, so macOS blocks the first launch. Open it once, then go to **System Settings › Privacy & Security** and click **Open Anyway**.

<img src="assets/screenshots/onboarding.png" width="460" alt="Welcome window asking for Accessibility access">

Finder cut and auto-paste need **Accessibility** access. The welcome window walks you through it: **System Settings › Privacy & Security › Accessibility** › turn on Wiklab. Clipboard history works without it.

## How to use it

### Paste something you copied earlier

1. Press **⌥V** anywhere. The history panel opens at your mouse.
2. Click a clip, or use **↑ ↓** and **Return**. It's pasted where you were typing.
3. **⌘1–9** pastes one of the first nine clips straight away.

<img src="assets/screenshots/history-panel.png" width="420" alt="History panel with text, image, files and link clips">

### Find a clip

Type to search everything you copied, or use the **All / Text / Images / Files / Links** chips. **⌘F** jumps to the search field.

<img src="assets/screenshots/search.png" width="420" alt="Searching for git in the history panel">

### Preview an image

Select an image clip with **↑ ↓** and a large preview appears above the footer.

<img src="assets/screenshots/image-preview.png" width="420" alt="Image clip selected with a large preview">

### Cut and move files in Finder

1. Select files in Finder and press **⌘X**. A popup shows what was cut.
2. Open another folder and press **⌘V**. The files move there.
3. Press **Esc** to cancel. ⌘Z in Finder moves them back.

<img src="assets/screenshots/finder-cut.png" width="420" alt="Popup saying 3 files cut, open a folder and press ⌘V">

### Remove clips

- Hover a clip (or select it) and click its trash button, or press **⌘⌫**.
- Click the trash button in the header to clear everything. It asks first.

<img src="assets/screenshots/clear-history.png" width="420" alt="Header asking Delete all 7? with Delete and Cancel">

### Move and resize the panel

Drag the header to move it. Drag the right edge, the bottom bar or the bottom-right corner to resize it. Wiklab remembers the size.

### Settings

Change the shortcut, how many clips to keep, Finder cut, launch at login, pausing and ignored apps.

<img src="assets/screenshots/settings.png" width="560" alt="Settings window, General tab">

## Command line

```bash
wiklab            # open Settings
wiklab history    # open the clipboard history panel
```

## Build from source

```bash
brew install xcodegen
xcodegen generate
open Wiklab.xcodeproj    # then ⌘R
```

Set `DEVELOPMENT_TEAM` in `project.yml` to your own Apple team ID. `scripts/readme-media.sh` regenerates the screenshots and demo; `scripts/release.sh` publishes a release and updates the Homebrew cask.

## Support

Wiklab is free. If it saves you time, you can [buy me a coffee on Saweria](https://saweria.co/wiklapandu) or scan the QR code (QRIS, e-wallets, bank transfer). You can also [open the live QR code](https://saweria.co/widgets/qr?streamKey=68588d5cd941fff933a79489a4de867d).

<a href="https://saweria.co/widgets/qr?streamKey=68588d5cd941fff933a79489a4de867d"><img src="assets/support-qr.png" width="200" alt="Saweria QR code for supporting Wiklab"></a>

## License

[MIT](LICENSE). The bundled fonts (Fraunces, IBM Plex Sans, IBM Plex Mono) are under the SIL Open Font License; their license files are in `Wiklab/Resources/Fonts/`.
