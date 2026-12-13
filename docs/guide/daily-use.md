---
title: Daily use
---

Start **vphone-windows** from the Start menu. Click to tap, drag to swipe, and hold the mouse button for a long press. Type with the keyboard. The mouse supplies one finger. Hold Ctrl and drag to pinch. Keys and a controller can be bound to places on the screen; see [Game controls](game-controls.md).

![Settings in the Windows window](../images/window-settings.png)

## Phone menu

| Item | Shortcut | Action |
|---|---|---|
| Install app... | Ctrl+I | Choose an unencrypted `.ipa`; see [Install apps](install-apps.md) |
| Game controls > Off / profile name | | Disable mappings or load a profile |
| Game controls > Edit... | | Edit a phone-folder profile in Notepad |
| Game controls > Reload | Ctrl+G | Load the edited file or reload the active profile |
| Game controls > Show mouse position | | Toggle picture coordinates in the status bar |
| Apps... | | List, open or remove installed apps |
| Home | Ctrl+H | Go Home, or unlock if locked |
| Lock / Wake | Ctrl+L | Lock the phone or wake a blanked screen |
| Fold / Unfold | Ctrl+F | Open or close an iPhone Duo; other phones do not have this item |
| Auto-lock > Never | | Disable automatic locking |
| Auto-lock > After 2 minutes | | Set the delay |
| Auto-lock > After 5 minutes | | Set the delay |
| Background services > Fewer (no Siri, Wallet, Find My, App Store...) | | Apply the trimmed service profile from the next start |
| Background services > All | | Restore disabled services from the next start |
| Jailbreak > Install Irisin... | | After a question, install the Irisin package manager and a root folder for packages, then open Irisin |
| Jailbreak > Remove... | | After a question, remove Irisin and that folder with every package in it |
| Turn on OpenGL ES... | | For a phone made before 0.5.32, answer Yes in the OpenGL ES box while it is running, then shut it down and start it again; see [Compatibility](../compatibility.md#why-opengl-es-fails) |
| Set location... | | Turn Location Services on and set the phone's position to the latitude and longitude you type |
| Volume up | Ctrl+Up | Raise volume |
| Volume down | Ctrl+Down | Lower volume |
| Mute | Ctrl+M | Switch Silent Mode on or off, as the ring/silent switch does; iOS ignores a second press within about a second |
| Screenshot | Ctrl+S | Save a JPEG screenshot |
| Open screenshot folder | | Open the screenshot directory in Explorer |
| Pause | Ctrl+P | Stop the whole phone, or let it go on; see below |
| Export phone... | | Shut down, then export to a new ZIP file |
| Switch phone... | | Shut down, then show the list of phones |
| Shut down | | Close through the shutdown confirmation |

**Pause** stops the virtual phone's processors and keeps everything as it is. Paused, the emulator used 0.02 processor cores instead of several, but it keeps its memory (9 to 10 GB here). Press Ctrl+P again and iOS goes on from the same picture; the clock is set again. Measured on 2026-12-07 with one phone, paused for up to three minutes; longer pauses have not been tested. Shutting down or restarting Windows ends a paused phone like a power cut, so shut iOS down first.

Auto-lock writes the phone setting and takes effect within about 20 seconds. Sound is raised four times on the PC side, because iOS plays to the emulated sound device at about a twentieth of full scale; `VPHONE_SOUND_GAIN` (1 to 16) changes that before the phone starts. How late it comes has not been measured.

Screenshots go into `vphone` inside your Windows Pictures folder. Names use `vphone-yyyyMMdd-HHmmss.jpg`. The status bar reports **Saved NAME (Phone > Open screenshot folder)**. Use **Open screenshot folder** to find the actual directory, including when Windows redirects Pictures.

**Phone > Turn on OpenGL ES...** changes nothing unless you choose it. (A phone made with the
0.5.36 tools archive or later gets the same change once, by itself, at its first start.) It keeps the original
kernel on the phone as `kernelcache.before-opengles`; there is no undo menu. The command-line
form was verified on 2026-12-12 on an iPhone 16 with iOS 27.0.1; the menu itself was not clicked.
See [Compatibility](../compatibility.md#why-opengl-es-fails) for the operation and testing limits.

## Jailbreak

The phone made by this project is Apple's research phone with its checks already relaxed, so
no exploit is involved. What **Phone > Jailbreak > Install Irisin...** adds is the usual
second half: a package manager and a place for its packages. It calls the bootstrap that the
phone's control service (from vphone-cli) carries: the Irisin app and its service, in a root
folder of their own under `/private/var/containers/Bundle/Application/` (the "roothide"
layout). Nothing is installed unless you choose it, and the window asks first.

**Phone > Jailbreak > Remove...** takes Irisin and that folder away again, without a restart.

Checked on the test PC, 2026-12-11, on an iPhone 16 with iOS 27.0.1: the install took 5 to
10 seconds, Irisin 5.1.8 opened and showed its welcome page, it was still there after the
phone was shut down and started, and install, remove, install again all worked.

### Packages and SSH

Irisin alone has no `apt`, `dpkg` or shell. The base system comes as one package:

1. In Irisin, add two sources: `https://apt.owngoal.dev` (it offers it on its first page) and,
   with **Add Repository > Add Advanced Source**, URL `https://stripe.owngoal.dev`, suite
   `1900`, components `main`. Without the second, the next step fails with "Some package
   requirements could not be matched" (`apt`, `dpkg` not found).
2. Search for **OwnGoal Bootstrap for vphone**, tap **INSTALL**, then **Confirm**. That only
   queues about 90 packages. Open the queue, tap **Execute**, and answer **Bootstrap Install**
   when Irisin says `dpkg Is Not Installed`.
3. When the queue reads **Completed**, the phone has apt, dpkg, bash, zsh, sudo, the usual
   command-line tools and an SSH server, which starts by itself at every start.

To log in from the PC, use **Phone > Jailbreak > Open SSH** (from release 0.5.38). It opens a
window with `ssh` logged in as `mobile`, and the status bar names the port and key. The phone's
network is QEMU's own, so nothing reaches its port 22 by itself: the menu asks the emulator to
forward a port on the PC (`127.0.0.1:2222`, or the next free one up to 2241) to it, until the
emulator stops. It makes a key at `%USERPROFILE%\.ssh\vphone_ed25519` if there is none and
puts it into the `mobile` user's `authorized_keys` through the control service, because the
bootstrap gives `mobile` no password. It needs Windows' own OpenSSH client (Settings > System >
Optional features > OpenSSH Client, there by default on Windows 11). With no jailbreak, or with
no SSH server yet, the status bar says so. From a copy of this repository,
`tools/phone-ssh.py` does the same without opening a window and prints the `ssh` command. The shell's `/` is the jailbreak's root folder; the phone's own files are under
`/rootfs`. `sudo` asks for a password that `mobile` does not have, so install packages in
Irisin, not with `apt` over SSH.

Checked on the test PC, 2026-12-13, on an iPhone 16 with iOS 27.0.1, twice: the base system
installed in 4 to 6 minutes, `tree` then installed from Irisin and ran over SSH, packages and
the SSH server were still there after a shutdown and a start, and **Remove...** took the root
folder and everything in it away in 11 seconds (Irisin kept its list of sources). Not checked:
tweaks, root over SSH, an iPhone Duo or iPad mini.

The phone uses the PC's network. A home network's security filter can block these sources:
on an AT&T line, `owngoal.dev` and `roothide.github.io` were blocked as "malware" until they
were allowed in AT&T Smart Home Manager. Irisin then shows the source as **Unavailable**, and
`curl.exe http://apt.owngoal.dev/` on the PC returns the provider's block page instead of the
site.

Know before you use it:

- Packages are other people's software and can stop the phone from starting. Use
  **Phone > Export phone...** first if you want a way back.
- A restart from inside iOS (a package that asks for one, for example) works from release
  0.5.26: the window stays and iOS comes back in it, in about a minute on the test PC. Before
  0.5.26 such a phone did not come back, and had to be shut down and started.
- It does not change which apps run: only unencrypted `.ipa` files are supported, as before.

## Fold and unfold an iPhone Duo

![An unfolded iPhone Duo in the Windows window](../images/window-duo.png)

**Phone > Fold / Unfold** (Ctrl+F) opens or closes the phone. Open, iOS shows its wide inner display and the
window turns with it; apps such as Settings change to two columns. Folding locks the phone, so press
Ctrl+H to go on. A phone that was shut down open starts open. Since 0.5.4 the
folded window is as high as the unfolded one and about half as wide.

After a start, give an iPhone Duo about five minutes. Until then its Home Screen can stand still, a tap
can be carried out late, and iOS can close an app that does not answer in time, also when you unfold
the phone with an app open.

## View menu

| Item | Shortcut |
|---|---|
| Actual size | Ctrl+1 |
| 75% | Ctrl+2 |
| 50% | Ctrl+3 |
| Fit to screen | Ctrl+0 |
| Rotate left | Ctrl+Left |
| Rotate right | Ctrl+Right |

The Rotate items turn the window and, since 0.5.28, tell iOS that the device was turned: an iPad
mini goes to landscape. See [Rotation and pinch](game-controls.md#rotation-and-pinch).

Rotation turns the picture only; iOS is not told to turn. Use it for games that draw in landscape.

The shell limits the size to the screen's working area. You can also drag the window edges; the picture scales with it. The window initially leaves part of the screen free. The status bar shows zoom along with startup state, action results and install progress.

## Help menu

| Item | Action |
|---|---|
| Website | Open the project site |
| Discord | Open the project Discord |
| Telegram | Open the project Telegram |
| Follow on X | Open the linked X page |
| The phone does not start | Open [what to do](troubleshooting.md#recovery-mode) about a phone that stops in recovery mode |
| Report a problem | Open GitHub issues |
| Save logs for a report... | Write one ZIP with the phone folder's `qemu.err.log`, `serial.log`, `qemu.out.log`, `restore-info.json` and `gfx-res` (the last 8 MB of each), after a crash of the emulator also `qemu.err.crash.log` and the newest `crash-*.dmp` (since 0.5.29), and an `info.txt` with the app version, the status-bar text, Windows, processor, graphics card and driver, and memory. With `REIMS_VGPU_TRACE` set ([Command line](../command-line.md)), the graphics trace too. Nothing is sent; attach the file to your report. It works while the phone is running or stuck. The logs can contain folder names from your PC |
| Check for updates | Check GitHub's public release list now |
| About | Show the app version and project information |

The current source includes **Follow on X**. At startup the app checks GitHub's public release list once. If a newer version exists, the status bar offers **Version X is available**. Nothing is sent except that request. Download and run the new installer yourself; see [Install](install.md#update).

## Shut down and change phones

Close the window or choose **Phone > Shut down**, then confirm. This requests a clean iOS shutdown, which took about 20 seconds in testing. Let it finish before starting again, copying the phone folder or replacing the emulator. If iOS seems stuck while shutting down, closing the window again asks "iOS is still shutting down. Stop it now?"; stopping it is like pulling the power, so use it only when the shutdown does not finish.

The window helper and iOS are separate processes. Forcibly closing the helper can leave iOS running without a picture. From the install folder, request shutdown with:

```powershell
.\vphone.cmd -Stop
```

Every phone is a folder of its own, with its own iOS, apps and data. With one phone the app starts it
directly. With two or more it first shows the list, with the one used last selected: press Enter or
double-click one to start it. **Phones** in the Start menu always shows the list.

| Button | What it does |
|---|---|
| Start | Start the selected phone |
| Make a phone... | [Make](phone-folder.md) an iPhone 16, an iPhone Duo or an iPad mini |
| Add a phone folder... | Add a phone folder that is already on this PC |
| Open an exported phone... | Unpack a phone from [another PC](move-to-another-pc.md) and add it |
| Remove from list | Forget the phone; its files stay where they are |

**Phone > Switch phone...** shuts the running phone down and shows the list. One phone runs at a time.
A phone whose folder or drive is missing is shown as **(not found)**.

From the install folder, this starts a phone and adds it to the list:

```powershell
.\vphone.cmd -VM "C:\vphone\ios27"
```

## Move a phone to another PC

**Phone > Export phone...** writes the phone to one ZIP file, and **Open an exported phone...** opens
it on the other PC. The steps are in [Move to another PC](move-to-another-pc.md).

## Performance options

Wait through the first few minutes of iOS background work before judging performance. QEMU uses performance cores by default on detected hybrid CPUs; where there are few of them, graphics and disk work moves to the efficiency cores. To compare all host cores, use:

```powershell
.\vphone.cmd -AllCores
```

The paired tests found steadier scrolling with performance-core pinning. Non-hybrid CPUs, multiple processor groups and detection failures retain the existing affinity. More host or guest CPUs did not solve the serial launch bottleneck.

Trimming services is optional, not automatic. Choose
**Phone > Background services > Fewer (no Siri, Wallet, Find My, App Store...)** to disable
background services for those features. Weather and `com.apple.generativeexperiencesd`
remain enabled. **Phone > Background services > All** restores disabled services.
Restart the phone for either choice to take effect.

With Python available, the command-line option from the install folder is:

```powershell
python vphoned.py services trimmed
```

Reboot the phone for it to take effect. It keeps Weather by default. In the recorded comparison it reduced idle use from 0.58 to 0.41 host cores; scrolling was within noise. Restore disabled services on the next boot with:

```powershell
python vphoned.py services none
```

See [Benchmarks](../benchmarks.md) for conditions and caveats and [Command line](../command-line.md) for more controls.
