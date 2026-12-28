# Pixel 8 (Japan SKU) camera shutter mute

Investigated 2026-12-12/13 on a Google Pixel 8 (`shiba`, Japan SKU `GZPF0`), Android 17 (API 37, `CP4A.261205.008.B2`), with a Spanish Pepephone SIM.
The shutter is muted today by a phone-side Tasker/Shizuku automation, with a one-click PC script as backup.
No root, no data loss, updates and banking apps untouched.

## Why the shutter cannot be turned off normally

- Camera → Settings → "Camera sounds" is present but disabled: "Cannot be turned off for your SIM or region", despite the Spanish SIM and `en-US` locale.
- The gate is the hardware SKU, not the SIM: `ro.boot.hardware.sku` is `GZPF0`, the Japan model.
- In AOSP `AudioService.readCameraSoundForced()` returns true if the `audio.camerasound.force` property is set, **or** the resource `config_camera_sound_forced` is true, **or** any active subscription's per-SIM resource `config_camera_sound_forced` is true.
- The Japan SKU sets that resource via overlay, so the forced state survives SIM changes, locale changes, and flashing other regional firmware.
- Source: [AudioService.java](https://raw.githubusercontent.com/aosp-mirror/platform_frameworks_base/android14-release/services/core/java/com/android/server/audio/AudioService.java) (`readCameraSoundForced`).

## Approaches that do not work

- The Samsung command from fedebotu/disable-camera-shutter-noise (`csc_pref_camera_forced_shuttersound_key`) is Samsung CSC-specific and a no-op here (verified `null`).
- SEO-guide keys such as `settings put system camera_sound 0` do nothing: Google Camera keeps its own preference, and the forced stream ignores it anyway.
- Volume keys, Silent, and Do Not Disturb do not silence it: when camera sound is forced, AudioService excludes `STREAM_SYSTEM_ENFORCED` from ringer-mode muting by design.
- Writing the persisted volume setting does not work: `readSettings()` forces the enforced stream's index to maximum whenever camera sound is forced.
- Setting `audio.camerasound.force=false` does not work: the resource condition is OR-ed in, and the property also needs shell to set.
- `cmd audio set-group-volume 7 0` does mute the shutter but also cascades into ringer mode (observed: ringer flipped to vibrate and ring index zeroed), so it must not be used; the mute-only form below avoids this.

## The working mechanism

- The shutter plays on the enforced audio volume group 7 (`AUDIO_STREAM_ENFORCED_AUDIBLE` / `STREAM_SYSTEM_ENFORCED`), whose index AudioService pins to max, but whose separate **mute flag** still applies.
- `cmd audio adj-group-volume 7 MUTE` (shell UID 2000) sets that flag; `UNMUTE` restores it.
- The group index stays at 7 and all other groups (ring, notification, alarm, music) are unaffected — verified against a pre-change baseline `dumpsys audio`.
- The mute lives in RAM only: **every reboot resets it to unmuted**.
- `cmd audio` volume-group APIs enforce `MODIFY_AUDIO_SETTINGS_PRIVILEGED`/`MODIFY_AUDIO_ROUTING` (signature-level), so a normal app cannot call them — some shell-UID bridge is unavoidable by design.

## Phone-side automation (Tasker + Shizuku)

Setup is one-time and was done from the PC over USB; day-to-day operation needs no PC.

- Shizuku 13.6.0.r1086.2650830c (Play Store), started via Wireless debugging pairing on the phone; "Start on boot (root)" toggle ON (the label covers the non-root path too).
- Granted once via PC: `WRITE_SECURE_SETTINGS` for both Tasker (`net.dinglisch.android.taskerm`) and Shizuku (`moe.shizuku.privileged.api`).
- Task `MuteShutter`: one action, Run Shell via Shizuku: `cmd audio adj-group-volume 7 MUTE` (an earlier Flash action was removed — it toasted on every camera open).
- Task `SmartMute2` (imported from `~/Download/SmartMute2.tsk.xml`, kept there as backup): Perform `MuteShutter` (continue on error) → if `%err` is set, read `wifi_on` via a normal Run Shell → if Wi‑Fi is on, Launch App Shizuku + flash "tap Start there, then reopen Camera" → else flash only "No WiFi: connect any WiFi or plug in USB, then reopen Camera".
- Profile **Mute Shutter**: Event App Changed → `com.google.android.GoogleCamera` → task `SmartMute2`.
- Detection takes ~2 seconds (UsageStats polling; switching Tasker's App Check Method to Accessibility did not make it instant), so an extremely fast first snap after opening the camera can still be loud; once applied, the mute persists for the whole boot session.
- After each Shizuku server restart, Tasker may show "Missing Permissions: Shizuku" until its notification is tapped and **Allow** is granted once for that server instance.
- Loop trap to know about: if the mute fails and Wi‑Fi is on, `SmartMute2` launches Shizuku over the camera; returning to the camera re-triggers it. The profile has no cooldown set — setting Cooldown Time to 1 minute in Profile Properties is the cheap mitigation if this bites.

## PC backup script

- Canonical name: `~/bin/pixel-mute-shutter` — no extension, in the `pixel-` namespace so the command reads as a namespaced tool.
- The `.sh` suffix was only a convention signalling "shell script" to editors and file managers; execution comes from the shebang plus the executable bit, so the extension is not needed to run it.
- `~/bin/mute-pixel-shutter.sh` is kept as a symlink to the canonical name for backwards compatibility.
- Launcher entry: `~/.local/share/applications/mute-pixel-shutter.desktop` ("Pixel Mute Shutter", terminal app).
- Usage: `pixel-mute-shutter [--unmute] [ip[:port]]`.
- It ensures an adb device (USB, or Wi‑Fi discovery via mDNS + the given IP as fallback — the Wi‑Fi path is implemented but untested), starts the Shizuku server via its USB starter (`lib/<abi>/libshizuku.so` from the Shizuku APK) if `pidof shizuku_server` is empty, reapplies the two `WRITE_SECURE_SETTINGS` grants, enables Wireless debugging, mutes (or unmutes) group 7, and verifies the resulting state from `dumpsys audio`.
- If the desired state already holds and the server is up, it exits early with "Already in desired state".
- Verified end-to-end from a cold post-reboot state (server down, shutter loud): one run → server up, `Muted=true`, exit 0.

## Shizuku autostart failure (upstream issue #2817)

- Non-root autostart exists in code: `BootCompleteReceiver.adbStart()` requires SDK ≥ 33, `WRITE_SECURE_SETTINGS` held by the manager, and last launch mode ADB; it then sets `adb_wifi_enabled=1`, starts mDNS discovery for `_adb-tls-connect`, waits **3 seconds** (`latch.await(3, TimeUnit.SECONDS)`), connects to `127.0.0.1:<port>`, runs the starter, and silently gives up. There is no retry and no connectivity callback.
- On this phone it never starts the server after reboot (reproduced twice), even with every condition met: toggle ON (verified `checked=true`), grant present, home Wi‑Fi connected, `adb_wifi_enabled` ends up 1.
- Likely mechanism: at `LOCKED_BOOT_COMPLETED` protected Wi‑Fi cannot connect until first unlock, and at `BOOT_COMPLETED` association + DHCP + `adbd` advertisement routinely exceed the single 3-second window; the one attempt expires before the network exists and is never retried.
- Filed as [RikkaApps/Shizuku#2817](https://github.com/RikkaApps/Shizuku/issues/2817) (2026-12-13, open, no upstream response at time of writing), with the source-level hypothesis and the two-reboot reproduction.
- Source: [BootCompleteReceiver.kt](https://raw.githubusercontent.com/RikkaApps/Shizuku/master/manager/src/main/java/moe/shizuku/manager/receiver/BootCompleteReceiver.kt).

## Hotspot-only start test (negative)

- With the station disconnected and only the phone's own hotspot AP active (`ap_br_wlan2`, 10.91.34.102), `adbd` does listen on the AP IP, but tapping **Start** in Shizuku twice never started the server (~20 s each): its mDNS discovery/connect path evidently requires a real station connection.
- A hotspot therefore cannot substitute for a Wi‑Fi network for cold-starting Shizuku on this build.

## No-trusted-Wi-Fi re-investigation (2026-12-13, second pass)

- Verdict: no evidenced stock, non-root, phone-only, no-tap way to cold-start Shizuku after reboot without a Wi‑Fi station connection; two independent stock blockers stack.
- Blocker 1 is AOSP: `AdbDebuggingManager` only enables wireless debugging when `getCurrentWifiApInfo()` returns a real Wi‑Fi association with a trusted BSSID, and it actively disables it on Wi‑Fi/network loss or BSSID change — there is no P2P or AP-mode code path.
- Blocker 2 is Shizuku's own boot path above: one 3-second mDNS attempt at boot-receiver time, no retry, no connectivity callback.
- Hotspot AP-only therefore cannot work: it fails the STA/BSSID gate, which matches the empirical test (adbd listened on the AP IP, Shizuku's worker never connected).
- Connecting the phone as a station client to its own hotspot (STA+AP self-connection) is undocumented and unevidenced; Wi‑Fi Direct is likewise outside the framework gate.
- LADB and Termux's on-device `adb` are plausible *manual* helpers only if wireless debugging is already enabled, paired, and its ephemeral port is discoverable — they do not solve fresh enablement after reboot without STA Wi‑Fi, and neither is installed here.
- The only evidence-backed no-Wi‑Fi bypass found is a root/LSPosed framework hook (`ksu-nowifi-adb`) that fakes the Wi‑Fi AP info and suppresses the disable-on-network-change — incompatible with the non-root constraint.
- Issue #2817 remains open with no upstream fix or PR found as of this pass; Shizuku `master` still carries the same single-attempt `adbStart()`.
- One untested unknown: whether `persist.adb.tls_server.enable` and the adbd TLS listener survive a reboot with no STA Wi‑Fi when `adb_wifi_enabled` was previously set (a localhost listener was observed in a no-STA state with USB attached, but no reboot was tested); even if it survives, Shizuku's discovery path is the observed failure point in AP mode.
- The honest recovery ladder therefore remains: camera-open profile when Shizuku is up → recovery branch opens Shizuku for a manual Start when Wi‑Fi is on → any real Wi‑Fi briefly → or USB + `pixel-mute-shutter`.

## Recovery checklist

- Everyday: open Camera → silent (allow ~2 s after opening on the first launch of a session).
- After a reboot at home: open Camera → `SmartMute2` launches Shizuku with a hint → tap **Start** → reopen Camera → silent.
- After a reboot away from Wi‑Fi: connect any Wi‑Fi for one minute (tick "Always allow on this network" → it becomes trusted for future autostarts), Shizuku → Start, reopen Camera — or plug into this PC and run `pixel-mute-shutter`.
- No Wi‑Fi at all: USB + `pixel-mute-shutter`, or accept a loud shutter for that boot session (mute state resets each reboot, but nothing else breaks).

## Side finding: earpiece call volume stuck (unrelated)

- Symptom (2026-12-13): during earpiece calls the volume slider/buttons moved the AudioService index (observed live sweeps 15→1) with **no audible change**; speaker mode worked; Bluetooth was disconnected; routing verified earpiece.
- This is not caused by the shutter work: the voice-call group was never modified, its indices move normally, and speaker volume works.
- Fix that worked immediately: Phone app → ⋮ → Settings → Accessibility → **Hearing aids**: toggle ON, wait a few seconds, toggle OFF. This is a long-documented Pixel quirk ("stuck on LOUD"); it can recur and the same toggle fixes it mid-call.
- Mechanism (2026-12-22, logcat over Wi-Fi adb): the switch writes `Settings.Secure hearing_aid`, but a shell `settings put secure hearing_aid` does **not** reach the audio HAL, so Tasker/Shizuku cannot replay it; the Phone app sends `HACSetting=ON/OFF` itself, the HAL logs `ASvc::Telephony: setTelecomConfig{isHacEnabled}` and `AHal::ForteMedia: OnHacStateChanged: Failed to update tuning` (outside a call). `Settings.System hearing_aid` is stale and unrelated.
- Healthy earpiece-call baseline: every volume key press logs `DeviceHalAidl: setVoiceVolume: <0..1>` → `ASvc::Telephony: setTelecomConfig{voiceVolume}` → `AHal::ForteMedia: SetVoiceVolume`. When stuck again, capture `adb logcat -b all -v threadtime` during a call and check which of these three stops. Root cause of the stuck state is still unknown (not reproduced).
- Stuck state reproduced 2026-12-28 (3 days after a reboot): key presses reached `ForteMedia: SetVoiceVolume` as usual, but the DSP had loaded tuning `device id: 0x1`; after the Hearing aids ON/OFF toggle an identical VoLTE call loaded `0x0` and volume worked. Captures (private, outside the repo): `~/.local/state/pixel-call-logs/`.
- Unverified hypothesis: stale `Settings.System hearing_aid=1` (switch and `Settings.Secure` both off) is re-applied to the HAL at boot as HAC on. Set to 0 on 2026-12-28; confirm after the next reboot that volume works without toggling.
- "Clear Calling" (same Accessibility screen) is unrelated: Google's ML background-noise suppression for the far end of calls, off by default, no effect on volume levels.

## Future option: USB ADB-host dongle (not built)

- The PC script works because a USB host speaks ADB to the phone; a pocketable gadget could play that role with no Wi-Fi at all, since USB transport debugging needs no network.
- Best-fit hardware is ESP32-S3 (native USB-OTG on GPIO19/20, hardware RSA for ADB AUTH), not Pico: no ready-made ADB-host firmware was found for RP2040/Pico, and RSA-2048 signing would be software-only there.
- Existing starting point: [wolfxalpha4/esp32-adb-client](https://github.com/wolfxalpha4/esp32-adb-client) (MIT, fresh Sep-2026 repo) implements dual-mode USB-OTG + Wi-Fi ADB host with a shell CLI and BOOT-button handling, but is serial-CLI oriented and would need its main loop adapted to auto-run the mute command on enumeration/button press.
- Packaging catch: as USB host the gadget must supply 5V VBUS (≥1 A) to the phone, so it cannot be a passive phone-powered dongle; a Feather-style ESP32-S3 board with its own LiPo battery plus a short USB-C cable is the realistic pocket form factor.
- Dongle-shaped ESP32-S3 boards exist (e.g. LILYGO T-Dongle-S3, a thumb-drive-format ESP32-S3 with a USB plug and, on some variants, a LiPo connector/charger), but they are designed as USB *devices* powered by the host they plug into — the wrong power/role direction for an ADB host, where the gadget must source VBUS while the phone sinks it.
- Espressif's own ESP32-S3-USB-OTG dev board is the practical prototype platform: it has a dedicated USB Host port whose VBUS can be powered from USB_DEV or an attached LiPo via boost, i.e. exactly the power arrangement an ADB-host dongle needs, at dev-board size.
- Trust note: the gadget would hold an ADB private key the phone is authorised to accept, which is shell-equivalent — treat it like the PC's `~/.android/adbkey`, never lend it.
- Zero-DIY equivalent: a spare Android phone with Termux over a USB-OTG cable performs the same ADB-host role, at spare-phone size.
- Preferred dongle architecture (AP shim, no battery): the ESP32-S3 is powered by the phone over USB (normal accessory direction), broadcasts its own tiny Wi-Fi AP, and the phone joins it as a station — a real STA association with BSSID, which satisfies the `AdbDebuggingManager` gate that AP-only mode fails.
- Purpose is specifically the no-external-Wi-Fi cold start: after a reboot with no surrounding network, Shizuku cannot be started at all, and a dumb AP alone only reduces that to a manual Start tap.
- The dongle therefore acts as ADB-over-Wi-Fi client on its own subnet: mDNS-discovers the phone's `_adb-tls-connect` service, connects with an already-paired key, and shells the mute command directly — no Shizuku or Tasker needed in this path, and no taps after the one-time setup joins/pairing.
- Reusing the PC's existing `~/.android/adbkey` pair inside the firmware (the wolfxalpha template's `adb_keys.h` is built for exactly this) means the phone may accept the dongle with no new pairing dialog if that key was ever ticked "Always allow".
- One-time phone setup for the shim: join the dongle SSID, tick "Always allow" for Wireless debugging on that network, and keep the connection when Android warns it has no internet.
- Candidate hardware (AliExpress, no soldering, no custom PCB): ESP32-S3 Super Mini (23.5×18 mm, USB-C, ~$4–6, check flash size ≥8–16 MB for the ADB/TLS stack) on a short USB-C cable, or LILYGO T-Dongle-S3 (thumb-drive format, USB-A plug + adapter, ~$15, display/LED/button variants).
- Firmware work: fork wolfxalpha4/esp32-adb-client, replace STA-scan/CLI flow with SoftAP + DHCP + mDNS client + auto-connect-and-mute loop keyed on the phone joining.

## Sources

- [AOSP AudioService.java](https://raw.githubusercontent.com/aosp-mirror/platform_frameworks_base/android14-release/services/core/java/com/android/server/audio/AudioService.java)
- [Shizuku BootCompleteReceiver.kt](https://raw.githubusercontent.com/RikkaApps/Shizuku/master/manager/src/main/java/moe/shizuku/manager/receiver/BootCompleteReceiver.kt)
- [RikkaApps/Shizuku#2817](https://github.com/RikkaApps/Shizuku/issues/2817)
- [IAudioService.aidl (volume-group permission enforcement)](https://git.lhnlm.fr/Doremus/android_frameworks_base/-/raw/main/media/java/android/media/IAudioService.aidl)
- [TuneComp — Cannot Adjust the Call Volume on Google Pixel (Hearing aids toggle fix in comments)](https://tunecomp.net/cannot-adjust-call-volume-google-pixel)
