---
title: "The jailbreak: how it works, what it runs, and what it cannot do"
date: 2026-12-13T14:00
authors: [vphone-windows]
tags: [development, compatibility]
description: "What Phone > Jailbreak installs and why no exploit is involved, how to get from Irisin to apt, a shell and SSH on Windows, why root works and tweaks do not, and what was checked on an iPhone 16 and an iPhone Duo on 2026-12-13."
---

**Phone > Jailbreak** has been in the app since 0.5.25, but until this week only its first step had been checked: Irisin, a package manager, installs and opens. On 2026-12-13 the rest was run on the test machine, on an iPhone 16 and an iPhone Duo. The base system of 90 packages installed on both phones. An SSH login from Windows worked, as `mobile` and as `root`, and 0.5.38 added a menu item for it. Everything was still there after a restart. Then the testing turned up two problems: a host-key bug in that new menu item, and tweaks that break the phone. This post covers how it all works, how to use it, and where it stops.

<!-- truncate -->

The test machine has an Intel Core i9-14900F, an NVIDIA RTX 4080 SUPER and 32 GB, with Windows 11. The iPhone 16 runs iOS 27.0.1 and the iPhone Duo iOS 27.1.0, both made with the 0.5.36 tools archive and started with the installed 0.5.37 or 0.5.38. The steps are also in the new [Jailbreak page](https://atomsprout.com/vphone-windows/docs/guide/jailbreak) of the guide.

## No exploit

A jailbreak on a real iPhone has two halves. The first gets around iOS's own protections with an exploit: code signing, the sandbox and the read-only system volume. The second installs a package manager and a place for its packages.

vphone-windows needs only the second half. The phone it makes is Apple's research phone, and the maker patches its boot chain and kernel before iOS is installed, and its system volume right after, all while the phone is being made. Nothing needs to be exploited while the phone runs. An iOS update cannot take it away either: the phone gets no updates.

That does not mean every protection is gone, as the section on tweaks below shows.

## What the menu does

The window talks to a control service inside iOS, vphoned, which comes from vphone-cli and runs as root. The jailbreak is one of its jobs.

**Phone > Jailbreak > Install Irisin...** asks first, then calls the service's `bootstrap.install`:

1. It downloads the latest release of the Irisin package manager from GitHub and checks its SHA-256 digest and package fields.
2. It unpacks it into a folder of its own under `/private/var/containers/Bundle/Application/`, named `.jbroot-` and 16 hexadecimal digits (`.jbroot-000114514191980C` on both test phones). This is the "roothide" layout. The jailbreak lives in that one folder instead of at a fixed path like `/var/jb`, and nothing outside it is changed.
3. It builds inside the folder what a package manager expects: `etc`, `var`, `tmp`, links to `/dev` and to the real root (`rootfs`), copies of the user databases, and the loader links that let programs find their libraries there.
4. It registers Irisin as an app, starts its background service and opens it.

That took 9 seconds on the iPhone 16 and 6 on the Duo.

**Phone > Jailbreak > Remove...** calls `bootstrap.uninstall`. It stops the service, unregisters the apps and deletes the folder with everything in it. It took 8 to 11 seconds with 90 or more packages installed, and needs no restart.

## From Irisin to a Unix system

Irisin by itself has no `apt`, no `dpkg` and no shell. The base system is one package, **OwnGoal Bootstrap for vphone**, which pulls in 89 others.

**Two sources.** The base package is on the OwnGoal Packages source (`apt.owngoal.dev`). Its dependencies, apt, dpkg, bash and the rest, are on a second one in the Procursus format, OwnGoal Stripe (`stripe.owngoal.dev`, suite `1900`). Irisin's first pages offer both under **Add Repositories**, with an **Add All** button. Take it.

The first time, on the iPhone 16, only the first source was added. The install then stopped with "Some package requirements could not be matched", and the second source had to be added with **Add Advanced Source**. Its components field shows `main` as a placeholder, and **Add** stays grey until `main` is actually typed in.

**Queue, then execute.** Search for the base package, tap **INSTALL**, then **Confirm**. That only downloads the 90 packages and queues them. **OPEN QUEUE** and **Execute** start the install.

**Bootstrap Install.** Irisin then says `dpkg Is Not Installed`. Normally dpkg unpacks a package and runs its scripts, one package after another. Here dpkg is itself one of the packages, and the scripts need a shell that is not there yet. **Bootstrap Install** first places every package's files, then runs the scripts. Choose it.

The queue took 4 to 7 minutes and ended with **Completed**. One run took over 10 minutes: the phone's screen had locked and Irisin was in the background. After the install, Irisin reloads the Home Screen, which can stay black until Home is pressed (**Ctrl+H** in the window). Then the Home Screen has the OwnGoal apps: Irisin, the Fila file manager, Inspector, the iGhostVT terminal and Xrash for crash reports.

The phone then has apt 2.9.4, dpkg, bash, zsh, dash, sudo, coreutils and the usual tools, curl, wget, vim, nano, htop and OpenSSH 9.7. The SSH server starts by itself at every start of the phone. Other packages install the same way; `tree` from the Stripe source took under a minute.

## SSH from Windows

The phone's network is QEMU's user-mode network. The phone is `10.0.2.15` behind the emulator, and nothing outside can reach its ports. An SSH login needs three things:

- **A port on the PC.** QEMU can forward a host port to the phone while it runs, through its monitor (`hostfwd_add`). The launcher already opens the monitor's QMP port on `127.0.0.1:4455`, so the window asks for `127.0.0.1:2222` (or the next free port up to 2241). The forward listens on this PC only and lasts until the emulator stops.
- **A way in.** The base system gives `mobile` no password, so a password login is impossible. A key works, and the control service can write files as root, so it puts the key into `authorized_keys` with the right owner and permissions. The key itself is made on the PC at `%USERPROFILE%\.ssh\vphone_ed25519`, once.
- **Trust in the phone's host key.** This is where the testing found a bug. Each install of the base system makes new host keys. In 0.5.38 the menu let `ssh` remember the first key it saw. After **Remove...** and a new install, the remembered key no longer matched, and the ssh window closed at once with "Host key verification failed". The fix reads the phone's host key through the control service, the same trusted channel the user key goes through. It then writes the key to a file of its own, `%USERPROFILE%\.ssh\vphone_known_hosts`, which `ssh` checks strictly. After a reinstall the window logs in, and a wrong key in that file is refused. The fix is in 0.5.39, released the same day; the guide has a one-line workaround for 0.5.38.

**Phone > Jailbreak > Open SSH** in 0.5.38 does all of this and opens a window with Windows' own `ssh` logged in as `mobile`. It needs the OpenSSH client that Windows 11 has by default. The window also says what is missing when it cannot start: no jailbreak, no SSH server yet, or no OpenSSH client. All three messages were checked.

In the shell, `/` is the jailbreak's folder. `/usr/bin`, `/etc` and `/var/mobile` are the ones inside it, and the phone's own files are under `/rootfs`.

## Root and apt

`sudo` asks for a password, and `mobile` has none. The SSH server allows root to log in, though, and root's home is in the jailbreak folder too. So the same trick works: a key in root's `authorized_keys`. `tools/phone-ssh.py --root`, from a copy of the repository, sets that up and prints the command.

As root, `apt` works, with one more step. Irisin keeps its own list of sources, which `apt` does not read, so `apt` starts with none. The Stripe source is signed, and the base system already carries its key in `/usr/share/keyrings/owngoal-procursus.gpg`. With that as `signed-by` in a sources file, `apt update` and `apt install tree` worked. The OwnGoal Packages source is not signed at all, so its packages are better installed through Irisin than by telling `apt` to trust an unsigned source.

## Tweaks break the phone

(Correction, 2026-12-13, later the same day: the cause given below is wrong. The libraries that
packages bring are signed with `ldid`, without a certificate and without the `CS_ADHOC` flag,
and the phone's code signing refuses them. vphone-cli 2.20.0 found the same and sets the flag
inside the phone. The window's **Phone > Jailbreak > Fix tweak signatures**, after 0.5.39, does
it from the PC, and with it ElleKit and Choicy worked on the iPhone 16. See the
[Jailbreak](https://atomsprout.com/vphone-windows/docs/guide/jailbreak#tweaks-do-not-work) page.)

Tweaks are packages that inject code into other apps or into SpringBoard. They need an injector, here **ElleKit**, which many tweaks depend on.

On the iPhone 16, Choicy was installed with Irisin. It is a tweak settings app, and Irisin brought ElleKit, PreferenceLoader and AltList along with it. The install itself completed. After the Home Screen reloaded, Settings no longer opened. The SSH server took connections and dropped them before the first byte.

The crash reports showed why. Settings and `dash`, the shell the SSH server starts, had both been killed at start with a code-signing fault: namespace `CODESIGNING`, "Invalid Page", a write-protection fault. ElleKit's `libinjector.dylib` was loaded in both. ElleKit hooks functions by changing code pages, and this phone's kernel still kills a process whose code page no longer matches its signature. The research phone's relaxed checks let unsigned programs and the jailbreak's loader run, but they do not cover this.

It gets worse from there. dpkg runs package scripts with `dash`, so removing Choicy in Irisin failed too ("Operation failed"). The injector blocks its own removal.

On the iPhone 16 the phone was rescued by hand. The control service renamed ElleKit's two loader files so that new processes stopped loading them. Then the packages were removed as root with dpkg. On the iPhone Duo, ElleKit was installed on its own (the same package, with its SHA-256 checked against the source's list), with the same result. There **Phone > Jailbreak > Remove...** was tried as the way back. It does not need the shell. It took 8 seconds, and Settings opened again at once, without a restart.

So, for now: **do not install ElleKit or anything that depends on it**, and if you did, use **Remove...**. Whether tweaks can work here, with a different injector or a different kernel patch, is open.

## A network that blocks the sources

The first try on the iPhone 16 stopped before any package arrived. Irisin showed `apt.owngoal.dev` as **Unavailable**, and the PC could not open it either. The cause was the home internet line, not the phone. The test machine's AT&T gateway has a security filter on by default, and it had marked `owngoal.dev` and `roothide.github.io` as malware. It reset HTTPS connections to them halfway through the handshake and answered plain HTTP with a block page. After both names were allowed in AT&T Smart Home Manager, everything above worked. Other sources, such as Chariz, Havoc and Procursus, were never blocked.

The phone uses the PC's network, so such a filter blocks it too. To check yours, run this on the PC:

```powershell
curl.exe -s http://apt.owngoal.dev/
```

If the answer is your provider's page and not the site, the source is blocked on the network.

## What was checked

| | iPhone 16, iOS 27.0.1 | iPhone Duo, iOS 27.1.0 |
|---|---|---|
| Install Irisin | 9 s | 6 s |
| Base system, 90 packages | 4 and 6 min (a third run, with the screen locked, over 10) | 7 min |
| `tree` from Irisin | yes | not tried |
| SSH as `mobile` (Open SSH) | yes | yes |
| SSH as `root`, `apt` with the signed source | yes | not tried |
| Kept after a shutdown and a start | yes | not tried |
| ElleKit | Settings and the shell killed | Settings and the shell killed |
| Remove... | 11 s | 8 s, with ElleKit installed |

Not checked: clicking the menu items by hand (the tests made the same calls and ran the window's own **Open SSH** code), the iPad mini, any tweak beyond Choicy, and long use.

## Before you try it

Packages are other people's software, and some can keep a phone from starting. **Phone > Export phone...** keeps a copy to go back to. The jailbreak does not change which apps run: only unencrypted `.ipa` files are supported, as before.
