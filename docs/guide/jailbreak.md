# Jailbreak

The **Phone > Jailbreak** menu puts a package manager, a Unix base system and an SSH server on a
phone made by this project. This page explains what it does, how to use it, what works and what
does not. Everything here was tried on the test PC (Intel Core i9-14900F, NVIDIA RTX 4080 SUPER,
Windows 11) on 2026-12-13, on an iPhone 16 with iOS 27.0.1 and an iPhone Duo with iOS 27.1.0,
with releases 0.5.37 and 0.5.38, and for tweaks with the code of 0.5.40. The iPad mini was
not tried.

## What it is

A jailbreak on a real iPhone has two parts. An exploit gets around iOS's protections (code
signing, the sandbox, the read-only system volume), and then a package manager is installed with
a place for its packages.

The phone made here needs only the second part. It is Apple's research phone, and the maker
patches its boot chain, kernel and system volume while the phone is made. No exploit runs, and
there is nothing that an iOS update could close: the phone gets no updates.

What the menu installs comes from the phone's control service (vphoned, from vphone-cli), which
runs inside iOS as root:

- **Phone > Jailbreak > Install Irisin...** asks first, then calls the service's
  `bootstrap.install` in the "roothide" layout. The service downloads the latest Irisin package
  manager from its GitHub releases, checks its SHA-256 digest and package fields, and unpacks it
  into a folder of its own under `/private/var/containers/Bundle/Application/`, named `.jbroot-`
  and 16 hexadecimal digits. It builds the folders and links a package manager expects inside it
  (`etc`, `var`, `tmp`, links to `/dev` and to the real root as `rootfs`, the user databases,
  the loader links), registers Irisin as an app and starts its service. It took 6 to 9 seconds.
- **Phone > Jailbreak > Remove...** calls `bootstrap.uninstall`. It stops the service,
  unregisters the apps and deletes the folder with everything in it. It took 8 to 11 seconds
  with about 90 packages installed, and needs no restart.
- **Phone > Jailbreak > Open SSH** (from 0.5.38) opens a window with `ssh` logged in to the
  phone. See [SSH](#ssh) below.
- **Phone > Jailbreak > Fix tweak signatures** (from 0.5.40) marks the jailbreak's
  libraries so that iOS lets tweaks load. A phone made with 0.5.43 or later does this itself and
  does not need it. See [Tweaks](#tweaks-do-not-work) below.

Nothing outside the folder is changed, so **Remove...** returns the phone to how it was, apart
from what a package changed outside the folder on its own.

## Before you start

- **Export first.** Packages are other people's software. Use **Phone > Export phone...** if
  you want a copy to go back to.
- **The network.** Irisin and the packages come from the internet, through the PC's network. A
  security filter on the home network can block the sources. On an AT&T line, the gateway's
  filter marked `owngoal.dev` and `roothide.github.io` as malware: Irisin showed the source as
  **Unavailable**, and `curl.exe http://apt.owngoal.dev/` on the PC returned the provider's
  block page. Allowing the two names in AT&T Smart Home Manager fixed it.
- **Apps.** The jailbreak does not change which apps run: only unencrypted `.ipa` files are
  supported, as before.

## Install the base system

Irisin alone has no `apt`, `dpkg` or shell. They come as one package, which depends on about 90
others.

1. **Phone > Jailbreak > Install Irisin...**, then **Yes**. Irisin opens.
2. On Irisin's first pages: **Next**; on **Add Repositories**, tap **Add All** to add both
   **OwnGoal Stripe** (`https://stripe.owngoal.dev`, suite `1900`) and **OwnGoal Packages**
   (`https://apt.owngoal.dev`); **Next**; read the notice that the software comes without
   warranty, then **Get Started**.
3. Search for **OwnGoal Bootstrap for vphone**, open it and tap **INSTALL**, then **Confirm**.
   That only downloads and queues the packages (90 of them).
4. Tap **OPEN QUEUE**, then **Execute**. Irisin says `dpkg Is Not Installed`; choose
   **Bootstrap Install**, which places every package's files before any package's script runs.
5. Wait for **Completed**. It took 4 to 7 minutes. Keep Irisin in front and the phone unlocked:
   one run where the screen locked took over 10 minutes.
6. Irisin then reloads the Home Screen (or offers **Reload Home Screen**). If the screen stays
   black, press Home (**Ctrl+H**). The Home Screen then has the OwnGoal apps: Irisin, Fila (a
   file manager), Inspector (a process viewer), iGhostVT (a terminal) and Xrash (crash reports).

If only OwnGoal Packages was added, step 3 stops with "Some package requirements could not be
matched": add the second source with **Repositories > Add Repository > Add Advanced Source**, URL
`https://stripe.owngoal.dev`, suite `1900`, components `main`. The components field shows `main`
as a placeholder; type it, or **Add** stays grey.

The base system has apt 2.9.4, dpkg, bash, zsh, dash, sudo, coreutils and the usual command-line
tools, curl, wget, vim, nano, htop and OpenSSH 9.7. The SSH server starts by itself at every
start of the phone. Packages and the server were still there after a shutdown and a start.

Other packages install the same way: search, **INSTALL**, **Confirm**, **OPEN QUEUE**,
**Execute**.

## SSH

The phone is on QEMU's own network, behind the emulator, so nothing on the PC reaches its port 22
by itself. **Phone > Jailbreak > Open SSH**:

1. asks the emulator to forward a port on the PC, `127.0.0.1:2222` (or the next free one up to
   2241), to the phone's port 22, until the emulator stops. Only this PC can reach it;
2. makes a key at `%USERPROFILE%\.ssh\vphone_ed25519` if there is none, and puts it into the
   `mobile` user's `authorized_keys` through the control service. The base system gives `mobile`
   no password, so a key is the way in;
3. reads the phone's SSH host key through the control service and writes it to
   `%USERPROFILE%\.ssh\vphone_known_hosts`, so `ssh` checks the phone strictly (from 0.5.39; see below);
4. opens a window with Windows' own `ssh` logged in as `mobile`. The status bar names the port
   and the key.

It needs the Windows OpenSSH client (Settings > System > Optional features > OpenSSH Client,
there by default on Windows 11). If something is missing, the status bar says so: "there is no
jailbreak on this phone", "the phone has no SSH server yet" (the base system is not installed),
or "Windows' OpenSSH client is not installed". All three were checked.

In the shell, `/` is the jailbreak's folder: `/usr/bin`, `/etc` and `/var/mobile` are the ones
inside it. The phone's own files are under `/rootfs`.

**0.5.38 and new host keys.** Installing the base system makes new SSH host keys. In 0.5.38,
**Open SSH** remembered the first key it saw in your own `known_hosts`, so after **Remove...** and
a new install its window closed at once with "Host key verification failed". The fix (step 3
above) is in 0.5.39. On 0.5.38, run this in PowerShell once and use the menu again:

```powershell
ssh-keygen -R vphone-<phone folder name>
```

### Root

`sudo` asks for a password, and `mobile` has none. Root can log in with a key: the phone's SSH
server allows it. From a copy of this repository, with the phone running:

```powershell
python tools\phone-ssh.py --root
```

It does what the menu does, for `root`, and prints the `ssh` command instead of opening a window.
As root, `apt` works once it has a source. Irisin keeps its own list of sources, which `apt` does
not read. The Stripe source is signed with a key the base system already has:

```sh
echo "deb [signed-by=/usr/share/keyrings/owngoal-procursus.gpg] https://stripe.owngoal.dev/ 1900 main" > /etc/apt/sources.list.d/stripe.list
```

Then `apt update` and `apt install` work (`tree` was installed this way). The OwnGoal Packages
source is not signed; install its packages in Irisin.

## Tweaks {#tweaks-do-not-work}

Tweaks are packages that inject code into other apps or into SpringBoard. They need an injector,
here **ElleKit**, which many tweaks depend on (often as `mobilesubstrate`). On a phone made with
0.5.43 or later they load without anything more. On a phone made before, they work only after
**Phone > Jailbreak > Fix tweak signatures** (from 0.5.40), and that has to be run again after
each package that brings libraries. Up to 0.5.39 this page said tweaks
did not work at all, and gave the wrong reason; the reason is below.

**What goes wrong.** Packages sign their libraries with `ldid`: a signature with the code's
hashes but without a certificate (no CMS blob) and without the `CS_ADHOC` flag. The phone's code
signing checks, as the maker patches them, refuse such a library inside the jailbreak's folder.
Each process that loads one is killed as it starts, with "CODESIGNING" and "Invalid Page" in its
crash report. ElleKit's loader goes into nearly every new process, so after it is installed:

- Settings no longer opens;
- `dash` is killed, so the SSH server drops every login and dpkg cannot run package scripts.
  Removing a package in Irisin then fails with "Operation failed".

vphone-cli found the same and, in its release 2.20.0, sets `CS_ADHOC` on such libraries inside
the phone: its launchd hook and SystemHook do it before a library is loaded, and its vphoned after
package installs. Phones made with 0.5.43 or later have those parts. Phones made before have
vphone-cli 2.17.1's, which do not, so for them the window does it from the PC.

**A phone made with 0.5.43** (iPhone 16, iOS 27.0.1, 2026-12-15): ElleKit 1.2-3, PreferenceLoader
2.2.8, AltList 1.0.11 and Choicy 1.5.4 were installed with `dpkg` as root after the base system.
Their package scripts ran, the phone set `CS_ADHOC` on ElleKit's library itself, Settings opened,
the shell worked, no crash report was written, and Choicy's **Launch Without Tweaks** showed on a
Home Screen icon after SpringBoard restarted. **Fix tweak signatures** was not run.

For a phone made before 0.5.43:

**Fix tweak signatures** looks at every library and bundle in the jailbreak's folder (outside its
apps): the `.dylib` files, `Library/Frameworks` and `Library/PreferenceBundles`. Where a
signature has no CMS blob and lacks `CS_ADHOC`, it sets that one flag and nothing else. The
changed file is written beside the old one and takes its name, so running processes keep the old
copy. Then it restarts SpringBoard, as a respring does, so the tweaks load; the phone comes back
locked. The status bar says how many libraries were changed. On the iPhone 16 it checked 68
libraries in 5 seconds when nothing needed changing.

To install tweaks:

1. Install them in Irisin as any other package.
2. **Phone > Jailbreak > Fix tweak signatures.** Wait for "Tweak signatures: ... Home Screen
   reloaded" in the status bar.
3. If Irisin reported errors for the install, its package scripts were killed before the fix.
   Log in as root (see [Root](#root)) and run `dpkg --configure -a`. This was not needed in
   testing.

**What was tried** (iPhone 16, iOS 27.0.1, 2026-12-13): ElleKit 1.2-3 and then Choicy 1.5.3-2
with PreferenceLoader 2.2.8 and AltList 1.0.11 were installed with `dpkg` as root. Before the
fix, Settings was killed at start each time. After it, Settings opened, SSH logins worked, the
loader log showed the tweak loader loaded in SpringBoard, Settings, `dash` and `sshd`, and
Choicy's **Launch Without Tweaks** appeared when an app icon was held: the tweak was running in
SpringBoard. Choicy's own page did not appear in Settings, where PreferenceLoader should put it;
why is not known. Installing tweaks through Irisin's queue and then fixing them, and any tweak
other than Choicy, were not tried.

**The way back is still Phone > Jailbreak > Remove...** It does not need the shell. On the Duo,
with ElleKit installed and not fixed, it removed the folder in 8 seconds, and Settings opened
again at once, without a restart. That also removes every other package; install Irisin and the
base system again after it.

## When something goes wrong

Each row names what you see and what fixed it on the test PC. Where a fix was not tried, the row
says so.

| What you see | What to do |
|---|---|
| Irisin shows a source as **Unavailable**, or packages do not download | The network is blocking the source. On the PC, run `curl.exe -s http://apt.owngoal.dev/`: if the answer is your provider's or router's page, allow `owngoal.dev` and `roothide.github.io` in its security filter (on AT&T, in Smart Home Manager), or use another network. See [Before you start](#before-you-start). |
| Installing the base package stops with "Some package requirements could not be matched" | Only one of the two OwnGoal sources was added. Add **OwnGoal Stripe**: **Repositories > Add Repository > Add Advanced Source**, URL `https://stripe.owngoal.dev`, suite `1900`, components `main`. |
| **Add** stays grey when adding a source | The components field shows `main` only as a placeholder. Type `main` into it. |
| The queue runs for more than 10 minutes | The screen locked or Irisin went to the background. Unlock the phone (**Ctrl+H**) and bring Irisin to the front; the queue goes on. Do not shut the phone down while it runs. |
| The screen stays black after the base system is installed | Irisin reloaded the Home Screen. Press Home (**Ctrl+H**). |
| Status bar: "Did not work: there is no jailbreak on this phone" | Use **Phone > Jailbreak > Install Irisin...** first. |
| Status bar: "Did not work: the phone has no SSH server yet" | Install the base system in Irisin (see [Install the base system](#install-the-base-system)). If it is installed already, a tweak may be killing the server: see the row on Settings below. |
| Status bar: "Did not work: Windows' OpenSSH client is not installed" | Settings > System > Optional features > View features (or Add a feature) > **OpenSSH Client**. Then use **Open SSH** again. |
| The ssh window closes at once; run by hand, `ssh` says "Host key verification failed" | 0.5.38 after **Remove...** and a new install. Update to 0.5.39 or later, or run `ssh-keygen -R vphone-<phone folder name>` once and use the menu again. |
| Settings does not open, the ssh window closes at once ("Connection closed"), and removing a package in Irisin says "Operation failed" | ElleKit or a tweak is installed and its libraries lack `CS_ADHOC`. Use **Phone > Jailbreak > Fix tweak signatures** (from 0.5.40). If that does not help, use **Phone > Jailbreak > Remove...**, answer Yes, and wait about 10 seconds; Settings works again without a restart. See [Tweaks](#tweaks-do-not-work). |
| `sudo` asks for a password | `mobile` has none. Log in as root instead: `python tools\phone-ssh.py --root` (see [Root](#root)). |
| `apt install` says "Unable to locate package" | `apt` has no sources of its own; Irisin's list is separate. Add the Stripe source as root (see [Root](#root)), then `apt update`. |
| `apt update` says `NO_PUBKEY C9756E31F18222F9` or "is not signed" | The source line has no `signed-by`. Use the line in [Root](#root), with `[signed-by=/usr/share/keyrings/owngoal-procursus.gpg]`. |
| iOS does not start after a package was installed | Not seen in testing. **Remove...** needs a running iOS, so go back to the copy made with **Phone > Export phone...**: **Open an exported phone...** (see [Move to another PC](move-to-another-pc.md#3-open-it-on-the-new-pc)). This is why the guide asks for an export first. |
| You want everything gone | **Phone > Jailbreak > Remove...** deletes the jailbreak folder, every package in it and Irisin, in about 10 seconds, without a restart. |

If none of this matches, ask on [Discord](https://discord.gg/eGzEaP6TzR) or open an
[issue](https://github.com/atomsprout/vphone-windows/issues) with the ZIP from
**Help > Save logs for a report...** and what Irisin or `ssh` said.

## What was checked, and what was not

Checked on 2026-12-13 on the test PC:

| | iPhone 16, iOS 27.0.1 | iPhone Duo, iOS 27.1.0 |
|---|---|---|
| Install Irisin | yes, 9 s | yes, 6 s |
| Both sources, base system (90 packages) | yes, 4 and 6 min (a third run, screen locked, over 10) | yes, 7 min |
| A package from Irisin (`tree`) | yes | not tried |
| Open SSH as `mobile` | yes | yes |
| Root over SSH, `apt` with a signed source | yes | not tried |
| Kept after a shutdown and a start | yes | not tried |
| ElleKit, as installed | breaks Settings and the shell | breaks Settings and the shell |
| ElleKit and Choicy after Fix tweak signatures | yes: Settings, SSH and the tweak in SpringBoard work | not tried |
| ElleKit and Choicy on a phone made with 0.5.43, no fix | yes: Settings, the shell and the tweak in SpringBoard work | not tried |
| Remove... | yes, 11 s | yes, 8 s, also with ElleKit installed |

Not checked:

- Clicking the menu items by hand. The tests ran the same calls the menu makes, and the
  **Open SSH** handler from the window's own script.
- The iPad mini.
- Tweaks installed through Irisin's queue and then fixed (the test installed them with `dpkg`),
  and any tweak other than Choicy. Choicy's page in Settings did not appear.
- **Fix tweak signatures** clicked in the menu: the test ran its code the way the window runs it,
  from a background runspace with the window's function list.
- Long use: only installs, logins and a few commands were tried.
