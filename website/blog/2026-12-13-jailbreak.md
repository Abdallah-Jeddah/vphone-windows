---
title: "The jailbreak: how it works, what it runs, and how to use it"
date: 2026-12-13T14:00
authors: [vphone-windows]
tags: [development, compatibility]
description: "What Phone > Jailbreak installs and why no exploit is involved, how to get from Irisin to apt, a shell and SSH on Windows, what was checked on 2026-12-13, and what still does not work."
---

**Phone > Jailbreak** has been in the app since 0.5.25, but until now only its first step had been checked: Irisin, a package manager, installs and opens. On 2026-12-13 the rest was run twice on the test machine. The base system of about 90 packages installed, another package installed from Irisin, an SSH login from Windows worked, everything was still there after a restart, and removing it cleaned it all up. This post covers how that works, how to repeat it, and what is still missing.

<!-- truncate -->

The measurements below come from one test machine (Intel Core i9-14900F, NVIDIA RTX 4080 SUPER, 32 GB, Windows 11) and an iPhone 16 with iOS 27.0.1, made with the 0.5.36 tools archive and started with the installed 0.5.37.

## No exploit

A jailbreak on a real iPhone has two halves. The first breaks iOS's own protections with an exploit: code signing, the sandbox and the read-only system volume. The second installs a package manager and a place for its packages. vphone-windows needs only the second half. The phone it makes is Apple's research phone, and when the maker patches the firmware it already relaxes the checks a jailbreak would otherwise have to break. The boot chain and the kernel are patched before iOS is installed, and the system volume right after, all while the phone is being made. So there is nothing left to exploit while the phone runs.

## What the menu does

**Phone > Jailbreak > Install Irisin...** asks first, then calls `bootstrap.install` on the phone's control service, vphoned. vphoned comes from vphone-cli and runs inside iOS as root. It then:

1. downloads the latest release of the Irisin package manager from GitHub and checks its SHA-256 digest and package fields;
2. unpacks it into a folder of its own under `/private/var/containers/Bundle/Application/`, named `.jbroot-` and 16 hexadecimal digits. This is the "roothide" layout: the jailbreak lives in one folder with a random-looking name instead of at a fixed path like `/var/jb`, which is meant to keep apps that look for jailbreak files by path from finding them (not tested here);
3. builds what a package manager expects inside that folder: `etc`, `var`, `tmp`, links to `/dev` and to the real root (`rootfs`), copies of the user databases, and the loader links that let programs find their libraries in the folder;
4. registers Irisin as an app and starts its background service, then opens it.

It took 9 seconds on the test machine. **Phone > Jailbreak > Remove...** calls `bootstrap.uninstall`. It unloads the service, unregisters the apps and deletes the folder with everything in it. It took 11 seconds with 92 packages installed, and needs no restart.

## From Irisin to a Unix system

Irisin by itself has no `apt`, no `dpkg` and no shell. The base system is one package, **OwnGoal Bootstrap for vphone**, which depends on everything else. Getting it took three steps that are not obvious from Irisin's screens:

1. **Two sources, not one.** Irisin's first page offers `apt.owngoal.dev`, which has the base package. Its dependencies (apt, dpkg, bash and the rest) are on a second source in the Procursus format. Add that one with **Repositories > Add Repository > Add Advanced Source**: URL `https://stripe.owngoal.dev`, suite `1900`, components `main`. The components field shows `main` as a placeholder and must actually be filled in, or **Add** stays grey. With only the first source, the install stops with "Some package requirements could not be matched".
2. **Queue, then execute.** Search for the base package, tap **INSTALL**, then **Confirm**. That only downloads and queues the packages; there were 90 of them. Open the queue and tap **Execute**.
3. **Bootstrap Install.** Irisin then reports `dpkg Is Not Installed` and offers **Bootstrap Install**. That mode places every package's files before any package's script runs, which is what a system without dpkg needs. Choose it.

The queue took 4 minutes the first time and 6 the second, and ended with **Completed**. The phone then has apt 2.9.4, dpkg 1.22.6, bash, zsh, dash, sudo, coreutils and the usual command-line tools, curl, wget, vim, nano, htop and OpenSSH 9.7. The OpenSSH server starts by itself at every start. Any other package installs the same way: `tree` from the Stripe source went through **INSTALL**, **Confirm** and **Execute** in under a minute.

## SSH from Windows

The phone's network is QEMU's user-mode network: the phone is `10.0.2.15` behind the emulator, and nothing outside can reach its ports. Two things are needed for an SSH login:

- **A port on the PC.** QEMU can forward a host port to the phone while it runs, through its monitor (`hostfwd_add`). The launcher already opens the monitor's QMP port on `127.0.0.1:4455`.
- **A way in.** The bootstrap's `mobile` user has no password, so a password login is impossible. A key works, and the control service can write files as root, so it can put the key into place with the right owner and permissions.

`tools/phone-ssh.py` in the repository does both. With the phone running, from a copy of the repository:

```powershell
python tools\phone-ssh.py
```

It forwards `127.0.0.1:2222` to the phone's port 22. It makes a key at `%USERPROFILE%\.ssh\vphone_ed25519` if there is none and installs it for `mobile`. Then it prints the command, which uses the ssh client that comes with Windows:

```powershell
ssh -i "$env:USERPROFILE\.ssh\vphone_ed25519" -p 2222 mobile@127.0.0.1
```

The forward listens on `127.0.0.1` only and lasts until the emulator stops, so run the script again after each start; the key stays. In the shell, `/` is the jailbreak's folder, and the phone's own files are under `/rootfs`. A path seen in the shell is not the same path the control service uses.

## What was checked

Run twice on 2026-12-13, with the setup described above:

- Irisin installed through the control service in 9 seconds and opened.
- The base system installed (90 packages), and `tree` installed afterwards from Irisin.
- SSH from Windows logged in as `mobile`, ran `tree` and `apt --version`, and read `/rootfs`.
- After a shutdown and a new start, the packages were there (92), and the SSH server answered once the forward was added again.
- Remove took the folder and everything in it away in 11 seconds, and port 22 stopped answering. Irisin kept its list of sources, so the second round only needed the base package installed again.
- `tools/phone-ssh.py` set up the forward and the key on its first run and changed nothing on its second.

## What does not work, or was not tried

- **Root over SSH.** `sudo` asks for a password, and `mobile` has none. Packages are installed from Irisin, not with `apt` in the shell. Giving `mobile` a password or logging in as root was not tried.
- **Tweaks.** Nothing that injects code into other apps or SpringBoard was installed. Whether tweak injection works on this phone is not known.
- **The iPhone Duo and iPad mini.** Only the iPhone 16 was run.
- **The 0.5.37 app has no menu for SSH.** The script needs a copy of the repository and Python. The next release adds **Phone > Jailbreak > Open SSH**, which does the same and opens an `ssh` window.

## A network that blocks the sources

The first try stopped before any package arrived. Irisin showed `apt.owngoal.dev` as **Unavailable**, and so did the phone and the PC. The cause was the home internet line, not the phone. The test machine's AT&T connection has a security filter on by default that had marked `owngoal.dev` and `roothide.github.io` as malware. It reset HTTPS connections to them halfway through the handshake, and answered plain HTTP with a block page. After both were allowed in AT&T Smart Home Manager, everything above worked. Other sources (Chariz, Havoc, Procursus) were never blocked.

The phone uses the PC's network, so such a filter blocks it too. To see whether yours does, run this on the PC:

```powershell
curl.exe -s http://apt.owngoal.dev/
```

If the answer is your provider's page and not the site, the source is blocked at the network, and Irisin cannot reach it until it is allowed.

## Before you try it

Packages are other people's software, and some can keep a phone from starting. **Phone > Export phone...** keeps a copy to go back to. The jailbreak does not change which apps run: only unencrypted `.ipa` files are supported, as before. The [Daily use guide](https://atomsprout.com/vphone-windows/docs/guide/daily-use#jailbreak) has the same steps in short form.
