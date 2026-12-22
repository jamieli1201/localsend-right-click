# LocalSend right-click

How do I send a file to my phone without opening an app and dragging the file in?

[LocalSend](https://github.com/localsend/localsend) already does the hard part. I just wanted it in the Windows right-click menu. So this adds **Send with LocalSend** when you right-click a file or folder. LocalSend opens with it already selected, and you pick the device.

Windows only.

## Install

1. Install [LocalSend](https://localsend.org) and open it, so the script can find it.
2. Use **Code → Download ZIP** on this page and extract it.
3. Double-click `LocalSend right-click.bat`.

The script isn't signed, so Windows may warn you the first time. It doesn't need admin rights.

If it can't find LocalSend, it asks you to pick `localsend_app.exe`.

## Windows 11

Windows 11 hides entries like this under **Show more options**. The script asks if you want right-click to always open the full menu instead.

- **Yes:** Send with LocalSend is one click away. This changes the menu for everything, not just LocalSend, and closes your open folder windows once.
- **No:** it stays under **Show more options**.

## Undo or update

Run the script again. Choose **R** to remove it, or **U** if you moved LocalSend to another folder.

Remove also turns the full menu back off, but only if this script turned it on.

## What it changes

It's one script, so you can read it before you run it. It only writes to your own user's registry:

| Key under `HKEY_CURRENT_USER\Software\Classes` | What it's for |
|---|---|
| `*\shell\LocalSend` | The menu entry for files |
| `Directory\shell\LocalSend` | The menu entry for folders |
| `CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}` | The full Windows 11 menu, only if you say yes |

## Limits

- If you select several files, have LocalSend open first. Windows starts it once per file, and the open app collects them.
- Windows hides the entry if you select more than 15 files. LocalSend's own **Send to → LocalSend** entry works better for that.

This isn't an official LocalSend project.
