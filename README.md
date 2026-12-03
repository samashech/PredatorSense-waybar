# PredatorSense-waybar

Fan control, keyboard RGB and a set of desktop widgets for Acer Predator and Nitro laptops, built as plugins for the [Omarchy](https://omarchy.org) shell bar. You don't need PredatorSense, NitroSense or DAMX.

The fan module also runs on plain Waybar, or as a command-line tool with any bar.

> Built and tested on an Acer Predator Helios Neo 16 (PHN16-72) running Omarchy on Arch Linux. Other Predator and Nitro models should work if one of the supported drivers can control their fans. Please open an issue with your model if it works or doesn't.

---

## Contents

- [Components](#components)
- [Requirements](#requirements)
- [Quick start](#quick-start)
- [Setup by component](#setup-by-component)
- [Waybar only (no Omarchy shell)](#waybar-only-no-omarchy-shell)
- [Fan control from the command line](#fan-control-from-the-command-line)
- [Moving widgets on the bar](#moving-widgets-on-the-bar)
- [Where things are stored](#where-things-are-stored)
- [Troubleshooting](#troubleshooting)
- [Uninstall](#uninstall)
- [Development](#development)
- [Repository layout](#repository-layout)

---

## Components

| Component | `install.sh` name | Plugin id | Needs Acer hardware |
|---|---|---|---|
| [Fans](#fans) | `fans` | `samashech.fans` | Yes |
| [Keyboard Sync + key sounds](#keyboard-sync-and-key-sounds) | `keyboard` | `samashech.audio-sync` | RGB: yes. Key sounds: no |
| [Now Bar](#now-bar) | `nowbar` | `samashech.nowbar` | No |
| [Tasks](#tasks) | `tasks` | `samashech.tasks` | No |
| [Cleaner](#cleaner) | `cleaner` | `samashech.cleaner` | No |
| [Bar Pet](#bar-pet) | `pet` | `samashech.pet` | No |
| [Desktop Pets (Nyx)](#desktop-pets-nyx) | `pets` | `samashech.nyx` | No |
| [Study Buddy](#study-buddy) | `study` | `samashech.study` | No |

### Fans
- Auto, Max, or a fixed speed for each fan, with live RPM
- CPU and GPU temperature, without waking a sleeping NVIDIA GPU
- Power profile switching
- Never goes below 30% in manual mode

A bash helper (`fanctl`) drives the kernel's hwmon `pwm` controls (mainline `acer_wmi` or `facer`) or Linuwu-Sense, with a QML panel on top.

### Keyboard Sync and key sounds
- 4-zone RGB synced to whatever is playing, with a beat kick. Modes: pulse, spectrum, wave, theme
- Typing ripple: the zone you type in lights up and spreads outward
- Notification flash: blinks on new notifications, red for critical, never during Do Not Disturb
- Mechanical key sounds: Blue (clicky), Brown (thocky) or Typewriter (bell on Enter), with a volume slider. Works with any keyboard

`kbsync` reads the audio output with `parec`, runs a small FFT with beat detection, and writes zone colors to the `facer` driver's `/dev/acer-gkbbl-*` devices. `keysound` synthesizes its clicks at startup (no audio files), reads key presses from `/dev/input`, and plays them through a low-latency `pacat` stream.

### Now Bar
- Media card: cover art, seek bar, play/pause/skip, output device picker
- The next 4 songs in your Spotify queue, with cover art; tap one to jump to it
- Save the current song to your library

Works with any MPRIS player. The Spotify queue comes from the Spotify Web API through a PKCE login, so no client secret is needed.

### Tasks
- Top 5 apps by CPU, RAM and GPU, with helper processes grouped (all of Brave counts as one)
- VRAM per app
- Samples only while the panel is open

Reads `/proc` and Intel DRM fdinfo, and calls `nvidia-smi` only when the NVIDIA GPU is already awake.

### Cleaner
- Shows the size of each cache: uv, mise, pip, npm, Cargo, VS Code, browsers, Spotify and more
- Tick what to clear; apps that are running are skipped
- Old package versions, crash dumps and old logs, behind one password prompt

Only known cache folders are touched, using each tool's own clean command where it has one. Nothing is deleted unless you tick it.

### Bar Pet
- A small creature in your bar: dances to music, sleeps when you're away, sweats when the CPU is hot
- Eats the cache the Cleaner frees, and shows a heart when you click it
- Remembers its age, what it has eaten and how often it was petted

### Desktop Pets (Nyx)

> **Adult content.** The characters' dialogue is flirty and sexually explicit. It is included when you run `./install.sh` with no arguments; name the components you want to leave it out.

- A bar character (Nyx, Casse, Vesper, Momo, Sera, Roxy or Lilith) whose face reacts to music, CPU heat, idle and battery
- Optional roaming: characters walk, sit and jump across your window tops and interact with each other; drag and toss them around
- Optional voice lines through a local Kokoro TTS model (`nyxvoice`), and keyboard RGB that follows the mood (`nyxrgb`)

### Study Buddy
- Start and stop study sessions from the bar, with a stats card and a 7-day focus strip
- Detects subjects and topics across YouTube, PDFs, notes, articles and AI chats
- Tracks distractions, with an optional gentle nudge
- One-click re-tagging that learns your rules, and a one-click Markdown daily summary

Runs fully on your machine: Hyprland's active window and browser MPRIS metadata, in-memory `grim` + `tesseract` OCR (screenshots are never written to disk), and an optional local Ollama model. Data is stored in SQLite.

---

## Requirements

- **[Omarchy](https://omarchy.org)** with its shell (`omarchy-shell`). Without it, only the [fan module for Waybar](#waybar-only-no-omarchy-shell) works.
- **Python 3**. The helpers use the standard library only.
- **For Fans and keyboard RGB:** an Acer Predator or Nitro laptop and one supported driver (see [Fans setup](#fans-1)).

Each component's extra system packages are listed in [`requirements.txt`](requirements.txt), with Arch and Ubuntu names. They are OS packages: don't run `pip install -r` on that file.

On Arch, the packages for every component:

```bash
sudo pacman -S --needed libpulse dbus xdg-utils pacman-contrib polkit \
  grim tesseract tesseract-data-eng wl-clipboard libnotify python-pillow \
  power-profiles-daemon jq
```

`nvidia-utils` (GPU temperature and per-app GPU use) and `ollama` (Study Buddy) are optional.

---

## Quick start

### Option 1: let an AI agent do it (recommended)

[`agent.md`](agent.md) is a step-by-step setup guide written for coding agents. Give it to Claude Code, Codex or a similar agent and ask it to follow it. The agent checks your laptop, installs only the drivers you're missing, asks before every `sudo` command, and puts the widgets on your bar.

### Option 2: install by hand

```bash
git clone https://github.com/samashech/PredatorSense-waybar
cd PredatorSense-waybar

./install.sh --list           # show component names
./install.sh                  # install everything
./install.sh fans keyboard    # or only the ones you name
```

`install.sh` copies each plugin to `~/.config/omarchy/plugins/`, validates it, and adds it to the bar. It never uses `sudo`. If an older copy of a plugin exists, it is moved to `~/.local/state/predator-suite/backup-<time>/` first, and running the script again is safe.

Then finish the setup for the components you installed, below. If a widget doesn't appear, run `omarchy restart shell`.

---

## Setup by component

Commands below assume you are in the repo folder.

### Fans

**1. Check which driver is active:**

```bash
bash plugins/samashech.fans/fanctl status
```

| `backend` line | Meaning | What to do |
|---|---|---|
| `hwmon` | Mainline `acer_wmi` or `facer` exposes the fans | Go to step 3 |
| `linuwu` | Linuwu-Sense is loaded | Go to step 3 |
| `none` | No fan control yet | Go to step 2 |

**2. Get a driver** (only if `backend none`). Use exactly one; they all bind the same device and must not be loaded together.

- **Mainline `acer_wmi`** ships with the kernel. Some models need the `predator_v4` option:

  ```bash
  sudo modprobe -r acer_wmi; sudo modprobe acer_wmi predator_v4=1
  bash plugins/samashech.fans/fanctl status     # backend hwmon now?
  # if yes, make it permanent:
  echo 'options acer_wmi predator_v4=1' | sudo tee /etc/modprobe.d/acer-wmi-predator.conf
  ```

- **[`facer`](https://github.com/cleyton1986/predator-sense)** also unlocks keyboard RGB, so pick it if you want Keyboard Sync. Follow its README.
- **[Linuwu-Sense](https://github.com/0x7375646F/Linuwu-Sense)**. Follow its README; it builds with DKMS and needs headers for your running kernel.

**3. Allow fan control without `sudo`.**

With backend `hwmon`, install the udev rule, which gives the `predator-fans` group write access to the fan controls:

```bash
sudo groupadd -f predator-fans
sudo usermod -aG predator-fans "$USER"
sudo install -m 0644 udev/99-predator-fans.rules /etc/udev/rules.d/
sudo udevadm control --reload-rules
for h in /sys/class/hwmon/hwmon*; do [ "$(cat $h/name)" = acer ] && sudo udevadm trigger --action=change "$h"; done
```

With backend `linuwu`, add yourself to its group instead: `sudo usermod -aG linuwu_sense "$USER"`.

Log out and back in. To test before that:

```bash
sg predator-fans -c "bash plugins/samashech.fans/fanctl set 1 manual 60"
sleep 5; bash plugins/samashech.fans/fanctl status    # CPU fan RPM should change
bash plugins/samashech.fans/fanctl auto
```

If the RPM doesn't change, your model's firmware ignores manual fan control.

### Keyboard Sync and key sounds

**RGB** needs the [`facer`](https://github.com/cleyton1986/predator-sense) driver. Check that it is working:

```bash
ls -l /dev/acer-gkbbl-0 /dev/acer-gkbbl-static-0
/usr/bin/python3 -I plugins/samashech.audio-sync/kbsync probe
```

Notes:
- `facer` replaces mainline `acer_wmi` and conflicts with Linuwu-Sense and DAMX.
- Some models (for example PHN16S-71, PHN16-73 and AN16S-61) drive keyboard RGB through a separate HID chip that `facer` doesn't use. On those, only key sounds work.

**Typing ripple and key sounds** read key presses from `/dev/input`, which needs the `input` group:

```bash
sudo usermod -aG input "$USER"     # takes effect at next login
```

Be aware that the `input` group can read every key press on the machine. These helpers only use the key code to place a ripple or play a click, and never store or send it.

**Test the key sounds:**

```bash
/usr/bin/python3 -I plugins/samashech.audio-sync/keysound demo blue
```

All settings, including the key sound switch, are in the Keyboard Sync panel. Right-click the bar icon to toggle audio sync.

### Now Bar

The media card works with any player straight away. For the Spotify queue (one-time setup):

1. Create an app at the [Spotify developer dashboard](https://developer.spotify.com/dashboard).
   - Redirect URI: exactly `http://127.0.0.1:8898/callback`
   - APIs: tick **Web API**
   - In Development Mode, Spotify requires the app owner to have **Premium**.
2. Copy the app's **Client ID**. You don't need the client secret.
3. Log in:

   ```bash
   NOWQ=~/.config/omarchy/plugins/samashech.nowbar/nowq
   "$NOWQ" setup <client-id>
   "$NOWQ" login     # opens your browser
   "$NOWQ" queue     # with Spotify playing: "auth ok" and up to 4 "q" lines
   ```

`INVALID_CLIENT: Invalid redirect URI` means the redirect URI in the dashboard doesn't match exactly.

### Tasks

Nothing to set up. Install `nvidia-utils` for NVIDIA per-app numbers.

### Cleaner

Install `pacman-contrib` for the "old package versions" item (Arch only). To see what it would find without deleting anything:

```bash
/usr/bin/python3 -I plugins/samashech.cleaner/sweep scan
```

### Bar Pet

Nothing to set up. To rename it:

```bash
omarchy-shell samashech.pet rename <name>
```

### Desktop Pets (Nyx)

Nothing to set up for the bar character. Roaming, voice lines and keyboard mood lighting are switched on in its panel.

- Mood lighting needs the `facer` driver, like Keyboard Sync.
- Voice lines need the Kokoro v1.0 ONNX model (`kokoro-v1.0.onnx` and `voices-v1.0.bin`). Set `KOKORO_DIR` at the top of `nyxvoice` to the folder that holds them.

### Study Buddy

Install `grim tesseract tesseract-data-eng wl-clipboard libnotify`. For better subject detection, install [Ollama](https://ollama.com) and pull a small model; it runs on the CPU by default, so the NVIDIA GPU stays asleep:

```bash
ollama pull gemma3:4b
/usr/bin/python3 -I plugins/samashech.study/studyctl probe    # checks the tools it needs
```

Right-click the bar icon to start or stop a session; middle-click to pause.

---

## Waybar only (no Omarchy shell)

The fan module runs on any Waybar setup. Do [Fans setup](#fans-1) first, and install `jq` and `power-profiles-daemon`.

1. Install the scripts:

   ```bash
   install -Dm 0755 plugins/samashech.fans/fanctl ~/.local/bin/predator-fanctl
   install -Dm 0755 waybar/predator-fans-waybar ~/.local/bin/predator-fans-waybar
   ~/.local/bin/predator-fans-waybar     # should print one line of JSON
   ```

2. Back up your Waybar config and style sheet (usually `~/.config/waybar/config.jsonc` and `style.css`).
3. Add `"custom/predator-fans"` to `modules-left`, `modules-center` or `modules-right`.
4. Paste the block from [`waybar/module.jsonc`](waybar/module.jsonc) into the top-level object of the config.
5. Append [`waybar/style.css`](waybar/style.css) to your style sheet.
6. Reload: `pkill -SIGUSR2 waybar`.

| Action | Effect |
|---|---|
| Click | Toggle Auto / Max |
| Scroll | Fan speed ±10% |
| Right-click | Next power profile |
| Hover | RPM, temperatures, power profile |

The module refreshes on signal 9. If another module already uses it, change `9` in all four places in `module.jsonc`.

---

## Fan control from the command line

After installing `predator-fanctl` as above, you can use it from a terminal, a keybinding or another bar:

```bash
predator-fanctl status                 # backend, RPM, mode, temperatures
predator-fanctl auto                   # both fans back to the firmware curve
predator-fanctl max                    # both fans at 100%
predator-fanctl toggle                 # Auto <-> Max
predator-fanctl set 1 manual 60        # CPU fan (1) at 60%; GPU fan is 2, or use "all"
predator-fanctl bump +10               # nudge both fans up 10%
```

Manual speeds are limited to 30–100%.

On Omarchy, a keybinding in `~/.config/hypr/bindings.lua` can open the fan panel directly, for example on the PredatorSense key:

```lua
o.bind("XF86Presentation", "Fan control", { panel = "samashech.fans" })
```

---

## Moving widgets on the bar

`install.sh` places the widgets like this:

| Widget | Section |
|---|---|
| Fans, Keyboard Sync | Just after the clock (`centerEnd`) |
| Now Bar | Just before the clock (`centerBegin`) |
| Bar Pet, Nyx | After the workspaces (`left`) |
| Cleaner, Tasks, Study Buddy | End of the bar (`right`) |

To move one:

```bash
omarchy bar move <plugin-id> --section <section> [--index N | --after <id>]
```

Avoid the `center` section, because widgets there push the clock off center.

---

## Where things are stored

| Path | Contents |
|---|---|
| `~/.config/omarchy/plugins/samashech.*` | Installed plugins |
| `~/.local/state/omarchy-audio-sync/` | Keyboard Sync and key sound settings |
| `~/.local/state/omarchy-nowbar/` | Spotify login token (mode 600) |
| `~/.cache/omarchy-nowbar/` | Cover art cache |
| `~/.local/state/omarchy-pet/` | Bar Pet memory |
| `~/.local/state/omarchy-study/` | Study Buddy database and rules |
| `~/.local/state/predator-suite/` | Backups made by `install.sh` |

Nothing is sent anywhere, except Spotify API calls for the Now Bar queue.

---

## Troubleshooting

| Problem | Try |
|---|---|
| A widget doesn't appear | `omarchy restart shell`, then `journalctl --user -b \| grep -i samashech` |
| Fans panel says no driver | `bash plugins/samashech.fans/fanctl status`; see [Fans setup](#fans-1) |
| Fan speed doesn't change | Log out and back in after adding the group; check `ls -l /sys/class/hwmon/*/pwm1` |
| Keyboard doesn't light up | `kbsync probe` should say `device ok`; you need `facer`, not mainline `acer_wmi` |
| No typing ripple or key sounds | `id -nG` should include `input`; log out and back in |
| Spotify queue is empty | Run `nowq queue` and check that it says `auth ok` |
| Waybar module is blank | Run `~/.local/bin/predator-fans-waybar` and check Waybar's output for JSON errors |

---

## Uninstall

```bash
predator-fanctl auto 2>/dev/null || bash plugins/samashech.fans/fanctl auto   # hand fans back to the firmware

for id in fans audio-sync nowbar tasks cleaner pet nyx study; do
  omarchy plugin remove samashech.$id
done

# optional: settings and data
rm -rf ~/.local/state/omarchy-{audio-sync,nowbar,pet,study} ~/.cache/omarchy-nowbar \
       ~/.local/bin/predator-fanctl ~/.local/bin/predator-fans-waybar
```

If you added the fan permission rule or the `acer_wmi` option, remove them too:

```bash
sudo rm -f /etc/udev/rules.d/99-predator-fans.rules /etc/modprobe.d/acer-wmi-predator.conf
sudo udevadm control --reload-rules
```

Remove `facer` or Linuwu-Sense with their own uninstallers.

---

## Development

Omarchy loads plugins from `~/.config/omarchy/plugins/` and doesn't allow symlinks there, so that folder can't be this repo. Edit and test the live copies, then copy them back before committing:

```bash
./sync-from-system.sh --dry   # preview what changed
./sync-from-system.sh         # copy live plugins into plugins/
```

Only plugins already tracked under `plugins/` are synced.

---

## Repository layout

```
plugins/<id>/          one folder per Omarchy shell plugin (manifest, QML panel, helpers)
install.sh             copy plugins into place and add them to the bar
sync-from-system.sh    copy your live plugins back into the repo
agent.md               full setup guide for AI agents
requirements.txt       system packages per component (Arch and Ubuntu)
waybar/                Waybar fan module: script, config block, styles
udev/                  rule that grants fan control to the predator-fans group
```

---

## Credits

- [predator-sense](https://github.com/cleyton1986/predator-sense) for the `facer` driver
- [Linuwu-Sense](https://github.com/0x7375646F/Linuwu-Sense)
- [Omarchy](https://omarchy.org)
