"""Enable NVIDIA OptiX (or CUDA fallback) GPU rendering in Blender Cycles.

Can be passed before a .blend or user script:
  blender -b --python /opt/turbo-helpers/blender_optix.py --python render.py
Registers a persistent render_init handler so even scripts that default to CPU
automatically switch Cycles to GPU when a CUDA/OptiX device is present.
"""
import bpy
from bpy.app.handlers import persistent


def enable_gpu(scene=None):
    prefs = bpy.context.preferences.addons.get("cycles")
    if not prefs:
        return False
    cp = prefs.preferences
    selected = None
    for backend in ("OPTIX", "CUDA"):
        try:
            cp.compute_device_type = backend
            cp.get_devices()
            gpus = [d for d in cp.devices if d.type == backend]
            if gpus:
                for d in cp.devices:
                    d.use = (d.type == backend)
                selected = (backend, [d.name for d in gpus])
                break
        except Exception:
            continue

    if not selected:
        print("[turbo-blender] No OptiX/CUDA GPU detected; keeping CPU.", flush=True)
        return False

    scenes = [scene] if scene is not None else list(bpy.data.scenes)
    for sc in scenes:
        if sc.render.engine == "CYCLES":
            sc.cycles.device = "GPU"
    print(f"[turbo-blender] Enabled {selected[0]} GPU: {', '.join(selected[1])}", flush=True)
    return True


@persistent
def _on_render_init(scene, *_args):
    enable_gpu(scene)


if _on_render_init not in bpy.app.handlers.render_init:
    bpy.app.handlers.render_init.append(_on_render_init)

enable_gpu()
