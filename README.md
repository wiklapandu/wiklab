# Wiklab

A macOS menu bar app that keeps your clipboard history and lets you cut and move files in Finder with ⌘X / ⌘V, like on Windows.

- **Clipboard history:** text, rich text, images, files and links. Press **⌥V** (you can change it) to search and paste past copies.
- **Finder cut and move:** select files, press ⌘X, open another folder, press ⌘V to move them. Finder does the move, so ⌘Z still undoes it.
- **Private:** password-manager copies are never saved, you can ignore apps or pause, and your clipboard never leaves your Mac.

Requires macOS 14 Sonoma or later.

## Install

```bash
brew install --cask wiklapandu/wiklab/wiklab
```

Wiklab isn't notarized yet, so macOS blocks the first launch. Open it once, then go to **System Settings › Privacy & Security** and click **Open Anyway**.

Finder cut and auto-paste need **Accessibility** access: **System Settings › Privacy & Security › Accessibility** › turn on Wiklab. Clipboard history works without it.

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

Set `DEVELOPMENT_TEAM` in `project.yml` to your own Apple team ID.

## Support

Wiklab is free. If it saves you time, you can [buy me a coffee](https://saweria.co/wiklapandu).
