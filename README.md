# ClipStack

A tiny macOS menu-bar app that remembers your last 10 copies (text and images).

## Build & run
```bash
./build.sh
open ClipStack.app
```
Install permanently: drag `ClipStack.app` into `/Applications`, open it, then enable **Launch at Login** from its menu.

## Use
- Click the clipboard icon in the menu bar, or press **⌥⌘V** anywhere, to see the history.
- Pick an item (or press 1–9, 0) — it is copied and pasted into the app you were using.
- Auto-paste needs **System Settings → Privacy & Security → Accessibility → ClipStack** turned on. Without it, items are only copied (press ⌘V yourself).
- Password-manager copies (marked concealed/transient) are not recorded.
- History is stored in `~/Library/Application Support/ClipStack/` and survives restarts. **Clear History** wipes it.
