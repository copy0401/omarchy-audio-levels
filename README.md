# Audio Levels

An Omarchy (Quattro) bar widget that visualizes **real-time microphone input** and **system output** levels in a single transparent horizontal bar.

![Preview](preview.png)

## Features

- **Single horizontal bar**, transparent background, sits like any other bar icon.
  - Left half grows from the center toward the left: **microphone input** level.
  - Right half grows from the center toward the right: **system output** level.
- **dB color zones on the input half**
  - `-60 ~ -12 dB` → green `#00e676` (normal)
  - `-12 ~ -3 dB` → amber `#ffd600` (hot)
  - `-3 ~ 0 dB` → red `#ff1744` (clipping)
- **Peak Hold marker** on the input half
  - Bright white in the green/amber zones.
  - Once the red zone is reached it **latches to pure red `#ff0000`** and stays until manually reset — a reminder that clipping happened.
- **Interaction**
  - Left click on the left half → toggle microphone mute.
  - Left click on the right half → toggle system output mute.
  - Wheel → adjust that half's volume in 5% steps; the end icon briefly shows the new `%` (0.5 s).
  - Middle click on the left half → reset the latched Peak Hold.
- System-output half uses the Omarchy theme accent color; it turns red above `0.95` level.
- All colors live in `LevelBar.qml` and can be edited there.

## How it reads audio

Levels come from Quickshell's `PwNodePeakMonitor` on `Pipewire.defaultAudioSource` and `Pipewire.defaultAudioSink`. These are **live audio levels**, not volume settings. The `%` shown during wheel adjustment is the volume setting (gain) — the two are intentionally different and complementary.

Mute state and virtual sources (no `PwNode.audio`) go through Omarchy's `UntypedInput` singleton (`wpctl`).

## Requirements

- Omarchy Quattro / Quickshell with `qs.Ui` and `qs.Commons`.
- PipeWire with a default source and sink.
- `wpctl` available for virtual audio sources.

No network access. No external commands except those managed by Omarchy's `UntypedInput`.

## Install

```bash
omarchy plugin add https://github.com/copy0401/omarchy-audio-levels.git --enable
```

Or clone manually into `~/.config/omarchy/plugins/copy0401.audio-levels/`.

Move it in the bar if needed:

```bash
omarchy bar move copy0401.audio-levels --section right
```

## Uninstall

```bash
omarchy plugin disable copy0401.audio-levels
omarchy plugin remove copy0401.audio-levels --yes
```

## Files

| File | Purpose |
|------|---------|
| `manifest.json` | Plugin contract (id, name, kind, entry point) |
| `AudioVolumeBars.qml` | Bar widget: PipeWire nodes, mute/volume interaction, peak reset |
| `LevelBar.qml` | The level bar: dB zones, peak hold, icons / `%` display |

## License

MIT — see [LICENSE](LICENSE).

---

## 繁體中文

在 Omarchy 上方 bar 顯示一條透明的即時音量條：左半是**麥克風輸入**、右半是**系統輸出**。

- 輸入端以 dB 分三色：綠（正常）、琥珀（偏高）、紅（削波）。
- Peak Hold 平時是白線；一旦觸及紅區就鎖定純紅，必須**中鍵點左半**才重置。
- 左鍵靜音、滾輪調音量（調時該端短暫顯示 `%`）。
- 需要 PipeWire 與 Omarchy Quattro；虛擬麥克風由 `UntypedInput`（`wpctl`）處理。
