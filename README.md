# ES8336 Speaker Fix for Linux

My laptop played sound just fine when I talked to ALSA directly, but YouTube and
every other app stayed completely silent. If that sounds familiar, this small
script might save you a few hours.

It runs quietly in the background, keeps the ES8336 mixer switches on, and picks
the Speaker or Headphones profile for you.

## Is this your problem?

Check before installing. These commands don't change any settings.

**1. Do you have this sound card?**
```sh
cat /proc/asound/cards
```
You should see something like `sofessx8336` or `ES8336`. If not, stop here.
This isn't for your machine.

**2. Does the hardware itself work?** (turn your volume down first)
```sh
speaker-test -D hw:0,0 -c 2 -t wav -l 1
```
Replace the first `0` with your card number from step 1. "Device busy" only
means something else is using the card.

**3. Do normal apps fail?**
```sh
pw-play /usr/share/sounds/alsa/Front_Center.wav
```
On my laptop this said `no target node available`.

**4. Is PipeWire on the wrong output?**
```sh
LC_ALL=C pactl list cards | grep -E 'Active Profile|\[Out\]'
```
My active profile used `Headphones` with nothing plugged in, and that port was
marked `not available`.

If steps 2 to 4 look like yours, carry on. If even step 2 is silent, the cause
may be different (mixer, driver or firmware), so don't expect too much.

## What you need

- A systemd based distro
- PipeWire, pipewire-pulse and WirePlumber
- `pactl` (`libpulse` on Arch, `pulseaudio-utils` on Debian/Ubuntu/Fedora)
- `amixer` and `alsactl` (`alsa-utils`)

## Install

With git:

```sh
git clone https://github.com/Hokiwze/es8336-speaker-fix.git
cd es8336-speaker-fix
bash install.sh
```

Without git:
1. On this page click **Code → Download ZIP** and extract it.
2. Open a terminal inside the extracted folder.
3. Run it as your normal user, **without sudo**:

```sh
bash install.sh
```

That's it. It starts right away and again every time you log in.
If you already had a service with the same name, it gets backed up first.

No reboot needed, so it should also work from a live USB. Handy if you're still
on Windows and want to check your sound first. Changes on a live USB are usually
gone after shutdown.

## Did it work?

```sh
systemctl --user status es8336-speakers.service --no-pager
journalctl --user -u es8336-speakers.service -b --no-pager
paplay /usr/share/sounds/alsa/Front_Center.wav
```
Then play a video. If the browser is still quiet, close it completely and open
it again.

## Uninstall

From the folder:
```sh
bash uninstall.sh
```

Already deleted the folder? Do it by hand:
```sh
systemctl --user disable --now es8336-speakers.service
rm ~/.local/bin/es8336-speakers.sh ~/.config/systemd/user/es8336-speakers.service
systemctl --user daemon-reload
```
Your last audio profile and mixer settings stay as they are.

## Don't want automatic profile switching?

```sh
systemctl --user edit es8336-speakers.service
```
Add this, save, then restart the service:
```ini
[Service]
Environment=AUTO_PROFILE=0
```
```sh
systemctl --user restart es8336-speakers.service
```

## Good to know

- The speakers are **always switched on**, so they may keep playing when you
  plug in headphones. My laptop once reported headphones and went silent, and I
  prefer noisy over mute.
- If jack detection flips back and forth, sound may cut out.

## Tested on

Axioo HYPE 1 (Celeron N4020), CachyOS with Hyprland.

Speakers and mic worked during troubleshooting. Headphone output, cold boot,
suspend and long sessions are **not properly tested yet**. ES8336 laptops are
wired in different ways, so yours may behave differently.

## Want to test it? Go ahead!

So far this has only been tested on one laptop (Intel, Axioo HYPE 1, CachyOS),
so reports from other machines really help. It doesn't matter whether it works
or not, both are useful.

**Things worth checking:**
- Sound from the speakers (browser, video, music)
- Headphones or headset: plug in, then unplug
- Built-in mic and headset mic
- After a full shutdown and power on
- After suspend and resume

**AMD laptops** are unknown territory. The installer may stop if it doesn't
recognize your sound card. That's expected, and I'd still love to see your
details.

When you open an Issue, include your laptop model, CPU, distro and what worked
or didn't, plus the output listed below. If it causes trouble, just run
`bash uninstall.sh`.

## Still silent?

Open an issue with your laptop model, distro and the output of:
```sh
cat /proc/asound/cards
LC_ALL=C pactl list cards
journalctl --user -u es8336-speakers.service -b --no-pager
```
Have a quick look first and remove anything personal.
Built with help from Claude.

## License

MIT. Use it, change it, share it.
