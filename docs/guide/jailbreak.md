# Jailbreak

The **Phone > Jailbreak** menu puts a package manager, a Unix base system and an SSH server on a
phone made by this project. This page explains what it does, how to use it, what works and what
does not. Everything here was tried on the test PC (Intel Core i9-14900F, NVIDIA RTX 4080 SUPER,
Windows 11) on 2026-12-13, on an iPhone 16 with iOS 27.0.1 and an iPhone Duo with iOS 27.1.0,
with releases 0.5.37 and 0.5.38. The iPad mini was not tried.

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
   `%USERPROFILE%\.ssh\vphone_known_hosts`, so `ssh` checks the phone strictly (from the release
   after 0.5.38; see below);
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
above) is in the next release. Until then, run this in PowerShell once and use the menu again:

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

## Tweaks do not work

Tweaks are packages that inject code into other apps or into SpringBoard. They need an injector,
here **ElleKit**, which many tweaks depend on (often as `mobilesubstrate`). **Do not install
ElleKit or anything that depends on it.**

What happened: ElleKit was installed with Choicy, a tweak settings app, on the iPhone 16, and on
its own on the iPhone Duo. Its loader then went into every new process, and iOS killed each of
them at start with a code-signing fault ("CODESIGNING", "Invalid Page"):

- Settings no longer opened;
- `dash` was killed, so the SSH server dropped every login and dpkg could not run package
  scripts. Removing the tweak in Irisin then failed with "Operation failed".

The phone's kernel still enforces code signing on memory pages, and ElleKit's hooks change code
pages. So tweak injection does not work on this phone as made.

**The way back is Phone > Jailbreak > Remove...** It does not need the shell. On the Duo it
removed the folder in 8 seconds, and Settings opened again at once, without a restart. That also
removes every other package; install Irisin and the base system again after it.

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
| ElleKit | breaks Settings and the shell | breaks Settings and the shell |
| Remove... | yes, 11 s | yes, 8 s, also with ElleKit installed |

Not checked:

- Clicking the menu items by hand. The tests ran the same calls the menu makes, and the
  **Open SSH** handler from the window's own script.
- The iPad mini.
- Whether any tweak works with another injector, or with a different kernel patch.
- Long use: only installs, logins and a few commands were tried.
