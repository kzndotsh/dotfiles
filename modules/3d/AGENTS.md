# AGENTS.md — 3d

> Scope: `modules/3d` — inherits [`AGENTS.md`](../../AGENTS.md) unless noted.

Blender and 3D companions for the **`ikigai` desktop host only** (RX 6700 XT, Sway). Options live under `threeD.*` (Nix attr names can't start with a digit).

## Quick facts

- `threeD.enable` master switch
- **Verify:** `nix build .#nixosConfigurations.ikigai.config.system.build.toplevel`
- HIP smoke test: `blender -b --factory-startup --python-expr "import bpy;p=bpy.context.preferences.addons['cycles'].preferences;p.compute_device_type='HIP';p.get_devices();print([d.name for d in p.devices])"`

## Files

| File | Role |
|------|------|
| `default.nix` | `threeD.enable`, imports |
| `blender.nix` | `pkgs.pkgsRocm.blender` (HIP Cycles); `threeD.blender.pythonPackages` → `withPackages` |
| `tools.nix` | f3d (viewer + thumbnailer), MeshLab, Material Maker |
| `pipeline.nix` | gltfpack, ktx-tools, ImageMagick, OpenImageIO; gltf-transform via mise; extras: AssetRipper, tev, assimp |

## Enable flags

| Flag | Default | Purpose |
|------|---------|---------|
| `blender.enable` | true | Blender with HIP |
| `blender.pythonPackages` | `_: [ ]` | Python modules for add-ons that import third-party packages |
| `tools.enable` | false | f3d, MeshLab, Material Maker |
| `pipeline.enable` | false | GLB/texture CLIs + gltf-transform (mise `conf.d/3d.toml`) |
| `pipeline.extras.enable` | false | AssetRipper, tev, assimp (needs `pipeline.enable`) |

## Gotchas

- **GPU:** Preferences → System → Cycles Render Devices → **HIP**. Use `pkgsRocm.blender`, not `blender.override { rocmSupport = true; }` (different hash, not cached → hours of ROCm build). `blender-hip` was removed from nixpkgs.
- **No `HSA_OVERRIDE_GFX_VERSION`:** Cycles ships a native `kernel_gfx1031` fatbin. HIP-RT is off in nixpkgs, so no hardware RT on HIP.
- **OptiX/CUDA:** Nvidia only, n/a here. EEVEE runs on OpenGL/Vulkan via Mesa, no ROCm needed.
- **Wayland:** native GHOST Wayland. Sway is upstream-tested; integer 2× scale avoids the fractional-scaling cursor bug. Fallback: `WAYLAND_DISPLAY= blender` (XWayland).
- **Add-ons/extensions:** install from Blender's Extensions UI into `~/.config/blender/<ver>/extensions` (pure Python works as-is). Add-ons that `pip install` at runtime fail (read-only store Python) — add the module to `threeD.blender.pythonPackages` instead.
- **VRM:** "VRM format" add-on (saturday06) from Extensions UI (extensions.blender.org/add-ons/vrm). Not in nixpkgs; pure Python, so no `pythonPackages` entry needed.
- **gltf-transform:** pinned in `pipeline.nix` as a mise fragment, installed by the `mise-global-tools` user unit (needs node from `modules/dev/mise.nix`). After a bump: `systemctl --user restart mise-global-tools`. Its `ktx2`/`uastc`/`etc1s` commands call `ktx` on PATH (ktx-tools). `sharp` (texture resize) is a prebuilt binary and runs via nix-ld.
- **gltfpack vs gltf-transform:** gltfpack is the fast one-shot packer (`-cc` meshopt, `-tc` KTX2); gltf-transform is for inspect/validate/prune/resize steps. three.js loads both with `MeshoptDecoder` + `KTX2Loader`.
- **AssetRipper:** `AssetRipper` starts a local web UI and opens a browser. GPL-3, from nixpkgs.
- **No global `LD_LIBRARY_PATH`** for Python wheels (UnityPy etc.): nix-ld already ships zlib; see `../programs/nix-ld.nix`. Use mise's Python for venvs.

## Related

- [`../hardware/AGENTS.md`](../hardware/AGENTS.md) — amdgpu / OpenCL
- [`../ai/AGENTS.md`](../ai/AGENTS.md) — Ollama ROCm (needs the gfx override; Blender doesn't)
