<p align="center"><img src="assets/icon.png" width="160" alt="KeyGlow icon"></p>

<h1 align="center">KeyGlow</h1>

<p align="center">Keeps your MacBook's keyboard backlight at the dimmest level that still lights the keys.</p>

---

macOS's brightness keys skip from "off" straight to a level that's often too bright in a dark room. KeyGlow sets the backlight to the hardware's lowest lit level, below the lowest step the keys give you. It turns off auto-brightness so the light sensor doesn't change the level, and sets it again after sleep, wake and login.

It runs in the menu bar and doesn't show a Dock icon.

## Install

1. Download **KeyGlow-x.y.z.dmg** from the [latest release](https://github.com/plexy1/KeyGlow/releases/latest).
2. Open it and drag **KeyGlow** into **Applications**.
3. Open KeyGlow from Applications. The first time, macOS will block it because it isn't notarized by Apple:
   - Go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway** next to the KeyGlow message.
   - Or run this in Terminal: `xattr -dr com.apple.quarantine /Applications/KeyGlow.app`
4. Leave **Open KeyGlow at login** checked in the welcome box if you want it running all the time.

If you open KeyGlow from anywhere else, such as Downloads, it offers to move itself to Applications.

## Using it

Click the light icon in the menu bar:

| Item | What it does |
| --- | --- |
| **Set to Minimum** (⌘M) | Sets the backlight to your minimum level |
| **A Little Brighter / Dimmer** | Adjusts your minimum, if the lowest level is too faint to see; KeyGlow remembers it |
| **Reset to Lowest Possible** | Goes back to the hardware floor |
| **Turn Off** | Turns the backlight off |
| **Give Control Back to macOS** | Turns auto-brightness back on |
| **Open at Login** | Starts KeyGlow when you log in |

macOS still turns the backlight off after the keyboard has been idle for a while. It comes back at your minimum when you type.

## Requirements

- A Mac with a built-in backlit keyboard
- macOS 13 Ventura or later (Apple Silicon or Intel)

## How it works

macOS has no public API for keyboard brightness. KeyGlow loads the `KeyboardBrightnessClient` class from Apple's private **CoreBrightness** framework and sets the brightness to `0.0001`. The hardware has a floor, so any value that small lands on the dimmest level where the LEDs are still on (about 0.1 nits on an M-series MacBook, against about 13 at a typical setting).

Because it uses a private framework, a future macOS update could break it.

## Build from source

You need the Xcode Command Line Tools (`xcode-select --install`).

```bash
scripts/build.sh      # build/KeyGlow.app (universal)
scripts/make-dmg.sh   # build/KeyGlow-<version>.dmg
```

The version comes from the `VERSION` file. The app is ad-hoc signed. `make-dmg.sh` asks Finder to lay out the installer window, so macOS may ask you to let Terminal control Finder.

## License

[MIT](LICENSE)
