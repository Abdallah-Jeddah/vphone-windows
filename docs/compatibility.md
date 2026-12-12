---
title: Compatibility
---


What was actually tried, on one machine (i9-14900F, RTX 4080 SUPER, iOS 27.0.1, 8 guest CPUs,
version 0.3.0, with later results marked). Every app here is an open-source project's own unencrypted `.ipa`. Each was
installed and opened with [`tools/try-app.py`](https://github.com/atomsprout/vphone-windows/blob/main/tools/try-app.py); crashes were read with
[`tools/crash-summary.py`](https://github.com/atomsprout/vphone-windows/blob/main/tools/crash-summary.py).

"Draws" means the app put its own picture on the screen. Only osu! was played:
most need game files that are not part of the app, and the aim was to find what stops an app
first.

| App | Version | Graphics it uses | Installs | Starts | Draws | What happens |
|---|---|---|---|---|---|---|
| [osu!](https://github.com/ppy/osu) | 2026.1204.0 | Metal | yes | yes | yes | Setup screens and main menu at 56–58 frames/s; touch works. Uses 2.2 guest CPUs and 365 MB. In 0.5.2 the 2:05 tutorial level was finished in landscape; see [below](#osu-in-play). |
| [RetroArch](https://github.com/libretro/RetroArch) | 1.21.0 | Vulkan through MoltenVK, so Metal | yes | yes | yes | Menu at 40–100 frames/s. In 0.3.0 taps on the menu did not register; in 0.5.2 they do. No core was run. |
| [Dolphin](https://github.com/OatmealDome/dolphin-ios) | 5.0.0b6 | UIKit for menus | yes | yes | yes | First-run screens appear. No game was run (it needs game files, and it needs JIT). |
| [Mini vMac](https://github.com/zydeco/minivmac4ios) | 2.6 | UIKit | yes | yes | yes | Asks for a Mac ROM file, as expected. |
| [iSH](https://github.com/ish-app/ish) | 1.3.3 | UIKit | yes | yes | yes | The Linux shell works. Not a game; kept as the baseline. |
| [iDOS](https://github.com/litchie/dospad) | 2.1 | OpenGL ES | yes | yes | partly | The on-screen gamepad appears; the DOS screen stays empty. |
| [DevilutionX](https://github.com/diasurgical/DevilutionX) | 1.5.5 | SDL2 on Metal | yes | yes | yes, from 0.5.23 | From 0.5.23 it draws: without a data file its "Data File Error" box, with the shareware `spawn.mpq` in its Documents folder the main menu. Later the same day, with the installed 0.5.23 on the test PC's iPhone 16: taps sent through the control service went through the menus (Single Player, class, name, difficulty) into a new game; the town, the character and the touch controls are drawn, and the host counted 55 to 64 frames a second in the town over 25 s, with one second at 39. Holding the on-screen stick for 3 s walked the character across the town. Nothing further was played: no fight, no sound check. Up to 0.5.22 the screen stayed black: the host refused SDL2's own shader, see below. |
| [VCMI](https://github.com/vcmi/vcmi) | 1.7.5 | Qt on OpenGL ES for its launcher, SDL2 for the game | yes | yes | no | Black screen. Its log says `composeAndFlush: makeCurrent() failed` (2026-12-11, 0.5.23): the launcher's OpenGL ES context cannot be used. |
| [PPSSPP](https://github.com/hrydgard/ppsspp) | 1.20.4 | OpenGL ES first; Vulkan through MoltenVK (so Metal) after a failed start | yes | yes, after one setting | its menu only | Its first start aborts with `Failed to create EAGLContext` (the phone's log, 2026-12-11, 0.5.23). PPSSPP then tries Vulkan by itself: the next start shows its main menu (Recent, Games, Homebrew & Demos), with no refused pipeline on the host. The start after a good one aborts again, so in four starts one after the other the result was abort, menu, abort, menu. Choosing Vulkan by hand ends that: in PPSSPP open the settings (the gear at the top), **Graphics**, **Backend**, **Vulkan**; after that, three starts one after the other all showed the menu. So: start it, let it close, start it again, then set the backend. No game was run. Whether 0.5.22 and earlier behaved the same is not known: they were started once per check. |
| [Delta](https://github.com/rileytestut/Delta) | 1.6 | OpenGL ES | yes | no | no | Traps in `GameView.init` while its first view loads. |

## Seven more games on 0.5.31

2026-12-12, installed version 0.5.31, the iPhone 16 on iOS 27.0.1, eight guest CPUs, same PC.
Each `.ipa` is the project's own unencrypted release. Each was installed and opened with
`tools/try-app.py` and left for 60 seconds without a touch; pictures were taken 10 and 30
seconds after the start (the picture at the end showed a dark screen for most, because the
phone had dimmed). No game was played, nothing was downloaded inside an app, and no game
data was added. Which graphics interface each uses was not looked at. No crash line was
logged for any of them.

| App | Version | Made for | Installs | Starts | Draws | What happens |
|---|---|---|---|---|---|---|
| [OpenTTDPad](https://github.com/chrissotraidis/OpenTTDPad) | 0.2.1 | iPad only | yes, 5 s | yes | yes | Its title screen with the moving map behind it and its first question, in landscape, at 55 frames/s, using 1.8 guest CPUs. The free graphics come with the app. |
| [ETPad](https://github.com/chrissotraidis/etpad) | 0.1.1 | iPhone and iPad | yes, 21 s | yes | yes | Its start screen, in landscape, at about 100 frames/s. It offers to download the free game data; not done. |
| [ClassiCube](https://www.classicube.net/) | 1.3.9 | iPhone and iPad | yes, 2 s | yes | yes | Asks whether to download 19.57 MB of resources, in landscape; not answered. |
| [CaesarPad](https://github.com/chrissotraidis/caesarpad) | 0.1.1 | iPhone and iPad | yes, 24 s | yes | yes | Asks for the folder with the Caesar III data, as expected. |
| [RAtouch](https://github.com/chrissotraidis/ratouch) | 0.1.3 | iPhone and iPad | yes, 2 s | yes | yes | Asks for the Red Alert data files, as expected. |
| [VaultPad](https://github.com/chrissotraidis/vaultpad) | 0.1.1 | iPad only | yes, 2 s | yes | yes | Asks for the Fallout 2 folder, as expected. |
| [Phira](https://github.com/TeamFlos/phira) | 0.6.7 | iPhone and iPad | yes, 6 s | yes | no | Black at 10 and 30 seconds; the process stays alive and uses almost no CPU. It draws with OpenGL ES; see [Why OpenGL ES fails](#why-opengl-es-fails). |

The two apps made for the iPad only installed and opened on the iPhone.

Later the same day the two downloads the apps offer were made from inside the apps, by
taps sent through the control service (the PC's screen was locked, so nobody watched the
window):

- ClassiCube downloaded its 19.57 MB of resources and showed its "Choose mode" screen, this
  time upright with its buttons cut off at the left edge. Taps on those buttons did nothing.
  Whether that is the app's layout on a phone, the taps, or the picture is not known.
- ETPad downloaded the free game data and showed "Original game data verified", then its
  list of practice maps. After a practice round was asked for, the window received about 30
  frames/s for a minute while pictures taken through the control service were black; after
  a map was chosen it received 120 frames/s while iOS compiled shaders
  (`MTLCompilerService` at one whole guest CPU) and the picture taken still showed the
  menu. Whether a round was running was not seen. The phone dimmed and locked after a
  minute without a touch during this.
- Taps sent through the control service are in the phone's upright coordinates: for an app
  shown in landscape, a point at (x, y) of the picture is sent as (1 - y, x). `tools/try-app.py`
  `--tap` turns them since the same day.
- A second try at an ETPad practice round, with a touch every 20 seconds to keep the phone
  awake: the engine's own screen came up with "CONNECTING..." and then "DOWNLOADING..." in a
  corner on black, and stayed so for four and a half minutes, at 70 to 105 frames/s and about
  one guest CPU. No round was reached. Why was not looked into.
- osu! 2026.1211.1 (269 MB) installed over 2026.1204.0 in 13.5 seconds and drew its first-run
  setup at 59 to 72 frames/s, using 1.0 guest CPU and 320 MB. It was not played.

## On the iPhone Duo

2026-12-08, installed version 0.5.3, iOS 27.1 at 3x, same PC. Two apps were tried; no game was played.

| App | What happens |
|---|---|
| osu! | Installs (269 MB) in about 19 seconds. On its first start the picture stayed black for about two minutes, until it was ended. Started again, it drew its first-run screen: sideways when folded, as on the iPhone 16, and upright across the whole window when unfolded. |
| iSH | Installs and opens. Unfolded, it is shown in a phone-shaped area in the middle. After 20 seconds its terminal was still empty; it was not watched for longer. |

## On the iPad mini

2026-12-11, installed version 0.5.20, iPadOS 27.0.1 at 2x (1488 x 2266), same PC, the day the first
iPad mini was made. Each app of the table above was installed and started by `tools/try-app.py` and
watched for 50 seconds through three pictures; nothing was touched and no game was played.

| App | Installs | Starts | What the picture shows after 50 seconds |
|---|---|---|---|
| osu! | yes, 18 s | yes | Black. In an earlier try the same day on another copy of the iPad it drew its first-run screen, upright across the whole screen, some time after the first minute |
| RetroArch | yes, 59 s | yes | Its main menu, in the upper half of the screen |
| Dolphin | yes, 19 s | yes | Its first-run question about analytics, in the iPad's layout |
| Mini vMac | yes | yes | Asks for a Mac ROM file, as expected |
| iSH | yes | yes | Its screen and bar; whether the shell answers was not looked at |
| iDOS | yes | yes | Its keyboard and frame; the DOS screen stays empty, as on the iPhone |
| DevilutionX | yes | yes | Black, as on the iPhone. With the installed 0.5.23 (same day, later): its "Data File Error" box, upright in the middle of the screen; 0 refused pipelines. With the shareware `spawn.mpq` in its Documents folder: the main menu, in the middle of the upright screen with black around it; taps went through the menus into a new game, and the town is drawn in a band across the middle of the upright screen. The game's touch buttons are small there and lie over its own panel buttons. Walking was not tried on the iPad |
| VCMI | yes | yes | Black, as on the iPhone |
| PPSSPP | yes | no | Back at the Home Screen: it ended, as on the iPhone |
| Delta | yes | no | Ended after 5 seconds, as on the iPhone |

So the iPad mini gives the same result as the iPhone 16 for each app, as far as 50 seconds show.

### The iPad's own apps, and the same ten again

2026-12-11, installed version 0.5.26, the same iPad mini (iPadOS 27.0.1), same PC, with a game
running on the PC at the same time. Each of 49 apps was started through the control service, a
picture was taken 13 seconds later, and the app was then closed. The pictures were looked at; the
window itself was not.

- The 39 Apple apps that were tried all started and drew their screen: Settings, Safari, Maps,
  Notes, Photos, Camera, Calendar, Reminders, Clock, Mail, Messages, FaceTime, Contacts, Files,
  App Store, Music, TV, Podcasts, Books, News, Stocks, Weather, Calculator, Voice Memos, Home,
  Health, Shortcuts, Freeform, Translate, Measure, Magnifier, Find My, Tips, Photo Booth,
  Passwords, Journal, Games, Preview and Phone. Most stop at their welcome or sign-in sheet.
  Messages, FaceTime and Mail ask for an account, Home asks for iCloud, Tips says "Content is
  Unavailable", and Camera shows its controls over a black picture.
- Tapped inside seven of them: Settings opened General > About; Calculator gave 56 for 7 x 8;
  Safari loaded apple.com from its Favorites, with pictures; Clock switched to Stopwatch; Maps drew
  the map after "Not Now"; Notes went on to its empty list; Weather, given 30 seconds, showed Los
  Angeles with all its cards.
- The ten apps of the table: DevilutionX played its opening picture (its data file was still in
  place), RetroArch, iDOS and Dolphin showed their screens, Mini vMac asked for its ROM, iSH showed
  its Alpine shell prompt after 30 seconds (empty at 13), and osu! showed its first-run setup after
  60 seconds (black at 13). VCMI was still black after 40 seconds, PPSSPP ended and Delta did not
  come to the front, as before.
- The emulator's log had no fatal line in the whole run.

Not tried: typing, swipes and other gestures, sound, a signed-in Apple account, and playing
anything.

## What stops them

1. **OpenGL ES does not work.** Every app that draws with OpenGL ES fails: one crashes where it
   creates its OpenGL view (Delta), one shows an empty picture (iDOS), one stays black and logs
   that its context cannot be made current (VCMI's launcher). Apps that draw with Metal work,
   including Vulkan-on-Metal (RetroArch). Apple's OpenGL ES sits on a GPU driver the virtual
   phone does not have; the phone does carry `AppleMetalGLRenderer.bundle`, which draws OpenGL
   ES through Metal on real devices. Why it is not used was found on 2026-12-12; see
   [Why OpenGL ES fails](#why-opengl-es-fails) below. Three of
   ten stay unusable for this reason. PPSSPP fails the same way on its first start (it cannot
   create its OpenGL ES context) but falls back to Vulkan on the next one and then shows its
   menu. Up to 0.5.22 this page counted five here: DevilutionX was put here by mistake.
   DevilutionX was not one of them. It draws with SDL2's Metal renderer, whose shaders were
   built for iOS 9. iOS brings such a shader up to today's form before the graphics device gets
   it and marks its texture call with a value the host did not know, so the host refused the
   pipeline and nothing was drawn. 0.5.23 takes that value, and DevilutionX draws. Any SDL2 app
   that uses that renderer was stopped by the same thing; only this one was tried. VCMI stays
   black with no refusal in the host's log, so its cause is another one and still unknown.
2. **The launch watchdog.** iOS kills an app that takes too long to show its first screen.
   Emulated, big apps do: RetroArch was killed after 19.5 s, and osu! on a second launch after
   5.2 s. Setting `FBLaunchWatchdogScale` to 10 for SpringBoard gives them ten times as long,
   and both then start. From 0.3.0 the window sets this by itself; it applies from the phone's
   next start.
3. **Speed** was not what stopped anything here. Menus ran at 40–100 frames/s, and osu! at about
   54 in play. What a heavier game does is still unknown.
4. **A missing Metal feature** was found once: the shader form above (fixed in 0.5.23). The
   other Metal apps drew correctly as far as they were taken. Three apps is a small sample.

Installing was never the problem: all ten installed, in 2 to 46 seconds (46 for RetroArch's
450 MB).

## Why OpenGL ES fails

Looked into on 2026-12-12 with Phira 0.6.7 on the test PC (iPhone 16, iOS 27.0.1, version
0.5.31 and a test build). Three things stand in the way, one after the other. Nothing here is
fixed in a release yet.

1. **The phone names no OpenGL ES renderer.** iOS finds its OpenGL ES renderer through the
   `IOGLESBundleName` property of the graphics device's entry in the device registry. The
   phone-making tools have a kernel patch that adds it (`kernel-cfw-paravirt_gles_renderer`),
   and the phone folder's `PatchReceipt.plist` lists it as applied, but the key is in neither
   the kernel file in the phone folder nor the running phone's registry, in all seven phone
   folders checked. Without it `-[EAGLContext initWithAPI:]` returns nil for OpenGL ES 1, 2
   and 3 (tried inside the phone through the control service's script method). The patch's
   byte changes, done by hand on the same kernel, succeed; the tools' last check of their own
   result is the step that fails on Linux, the caller does not look at the result, and the
   receipt is written from the list of chosen patches. With the key added by hand to the
   installed kernel of a throw-away phone, the phone starts, the registry shows
   `IOGLESBundleName = AppleMetalGLRenderer`, and contexts are made for all three versions.
2. **A texture kind the host does not build.** With contexts made, Phira started to draw and
   ended after 5 seconds in `GLDContextRec::flushContextInternal` (an abort). The host had
   refused a depth texture (`Depth32Float`, read as red, red, red, one) that may also be
   rendered to: metal2vulkan answers "not implemented" for a swizzled texture with writes.
3. **Shaders the host does not read.** With that texture built in a test build, the host
   refused Phira's render pipelines: first for a mark the phone's compiler plug-in leaves on
   an OpenGL ES shader it has rewritten (`vphone.gles.depth_clip_zero_to_one`), and with that
   mark passed over, for the shader's language, which is stated as OpenGL ES where the host
   takes only Metal. The work stopped here. What follows the language check is not known.

The same day ClassiCube, which also links OpenGL ES, was tried on the throw-away phone: it
showed its "Choose mode" screen as before and taps did nothing, so its trouble is not, or not
only, the missing renderer.

Not done: the fix in the phone-making tools was drafted but not built or run; a way to add
the key to a phone that is already made was done by hand once, not made into a feature.

## osu! in play

2026-12-07, version 0.5.2 before packaging, osu! 2026.1204.0, picture rotated to landscape, window
1550 by 715 pixels, guest at 860 by 1864. The level is osu!'s own tutorial, "new beginnings", 2:05.

| | Frames/s |
|---|---|
| Played: median second | 54 |
| Played: average of 112 seconds | 49.7 |
| Played: slowest second | 25 |
| Same level, nobody touching | about 60 |

The level was finished with 97.65% accuracy, grade A, longest combo 72. It was not played by a person:
a script read the level's note file and moved and clicked the real Windows mouse, so the touches took
the same way as a player's (circles as clicks, sliders as drags, the spinner as circles). The level
accepts a wide range of timing, so this says little about fast levels. Sound and delay as a player
feels them were not judged. One run each.

Key mapping was tried in the same game: a key bound to the retry button started the level again.

## Try one yourself

```
python tools/try-app.py APP.ipa --seconds 60 --out results
python tools/crash-summary.py            # list crash reports on the phone
python tools/crash-summary.py PPSSPP     # summarize the ones for an app
```

Start the phone with `REIMS_VGPU_STATS=1` in the environment to get frame rates in
`qemu.err.log` in the phone folder.
