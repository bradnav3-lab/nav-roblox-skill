"""A real splash from Blender's fluid solver (Mantaflow), for the water lab (2026-11-05). Runs inside headless Blender
through tools/one_blender.sh:

  tools/one_blender.sh -P art/vfx/water_sim.py      -> art/vfx/out/splash/frame_NN.obj (+ splash.json)

A ball of water is thrown down onto a dry floor and the solver works out the rest: it flattens, a sheet races out
along the floor, its rim lifts into a crown and throws drops. Each frame's surface is decimated to a game budget
and written as an OBJ with the impact point at the origin (Blender Z up). build_water.py imports them as
wsplash_NN; the client plays them one after another (on the ground as they are, or turned to face the thrower on
a body or a wall). Treat the sim's metres as about 3 studs; the client scales the splash to the hit.

Env: SPLASH_RES (solver resolution, default 110), SPLASH_TRIS (triangles per frame, default 1100).
"""
import json
import math
import os
import shutil

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out", "splash")
CACHE = os.path.join(HERE, "out", "splash_cache")

RES = int(os.environ.get("SPLASH_RES", "110"))
TRIS = int(os.environ.get("SPLASH_TRIS", "1100"))
FPS = 30
FIRST, LAST = 4, 19  # the frames kept: from the touch-down to the crown falling apart (16 frames, 0.5 s)
END = LAST + 1


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.frame_start, scene.frame_end = 1, END
    shutil.rmtree(CACHE, ignore_errors=True)
    shutil.rmtree(OUT, ignore_errors=True)
    os.makedirs(OUT, exist_ok=True)

    # the domain: 3 x 3 m, 1.6 m tall, its floor at z = 0 (the floor is the domain's own wall)
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0.8))
    dom = bpy.context.active_object
    dom.name = "domain"
    dom.scale = (3.0, 3.0, 1.6)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    mod = dom.modifiers.new("Fluid", "FLUID")
    mod.fluid_type = "DOMAIN"
    ds = mod.domain_settings
    ds.domain_type = "LIQUID"
    ds.resolution_max = RES
    ds.use_mesh = True
    ds.mesh_scale = 2  # the surface at twice the solver's resolution: thin sheets and round drops
    ds.mesh_smoothen_pos = 2
    ds.mesh_smoothen_neg = 2
    ds.mesh_particle_radius = 1.6
    ds.cache_directory = CACHE
    ds.cache_type = "ALL"
    ds.cache_frame_start = 1
    ds.cache_frame_end = END
    ds.use_adaptive_timesteps = True
    ds.cfl_condition = 2.0
    ds.use_flip_particles = True
    ds.flip_ratio = 0.97
    ds.particle_radius = 1.0
    ds.use_diffusion = True
    ds.surface_tension = 0.08  # holds the rim together a little (water is a little sticky at this size)

    # the ball: 0.26 m, thrown down and a little forward, so the sheet races out further one way
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.26, location=(0, -0.08, 0.55), segments=32, ring_count=16)
    ball = bpy.context.active_object
    ball.name = "ball"
    fm = ball.modifiers.new("Fluid", "FLUID")
    fm.fluid_type = "FLOW"
    fs = fm.flow_settings
    fs.flow_type = "LIQUID"
    fs.flow_behavior = "GEOMETRY"
    fs.flow_source = "MESH"
    fs.use_initial_velocity = True
    fs.velocity_coord = (0.0, 0.9, -7.5)
    ball.hide_render = True

    with bpy.context.temp_override(active_object=dom, object=dom, selected_objects=[dom]):
        bpy.ops.fluid.bake_all()

    frames = []
    for f in range(FIRST, LAST + 1):
        scene.frame_set(f)
        deps = bpy.context.evaluated_depsgraph_get()
        ev = dom.evaluated_get(deps)
        me = bpy.data.meshes.new_from_object(ev)
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        ob = bpy.data.objects.new(f"frame_{f:02d}", me)
        scene.collection.objects.link(ob)
        if tris > TRIS:
            dec = ob.modifiers.new("dec", "DECIMATE")
            dec.ratio = TRIS / tris
            dec.use_collapse_triangulate = True
        for o in scene.objects:
            o.select_set(o == ob)
        bpy.context.view_layer.objects.active = ob
        path = os.path.join(OUT, f"frame_{f:02d}.obj")
        bpy.ops.wm.obj_export(filepath=path, export_selected_objects=True, apply_modifiers=True, export_uv=False,
                              export_materials=False, forward_axis="Y", up_axis="Z", export_normals=True)
        out_tris = min(tris, TRIS)
        zs = [v.co.z for v in me.vertices] or [0]
        rs = [math.hypot(v.co.x, v.co.y) for v in me.vertices] or [0]
        frames.append({"frame": f, "tris_raw": tris, "tris": out_tris, "height": round(max(zs), 3),
                       "radius": round(max(rs), 3), "verts": len(me.vertices)})
        print(f"frame {f}: {tris} tris raw, height {max(zs):.2f} m, radius {max(rs):.2f} m")
        scene.collection.objects.unlink(ob)
    json.dump({"res": RES, "fps": FPS, "frames": frames}, open(os.path.join(OUT, "splash.json"), "w"), indent=1)
    shutil.rmtree(CACHE, ignore_errors=True)
    print("splash: wrote", len(frames), "frames to", OUT)


main()
