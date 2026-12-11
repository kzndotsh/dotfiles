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

## Enable flags

| Flag | Default | Purpose |
|------|---------|---------|
| `blender.enable` | true | Blender with HIP |
| `blender.pythonPackages` | `_: [ ]` | Python modules for add-ons that import third-party packages |
| `tools.enable` | false | f3d, MeshLab, Material Maker |

## Gotchas

- **GPU:** Preferences → System → Cycles Render Devices → **HIP**. Use `pkgsRocm.blender`, not `blender.override { rocmSupport = true; }` (different hash, not cached → hours of ROCm build). `blender-hip` was removed from nixpkgs.
- **No `HSA_OVERRIDE_GFX_VERSION`:** Cycles ships a native `kernel_gfx1031` fatbin. HIP-RT is off in nixpkgs, so no hardware RT on HIP.
- **OptiX/CUDA:** Nvidia only, n/a here. EEVEE runs on OpenGL/Vulkan via Mesa, no ROCm needed.
- **Wayland:** native GHOST Wayland. Sway is upstream-tested; integer 2× scale avoids the fractional-scaling cursor bug. Fallback: `WAYLAND_DISPLAY= blender` (XWayland).
- **Add-ons/extensions:** install from Blender's Extensions UI into `~/.config/blender/<ver>/extensions` (pure Python works as-is). Add-ons that `pip install` at runtime fail (read-only store Python) — add the module to `threeD.blender.pythonPackages` instead.

## Related

- [`../hardware/AGENTS.md`](../hardware/AGENTS.md) — amdgpu / OpenCL
- [`../ai/AGENTS.md`](../ai/AGENTS.md) — Ollama ROCm (needs the gfx override; Blender doesn't)
