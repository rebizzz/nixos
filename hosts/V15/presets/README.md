# V15 EasyEffects Presets

Speaker and mic profiles for the Lenovo V15 G2 ITL (`Realtek ALC257`). Built to replace the Windows Dolby Audio + Elevoc APO stack without blowing out the 1.5W chassis drivers or sounding tinny.

They only target the built-in laptop speakers and bezel mics. Anything else (headphones, HDMI, Bluetooth, USB mics) automatically falls back to `Nothing`.

## Output Profiles (`output/`)

All four speaker profiles run the extracted `irs/Dolby-Balanced-ae2cd220.irs` speaker correction (derived from `dolby-tuning.xml`), cut everything below `110 Hz` so the tiny drivers don't rattle, tame the `335 Hz` box resonance, restore `1 kHz` vocal body, and brickwall-limit at `-1.0 dB`.

| Preset | What it's for | What it does |
| --- | --- | --- |
| `V15-Balanced` | Everyday desktop, YouTube, mixed browsing | Even volume across loud and quiet clips via BS.1770 autogain (`-13.5 LUFS`) plus a gentle 4-band limiter guard so voices stay clear and loud peaks never clip. |
| `V15-Music` | Music, OSTs, FLAC playback | Drops multiband compression so drums and transients keep punch (`~8.5%` CPU). Adds subtle harmonic bass (`145 Hz`) and tiny stereo width (`0.04`) with a clean, un-hyped top end. |
| `V15-Movie` | Movies, anime, shows | Lifts quiet dialogue (`2.45 kHz` + mild vocal-band upward boost), widens stereo slightly (`0.10`), keeps sub-bass harmonic weight, and reins in explosions without dulling top-end air. |
| `V15-Game` | Gaming, low-latency audio cues | Strips heavy loudness/dynamics plugins for minimal latency and ~`3%` CPU (`1.0 ms` limiter lookahead). Pushes `2.25–4.5 kHz` so footsteps, reloads, and UI cues cut through cleanly. |
| `Nothing` | Headphones / external speakers | Pure passthrough. Do not use speaker presets on headphones — they will sound mid-scooped and lacking sub-bass. |

## Mic Profiles (`input/`)

| Preset | What it's for | What it does |
| --- | --- | --- |
| `V15-Mic-Clean` | Calls, Discord, recordings on headphones | Default mic profile. Runs `85 Hz` high-pass, DeepFilterNet AI noise removal (`72 dB` suppression), noise gate before EQ/compression, wide de-esser (tames harsh "s" sounds without muffling voice air), and a `-1.0 dB` limiter. |
| `V15-Mic-RNNoise` | Battery-saving calls | Swaps DeepFilterNet for lightweight `RNNoise` with soft VAD release (`220 ms`). Uses far less CPU while still killing fan, typing, and room hum cleanly. |
| `V15-Mic-Speakerphone` | Open-speaker calls (no headphones) | Adds WebRTC echo cancellation (`echo_canceller#0`) before stronger DeepFilterNet (`78 dB`) so speaker output doesn't feed back into your call. |
| `Nothing` | External USB / studio mics | Raw hardware input passthrough. |

## Autoload & Switching

- `autoload/` sets `V15-Balanced` when `Speaker` is active and `V15-Mic-Clean` on `Digital Microphone`.
- Switch anytime from terminal or the EasyEffects UI:

```bash
easyeffects -l V15-Music
easyeffects -l V15-Mic-Speakerphone
```

Home Manager seeds files from here into `~/.local/share/easyeffects/` only if missing (see `modules/home/services/easyeffects.nix`), so local GUI edits aren't wiped on `just switch`. If you update a JSON in git, copy it over `~/.local/share/easyeffects/` to apply live.
