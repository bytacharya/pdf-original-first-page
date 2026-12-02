# `2-pdf-original-first-page.lua`

Keeps page 1 (the cover page) of PDF and DjVu documents rendered in their original appearance even when **Clear background**, **Reflow**, **Contrast**, or **Page crop** are enabled for the rest of the book.

> **Requirement:** Official APK from [KOReader GitHub Releases](https://github.com/koreader/koreader/releases) (`org.koreader.launcher`). 

## Features
- **Original Page 1 Rendering:** Bypasses `KoptInterface` optimizations (`renderOptimizedPage`, `renderReflowedPage`, `getPageBBox`, `getPageDimensions`) and disables `background_cleanup` on page 1 (`gamma = 1.0, saturation = 1.0`), while pages 2+ continue using all document settings normally.
- **In-App Toggle:** Adds **Render PDF first page in original** under the reader's **Document** (`typeset`) top menu (enabled by default). Toggling it clears `DocCache` and immediately redraws the page.

## Installation

### Using a File Browser (On-Device)
1. Download `2-pdf-original-first-page.lua`.
2. Open your device's file browser and navigate to **Internal Storage → `koreader/patches/`** (create the `patches` folder if it doesn't exist).
3. Move `2-pdf-original-first-page.lua` into `koreader/patches/`.
4. Fully close and restart KOReader.

### Using ADB
```bash
adb shell mkdir -p /sdcard/koreader/patches
adb push 2-pdf-original-first-page.lua /sdcard/koreader/patches/
```
Then restart KOReader.
