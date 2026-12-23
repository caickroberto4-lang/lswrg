# LEGO Star Wars: The Video Game -- Native Port for AArch64 Handhelds

A native port of **LEGO Star Wars: The Video Game** using **gc-recomp** (static PPC->AArch64 recompilation) and **Starlet** (GX->OpenGL ES 3.1).

## Installation

1. Copy this entire folder to your ports directory (e.g., `/roms/ports/legostarwarsthevideogame/`)
2. Obtain your own disc image of LEGO Star Wars: The Video Game (GL5E4F, USA, revision 0)
3. Place the disc image (`.iso`, `.gcm`, or `.rvz` format) in `legostarwarsthevideogame/gamefiles/`
4. Launch from PortMaster or your frontend

### First Launch

The first launch will translate the game's executable (~10,000-20,000 functions) from PowerPC to AArch64. This takes **3-10 minutes** on RK3326 and shows a progress bar. Subsequent launches load the cached code instantly.

### Disc Formats

- `.iso` / `.gcm` -- Raw disc images
- `.rvz` -- Dolphin's compressed format (Zstandard, default)
  - RVZ compressed with bzip2/LZMA must be re-compressed in Dolphin

## Configuration

Edit `portverse.cfg` to adjust:

| Setting | Default | Description |
|---------|---------|-------------|
| `FPS` | `24` | Drawn frames/sec (game logic stays 60Hz) |
| `RENDER_DIVISOR` | `2` | 3D resolution divisor (1=native, 2=half, 3=third) |
| `SATURACAO` | `1.3` | Color saturation multiplier |
| `CONTRASTE` | `1.1` | Contrast multiplier |
| `IDIOMA` | `pt` | Language: `pt` (Portuguese) or `en` (English) |
| `BOOT` | `0` | Show Portverse boot animation |

### Performance Tuning (RK3326)

- **Balanced (recommended)**: `FPS=24`, `RENDER_DIVISOR=2` (default)
- **Better visuals**: `FPS=20`, `RENDER_DIVISOR=1` (slower)
- **Max performance**: `FPS=30`, `RENDER_DIVISOR=3` (lower quality)

## Memory Cards

Saves are stored in `legostarwarsthevideogame/saves/USA/Card A/` as **Dolphin-compatible GCI files**. Copy them to/from Dolphin's `GC/USA/Card A/` folder to move saves between device and PC.

## Controls

| Handheld | GameCube |
|----------|----------|
| Bottom face button | A |
| Left face button | B |
| Right face button | X |
| Top face button | Y |
| L1, L2 | L |
| R2 | R |
| R1 | Z |
| Start | Start |
| D-Pad | D-Pad |
| Left stick | Control Stick |
| Right stick | C Stick |

PortMaster exit chord (usually Select+Start) quits and saves memory card.

## Requirements

- AArch64 (ARM64) device
- OpenGL ES 3.1+
- glibc 2.27+
- 1GB+ RAM recommended (512MB may OOM)

## Credits

- **gc-recomp**: https://github.com/Producdevity/gc-recomp (GPL-3.0)
- **Starlet**: https://github.com/Producdevity/starlet (GPL-3.0)
- **Symbol map**: doldecomp/<game> (CC0)
- **Original port**: Producdevity (Portverse Cube)

## License

This port package contains no game code. The translation cache is generated from your own disc.
gc-recomp and Starlet are GPL-3.0 -- source available at their repositories.

This is an unofficial fan project, not affiliated with Nintendo.
