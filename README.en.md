# CarWithin

**English** · [简体中文](README.md)

[![Platform: iOS 16.0+](https://img.shields.io/badge/iOS-16.0%2B-blue)](#download-and-install) [![Status: released](https://img.shields.io/badge/status-released-brightgreen)](#quick-start) [![Release](https://img.shields.io/github/v/release/sageyy/CarWithin?label=release)](https://github.com/sageyy/CarWithin/releases/latest)

CarWithin runs CarPlay on the same iPhone that generates its interface. Use CarPlay directly on your iPhone for navigation and music, or send the display to a head unit, tablet, computer, or another phone on the local network. A receiving browser can send touch input back to CarPlay.

![CarWithin connection diagram showing playback on iPhone and output to a browser, wireless CarLife, compatible dashboards, or experimental AirPlay.](docs/images/carwithin-connections-en.png)

## Download and install

- [Download from GitHub Releases](https://github.com/sageyy/CarWithin/releases/latest). The current version is **1.0.28 (build 39)**.
- Download `CarWithin-1.0.28-unsigned.ipa` and sign and install it with an IPA sideloading tool using your own signing setup. Follow any iOS prompts for developer trust or Developer Mode.
- The minimum installation target is iOS/iPadOS 16.0 on arm64; iOS 15 is not supported. Same-device CarPlay, audio, and background behavior still need testing on iOS 16.x hardware. CarWithin uses private iOS interfaces. Compatibility depends on the device, OS version, and signing setup, and OS updates can affect it.

## What is new in 1.0.28

- Adding or editing a Wi-Fi preset now reads the SSID of the connected network automatically. A password previously saved by CarWithin is filled in; for a secured network used for the first time, enter the password once.
- With no Wi-Fi preset, the home screen shows a "Connect to dashboard Wi-Fi" / "Connect Wi-Fi" shortcut to system Wi-Fi settings. After connecting and returning, CarWithin opens the add-preset form, fills the SSID, and asks for the password.
- Wi-Fi name detection is now enabled. Allow Precise Location when asked; iOS does not let third-party apps read Wi-Fi passwords saved by the system.

## What is new in 1.0.27

- The top status banner now clearly shows vehicle disconnects, waiting for reconnect, active reconnect, Wi-Fi recovery, and successful recovery instead of staying on "Ready".
- When app auto-join reports a wrong-password error, only the hotspot configuration written by the app is removed. Saved passwords are kept and the system's saved Wi-Fi is used instead.
- Auto-reconnect after a long power-off is no longer blocked by a stale hotspot configuration written by the app.

## What is new in 1.0.25

- Reverted the 1.0.24 behavior that cleared the saved Wi-Fi password automatically. Wrong-password errors are logged only and no longer force re-entry on every launch or bike restart.
- Restored persistent saving of a correct Wi-Fi configuration, kept the "never submit an empty password" guard, and improved Keychain read compatibility.
- Skips App auto-join when the iPhone is already on the dashboard Wi-Fi subnet, avoiding repeated `code=8` errors while connected to the correct network.

## What is new in 1.0.24

- The Wi-Fi password became readable in the background after the first unlock, older Keychain items were migrated, and a failed Keychain read was no longer treated as an empty password.

## What is new in 1.0.23

- Auto-reconnect now verifies the iPhone is on the dashboard Wi-Fi subnet and adds throttling. When the phone is stuck on a personal hotspot or another network, it no longer burns through retries; it waits until the dashboard subnet is back. A reconnect in progress is no longer cancelled by repeated network-flap callbacks.
- Auto-join Wi-Fi failures now log the specific error code, making it easier to distinguish missing entitlement, background restrictions, or a wrong password.

## What is new in 1.0.22

- Refactored auto-reconnect into a single entry point with a generation guard so multiple reconnect sources can no longer cancel each other. Fixes the case where reconnect only happened after unlocking the phone; screen-on, screen-off, and unlock now share the same keep-alive reconnect path.

## What is new in 1.0.21

- Fixed CarPlay not reconnecting after the bike restarts: switching the bike off drops the dashboard PXC link (TCP10920), not the CarPlay event channel. A link failure now triggers a session restart with background keep-alive retained, so reconnection works with the screen on, off, or after unlocking. Automatic retries stop after 5 consecutive failures.

## What is new in 1.0.20

- Split CFMOTO and ZXMOTO into two separate options, each still adaptive in size. Each brand remembers its own reported native resolution independently. Old settings migrate to the matching brand automatically.

## What is new in 1.0.19

- Fixed CarPlay not reconnecting when the bike restarts while the iPhone screen is locked. With background keep-alive enabled, Wi-Fi recovery now triggers a background reconnect and restores keep-alive; keep-alive is no longer stopped while waiting to reconnect.

## What is new in 1.0.18

- Fixed CarPlay not reconnecting after the bike is switched off and back on. The app now immediately shows a "dashboard disconnected" state when the CarPlay event channel drops. With auto-start enabled, CarPlay reconnects when the dashboard Wi-Fi returns or when returning to the foreground; an explicit Stop by the user is respected.
- Bounded diagnostic log growth: session logs over 2MB are trimmed to the most recent 1MB so long runs do not consume excessive storage.

## What is new in 1.0.17

- Added an "Auto-start on App launch" option. When enabled, opening the app starts casting automatically and reconnects to the dashboard after the bike is switched off and the app relaunches. Wi-Fi and dashboard must be configured once beforehand.
- Added an "Auto-join dashboard Wi-Fi" option. When enabled, launch actively joins the saved dashboard Wi-Fi. This requires the Hotspot Configuration signing entitlement (a special Apple authorization) and shows a system confirmation; when unavailable, it falls back to the system's own Wi-Fi connection.

## What is new in 1.0.16

- Frame scaling now uses the GPU in the foreground and falls back to software rendering in the background, reducing CPU and power use at high resolutions while keeping locked-screen output stable.
- CFMOTO output queues derive their buffer window from the negotiated bitrate and FPS (~300ms bytes / 250ms frames), reducing dropped frames and keyframe recovery at high resolutions.
- Added `autoreleasepool` to CFMOTO, ZEEHO, Ninebot, and browser decode/input queues to lower peak memory at high bitrates.

## What is new in 1.0.15

- CFMOTO and ZXMOTO dashboards are now a single adaptive option. The size comes from PXC handshake, old model settings migrate automatically, and no per-model menu entries are needed.
- The dashboard's native size is remembered after the first connection. Later launches plan CarPlay at that size, so the instrument receives a native picture instead of an upscaled one.
- Encoding bitrate now scales with the negotiated size (3–12 Mbps), so higher-resolution dashboards are no longer capped by a fixed bitrate.

## What is new in 1.0.14

- Fixed false abnormal-exit reports. Entering the background now marks the foreground session as ended cleanly, so iOS background reclamation is no longer reported as a crash.
- Returning to the foreground marks the session as active again, so crashes in the foreground still produce an abnormal-exit report.

## What is new in 1.0.13

- Diagnostics > Crash Report now has “Clear Crash Reports”, which removes crash reports and exported diagnostic files while keeping ordinary logs.
- The existing “Clear Diagnostic Logs” action still clears current logs, previous session logs, and all crash reports.

## What is new in 1.0.12

- Fixed the memory spike in the CFMOTO/ZXMOTO dashboard output path: per-frame scaling and encoding are now wrapped in `autoreleasepool`, releasing roughly 2MB of temporary `CVPixelBuffer`/IOSurface memory per frame.
- Added byte-based backpressure to dashboard output, browser input, and local display queues so large frames cannot pile up in GCD queues.
- Diagnostic logs keep recording `phys_footprint` for memory validation.

## What is new in 1.0.11

- When Picture-in-Picture fails in the background, the app now degrades proactively: local display is disabled and browser/HLS caches are compressed, preserving output to the dashboard.
- Lowered video cache high-water marks: GOP 24MB to 8MB, HLS 32MB to 12MB, per-client pending 16MB to 8MB, local display queue 30 frames to 15 frames.
- Diagnostic logs now include `phys_footprint` every 30 log entries to detect steady memory growth.
- CarPlay feedback serialization errors are logged and return an empty response instead of affecting the control connection.

## What is new in 1.0.10

- The Log page now loads persisted logs immediately, so it is no longer empty after a restart.
- Added launch-time abnormal exit detection. If the previous session did not end cleanly, the app creates a report containing the pre-crash log tail.
- Fixed “Share Full Diagnostic Log” by presenting from the active settings sheet and adding a “Copy Full Diagnostic Log” fallback.
- The Crash Report page refreshes the latest report every time it opens.

## What is new in 1.0.9

- Added crash capture for `NSException` and common signals, with reports available inside the app after a crash.
- Added persistent diagnostic logs. Runtime logs are written to disk and survive a restart.
- Diagnostics > Crash Report can show and copy the latest crash report. The Log page can share the full diagnostic bundle or clear stored logs.
- This build is intended to capture intermittent crashes; use the report stack and pre-crash logs for the next fix.

## What is new in 1.0.8

- Fixed random crashes caused by H.264 encode/decode callbacks firing after their session object was released. Callbacks are now closed and drained before invalidation completes.
- Fixed a busy loop where a failed send could repeatedly consume the same 114 frame request, causing continuous encoder recreation.
- Output session start/stop/frame intake are now lock-protected and negotiated video size is updated serially to remove cross-thread races.
- Real-dashboard testing is still recommended; a successful build does not establish compatibility.

## What is new in 1.0.7

- Landed the ZXMOTO (Zhangxue) 500RR / 820RR / 820R profiles in local source. Public specs confirm a 5-inch TFT for 500RR and 6.2-inch TFT for 820RR / 820R with phone connection and navigation projection; local profiles remain aligned with PXC media negotiation.
- Fixed the 150AURA session dropping after a few minutes when the dashboard paused 114 frame requests or hit transient write timeouts. The link now waits for recovery and closes only after three consecutive write timeouts.
- GitHub Actions no longer reapplies source patches and builds directly from the patched source.
- Real-dashboard video and background behavior still need hardware testing; a successful build does not establish compatibility.

## What is new in 1.0.6

- Added output profiles for ZXMOTO (Zhangxue) 500RR, 820RR and 820R. They share the CFMOTO PXC protocol: 500RR is 5-inch 800x386, 820RR / 820R are 6.2-inch 1024x515; the actual video size follows the dashboard's media negotiation.
- Kept the relaxed 150AURA media-parameter validation for newer dashboards' fps and codec values.
- Connection, video and background behavior of the new models still need hardware testing; a successful build does not establish compatibility.

## What is new in 1.0.5

- Added output profiles for ZEEHO SE+ 5/5.5-inch, AE2 Pro 5-inch, and CFMOTO 5/6.2-inch dashboards, with a reorganized output menu.
- Added optional ANT BMS telemetry and battery cards, disabled by default.
- Added English app and browser-receiver interfaces; some new dashboard messages still fall back to Chinese.
- Improved saved Wi-Fi passwords, CarLife discovery and AirPlay recovery, and added supporter and contributor views.
- Added Feedback & Suggestions between Diagnostics and experiments and About.

The maintainer checked existing functionality for regressions. The new ZEEHO, CFMOTO and ANT BMS paths still need corresponding hardware testing by the maintainer; builds and simulated protocol tests do not establish compatibility with every model.

## Quick start

1. **Use CarPlay on the iPhone.** Open CarWithin, save your Wi-Fi details in the app if prompted, and start CarPlay. Once the display appears, you can use touch controls or switch to fullscreen.
2. **Use another device as the display.** Under Settings → Current output, choose Browser. Open Output settings and enable the local receiver page. Connect the iPhone and receiver to the same Wi-Fi. The network can be offline or provided by another device's hotspot. The iPhone running CarWithin must itself join Wi-Fi. Start CarPlay and open the HTTP address displayed by the app in the receiving browser.
3. **Use Safari on the same iPhone.** After starting CarPlay, use the option to open the receiver in the local browser under the app's output settings. If the page prompts you to start playback, tap it.
4. **Stop sharing when finished.** Stop CarPlay from the iPhone. The browser receiver has no sign-in. A device that can reach its address can view and control the CarPlay session, so use a trusted network.

## Browser playback and audio

| Mode | When to use it | Default port |
| --- | --- | --- |
| HTTP | First connection, network troubleshooting, or MSE compatibility playback | 9888 |
| HTTPS | Lower-latency playback in browsers with WebCodecs support | 9889 |

Set the HTTP port under Settings → Output settings. Set the HTTPS port and certificate under Settings → HTTPS settings. A blank HTTPS port typically uses the HTTP port plus one. Use the full address shown in the app.

### Set up HTTPS

1. Open the HTTP receiver page on the **receiving device**, then choose HTTPS setup. Check its certificate fingerprint against the iPhone app log.
2. On **iPhone or iPad**, download and install the profile, then enable full trust for its certificate under **General → About → Certificate Trust Settings**. On **Android**, download the Android certificate and follow the setup page to install it as a CA certificate. Menu names vary by device and OS.
3. Open the HTTPS address shown in the app. Browsers without WebCodecs use compatibility playback.

### Use a domain name

Choose an address mode under HTTPS settings:

- **Local IP:** use the iPhone's LAN address and trust its local certificate as described above.
- **sslip.io:** generate a hostname from the current IP without registering an account. The receiver still needs to trust the local certificate, and DNS resolution generally needs internet access. Use the new address displayed by the app after the IP changes.
- **DuckDNS:** enter a dedicated `name.duckdns.org` hostname and Token, then update it to the current IP. Obtain a domain certificate with an external ACME tool and import a P12/PFX containing its private key and full certificate chain. CarWithin does not issue or renew certificates automatically. Update DNS when the IP changes and replace the certificate before it expires. The Token, certificate, and file password stay in the device Keychain.

These modes do not create an internet tunnel or guarantee access through a head unit's private-network restrictions. The complete DuckDNS/public-certificate/head-unit path has not been verified; Tesla compatibility is not claimed.

### Choose where audio plays

- **iPhone output** is the default. Sound follows the speaker or Bluetooth device currently selected by iOS, including a paired head unit.
- **Wi-Fi audio** sends sound to the browser. Select it in the app's audio settings, then restart CarPlay. The page starts video and attempts to play audio automatically. If the browser blocks autoplay, use the on-page button to enable audio. Calls and Siri stay on the iPhone.
- On a computer, press Esc to exit browser fullscreen. The statistics control shows the decoder, dropped frames, and audio buffering.

## Display settings and the vehicle button

- **Follow the receiving display.** The browser reports its viewport. When several receiver pages connect, the first one determines the stream settings and the others receive the same video stream. If the first page closes, a remaining page can take over.
- **Use a fixed size.** If a head unit stretches the picture, shows a black screen, or stutters, try a fixed lower resolution, 30 FPS, or H.264 in the display settings. Applying a new display configuration may require restarting CarPlay.
- **Customize the vehicle button.** Use the vehicle settings to enable the button, pick a photo as its icon, or restore the default. Changes take effect when CarPlay starts again. In app fullscreen, use the vehicle button on the CarPlay home screen to exit. If the vehicle button is disabled, use the upper-left exit button.
- **Picture in Picture and background playback.** Choose when PiP should start in the Background and PiP section on the settings home page. The default is When leaving the app; you can also choose immediately after video appears or turn off automatic activation. For lock-screen use, enable **Allow CarPlay While Locked** under **Settings → General → CarPlay → CarWithin** on the iPhone. PiP shows live video. Use the app or browser for touch input.

## Wi-Fi presets and common settings

The top settings group includes User guide, Wi-Fi and network, Wi-Fi presets, Current output and Output settings. HTTPS settings appears when Browser output is selected.

Enter Wi-Fi credentials and go back to save them automatically. Enable the open-network option for a network without a password. Each SSID has one preset; editing its password updates that preset. Tap a saved preset when changing networks. Swipe to delete, then confirm; this also removes its saved password. The Wi-Fi form no longer rebuilds repeatedly while typing, reducing input stalls.

Some connection settings are locked while CarPlay is running; stop the session before editing them. Appearance, driving side, and audio are available on the settings home page. Logs are under Diagnostics and experiments; versions and updates are under About.

## Other output methods

- **Wireless CarLife.** For compatible head units, connect the head unit and iPhone to the same Wi-Fi. Select CarLife in CarWithin, open CarLife on the head unit, then start CarPlay. CarWithin can discover the head unit or use an IP address you enter. CarLife carries video and touch input, with H.264 up to 1080p at 30 FPS. Audio can play through the head unit's Bluetooth connection.
- **AirPlay (experimental).** Select AirPlay and start CarPlay. When the display is ready, use the AirPlay picker on the main screen to select a video receiver on the same network. AirPlay video is buffered. Touch input stays on the iPhone, and audio follows the iPhone or head unit Bluetooth route.

Fixed display sizes support common landscape and portrait aspect ratios.

### ZEEHO AE4 MAX2+ 6.2-inch display

Connect the iPhone to the instrument Wi-Fi, select the matching preset and choose ZEEHO 6.2-inch under Current output. Open projection on the instrument, then start CarPlay. Instrument IP discovery is enabled by default; turn it off under Output settings to use the retained manual address. Video uses H.264 at 1024×480 and up to 25 fps. Audio plays through the iPhone or Bluetooth. Operate CarPlay on the phone.

One instrument was tested successfully, including screen lock. Other models and long sessions require further testing.

### ZEEHO AE2 Pro 5-inch display

Connect the iPhone to the dashboard Wi-Fi, select the matching preset, then choose `极核 AE2 Pro 5 寸` under Current output. Start projection on the dashboard and start CarPlay in the app. The default dashboard address is `192.168.0.1`, configurable in Output settings. Video uses H.264 at the size reported by the dashboard, up to 25 fps. Projection was confirmed on one AE2 Pro.

### Additional dashboard support

- **Ninebot 7-inch:** Connect to the dashboard Wi-Fi, select this output, start CarPlay, then enable navigation casting in Ninebot app and keep it running in the background. Display was confirmed on one dashboard.
- **Ninebot 4.3-inch:** Uses the N1 90 protocol, with default address `192.168.169.1`. Follow the same startup order. Physical dashboard testing is pending.
- **AirPlay (experimental):** Startup and reconnection may fail, and the receiver may retain the last picture after stopping.

### ZEEHO SE+ 5/5.5-inch display

Choose the separate SE+ output. The 5/5.5-inch label names the intended profile family: one profile negotiates the reported pixel dimensions, rather than two independently verified physical-size implementations. Both ZEEHO modes offer automatic IP discovery and retain manual addresses. The 6.2-inch mode keeps its isolated original handshake/output at 1024×480 and 25 FPS.

SE+ offers a 1600×770 wide canvas or 800×480 compatibility canvas, plus 25/30/60 FPS targets. Start with 30 FPS and default compatibility transcoding. H.264 passthrough is opt-in and still needs instrument testing, as do sustained 60 FPS and lock-screen stability. Sent FPS is not panel refresh. The sound page provides the system audio route picker. See [implementation and validation scope](docs/zeeho-seplus-experimental.md).

### Ninebot 5-inch display

Connect the iPhone to the instrument Wi-Fi, select its saved Wi-Fi preset, and choose Ninebot 5-inch under Current output. Start CarPlay. If the dashboard has no picture, keep CarWithin running, enable projection navigation in the Ninebot app, then close the Ninebot app from the app switcher after the dashboard shows a picture and return to CarWithin. The default instrument IP is `192.168.1.1`, configurable under Output settings. Audio plays through the iPhone or Bluetooth; control CarPlay on the phone.

One instrument was tested with repeated backgrounding and screen locks. Perceived latency was approximately 500–600 ms. Other instrument versions need testing.

**Startup order: start local CarPlay in CarWithin first, then enable navigation casting in the Ninebot app.** Starting Ninebot casting first can occupy the local casting port. If you see `bind …:5012 failed: Address already in use (errno 48)`, stop CarWithin, exit navigation casting in the Ninebot app and other casting apps, then retry in that order. This error means a local port is occupied; if Wi-Fi also disconnects, include the startup log so it can be investigated separately. Whether the Ninebot app must remain running for a 5-inch dashboard varies by model. For 7-inch and 4.3-inch dashboards, keep it in the background as described in their sections.

### Tailing 4.3-inch display

This mode targets the **TL-DASH-V2** instrument display. Other models and firmware still need testing.

1. Connect the iPhone to the instrument's Wi-Fi and enter that network's credentials in Wi-Fi and network.
2. Select Tailing 4.3-inch under Current output. The instrument IP defaults to `192.168.1.1`; change it under Output settings if needed.
3. Enable mirroring on the instrument, exit other mirroring apps, and start local CarPlay in CarWithin. The connection card on the main screen shows its status.

The instrument receives 480×272 video at up to 20 FPS. Audio uses the iPhone's current speaker or Bluetooth route. The instrument does not send touch input back; operate CarPlay on the iPhone. Matching display parameters are applied automatically; switching to another output restores its previous settings.

Video and recovery after locking the iPhone have been confirmed on one instrument. If locking invalidates the decoder, CarWithin rebuilds it from a keyframe and resumes; a brief pause may occur. Extended playback, repeated locking, network-loss recovery, and other instruments have not all been verified.

### CFMOTO 5-inch and 6.2-inch dashboards

Join the dashboard Wi-Fi on the iPhone, select the corresponding CFMOTO output, enable dashboard projection and start CarPlay. Set the dashboard address in Output settings. Leaving it blank tries `.1` on the local subnet; this is a guess, not a discovered DHCP gateway. Enter the real address if it fails. A separate PXC session uses TCP 10920/10921/10922 and probe port 10930, with negotiated, aligned video dimensions. Audio and controls remain on the iPhone or its Bluetooth device. The maintainer has no CFMOTO dashboard, so connection, video and background behavior need hardware testing.

### ZXMOTO 500RR / 820RR / 820R dashboards

Join the dashboard Wi-Fi, select "ZXMOTO 500RR", "ZXMOTO 820RR" or "ZXMOTO 820R" under Current output, enable dashboard projection, then start CarPlay. All three share the CFMOTO PXC session (TCP 10920/10921/10922, probe 10930): 500RR is 5-inch 800x386, 820RR / 820R are 6.2-inch 1024x515; the actual encode size follows the dashboard's reported media parameters, aligned to 16 px. Set the dashboard IP in Output settings; leaving it blank tries `.1` on the local subnet. Audio and controls stay on the iPhone or its Bluetooth device. Connection, video and background behavior still need hardware testing.

### ANT BMS battery cards

Enable reading under Settings → Battery & BMS and explicitly select the Bluetooth device. The feature is off by default and only queries telemetry; it does not change battery parameters. Configure fields, position, size and transparency for charge level, voltage, current, power, temperature and cell-voltage spread. Old values are hidden after five seconds without valid new data.

Cards currently appear in the phone CarPlay preview and Ninebot 5/7-inch video. Ninebot 4.3-inch, browser and other dashboard outputs do not include the card in this version. The maintainer has no ANT BMS hardware; connectivity, background behavior and model compatibility need testing. See [implementation scope](docs/ant-bms-display.md).

## Feedback, support and contributors

Settings → Feedback & Suggestions opens the [feedback survey](https://v.wjx.cn/vm/e5IX6eZ.aspx). Copy diagnostic logs from Diagnostics and experiments → Logs → Copy logs, and check for unrelated personal information before submitting them.

About → Appreciation & Support lists supporters and development/testing contributions; Buy me a coffee provides Alipay and WeChat options. Support is optional and does not affect features, updates or adaptation priorities.

Code contributions in this release: [yiquchangge1](https://github.com/yiquchangge1) (SE+), [武汉 / yuliang-shuji](https://github.com/yuliang-shuji) (AE2 Pro), [Boos4721](https://github.com/Boos4721) (ANT BMS), and [扫毒单位 / SDDW007](https://github.com/SDDW007) (CFMOTO). Original commits and GitHub authorship are preserved.

## Check for updates and install a newer version

- About → Check for updates shows the latest release, including when your installed version is already current. Expand the full release notes or use Version history for older releases.
- Automatic checks run while the app is idle in the foreground, with a 24-hour interval after success and a 15-minute retry after failure. A new-version prompt offers Download, Later, and Ignore this version. Checks are deferred and package downloads restricted during a CarPlay session.
- After downloading and verifying the IPA, CarWithin opens the system share sheet. Open it in a compatible signing tool or save it to a folder you choose. Signing and installation are completed in that tool; CarWithin does not install the IPA itself.
- When upgrading from 1.0.0, its older updater opens the GitHub release page. Download, sign, and install this version there; in-app downloading and sharing become available after upgrading.

## Troubleshooting

- **CarPlay stays on Connecting.** After about five seconds, the app shows a small hint. Try turning the iPhone Wi-Fi off and on and check the saved credentials. The hint does not interrupt startup.
- **The page will not open.** Check that CarPlay is running and the local receiver page is enabled. Confirm that the devices can reach each other and try the HTTP address first. If HTTPS shows a certificate error, follow the setup steps on the receiving device.
- **The page connects but shows no picture.** Try a different browser, H.264, a lower resolution, or a lower frame rate. X Browser played HTTP and HTTPS on a Redmi K30 5G in testing. Chrome 109 on the same device showed an H.265 decoding error. If switching pages exhausts the hardware decoder, restart the browser and try again.
- **The picture plays without sound.** Select Wi-Fi audio in the app, restart CarPlay, and use the browser's enable-audio button if it appears. Check the volume on the receiving device.
- **Check your version or report a problem.** Open **Settings → About** for the installed version, update check, and release history. For a bug report, include the device models, OS and browser versions, HTTP or HTTPS, codec and resolution, and any relevant lines from the app's diagnostic log. [Report an issue](https://github.com/sageyy/CarWithin/issues)

## How it works and license

A virtual accessory lets the iPhone connect to its local CarPlay receiver. CarWithin presents video and audio generated by iOS and sends touch events back. The browser receives the video over WebSocket, using MSE for compatibility or WebCodecs for low-latency decoding where supported.

CarWithin is based on tds-car-kit. The combined distribution is licensed under AGPL-3.0-only; underlying GPL-3.0-or-later code and third-party components retain their own licenses. See LICENSE and THIRD_PARTY_NOTICES.txt. The CarLife implementation is adapted from [OpenXPlay-Stream](https://github.com/OpenXPlay/OpenXPlay-Stream) under AGPL-3.0-only. Protocol work draws on [PlayPort](https://github.com/youcci/playport), [DiPlay](https://github.com/shihabal3amri/DiPlay), and [xcertplay](https://github.com/shilapi/xcertplay). The project also uses the MIT-licensed [BigInt](https://github.com/attaswift/BigInt) library. CarWithin is an independent project and has no official affiliation with Apple.


## Author and support

### ☕ Buy me a coffee

CarWithin started as a small side project. Thank you to everyone who shared their experience and helped me spot device compatibility and display issues. If CarWithin has been useful to you, you're welcome to buy me a coffee to support ongoing development, testing, and maintenance.

| Alipay QR code | WeChat appreciation code |
| :---: | :---: |
| <img src="docs/support/alipay.png" alt="Alipay QR code" width="156"> | <img src="docs/support/wechat.png" alt="WeChat appreciation code" width="156"> |
| [Open the Alipay link](https://qr.alipay.com/fkx16608y1puemmltuocze0) | [View the full-size WeChat code](docs/support/wechat.png) |

Contributions are entirely optional. Downloads, features, and updates are available to everyone. Starring the project, sharing it, and reporting issues are also ways to help.

[Follow the author on Douyin](https://v.douyin.com/x64M2NbYj0A/)

Copyright © 2026 xmz28
