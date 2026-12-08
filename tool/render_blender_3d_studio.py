"""
Kıssadan Öğren v2.0 — Blender 5.3 Headless 3D Studio Render Script
Generates 9 studio-lit transparent RGBA renders (4 Tasbih Beads, 4 Quran Progress Stages, 1 Qibla Bezel Dial)
using Cycles CPU + OpenImageDenoise, ready for WebP conversion.
"""
import math
import os
import bpy
from mathutils import Vector

OUT_DIR = r"D:\important\kissadan_ogren\tool\_tmp_blender_3d"
os.makedirs(OUT_DIR, exist_ok=True)


def set_input(node, name, value):
    if name in node.inputs:
        node.inputs[name].default_value = value


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 28
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.02
    scene.cycles.use_denoising = True
    if hasattr(scene.cycles, "denoiser"):
        try:
            scene.cycles.denoiser = "OPENIMAGEDENOISE"
        except Exception:
            pass
    scene.cycles.max_bounces = 6
    scene.cycles.diffuse_bounces = 3
    scene.cycles.glossy_bounces = 3
    scene.cycles.transmission_bounces = 2
    scene.cycles.transparent_max_bounces = 4

    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.render.image_settings.compression = 15

    # Clean balanced color management
    try:
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Medium High Contrast"
    except Exception:
        scene.view_settings.view_transform = "Standard"
    scene.view_settings.exposure = 0.15

    # Subtle neutral studio world ambient
    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    bg = nt.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.14, 0.16, 0.17, 1.0)
        bg.inputs[1].default_value = 0.45

    return scene


def add_area_light(name, location, target, energy, size, color=(1.0, 1.0, 1.0)):
    light_data = bpy.data.lights.new(name=name, type="AREA")
    light_data.energy = energy
    light_data.size = size
    light_data.color = color
    light_obj = bpy.data.objects.new(name=name, object_data=light_data)
    bpy.context.collection.objects.link(light_obj)
    light_obj.location = Vector(location)
    direction = Vector(target) - light_obj.location
    light_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    return light_obj


def add_camera(location, target, lens=55.0, ortho=False, ortho_scale=2.5):
    cam_data = bpy.data.cameras.new("StudioCam")
    if ortho:
        cam_data.type = "ORTHO"
        cam_data.ortho_scale = ortho_scale
    else:
        cam_data.type = "PERSP"
        cam_data.lens = lens
    cam_obj = bpy.data.objects.new("StudioCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = Vector(location)
    direction = Vector(target) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam_obj
    return cam_obj


def setup_studio_lights(target=(0, 0, 0), scale=1.0):
    t = Vector(target)
    add_area_light(
        "KeyLight",
        t + Vector((-2.4 * scale, -2.6 * scale, 3.0 * scale)),
        t,
        energy=135 * (scale ** 2),
        size=2.2 * scale,
        color=(1.0, 0.97, 0.92),
    )
    add_area_light(
        "FillLight",
        t + Vector((2.8 * scale, -1.8 * scale, 1.6 * scale)),
        t,
        energy=55 * (scale ** 2),
        size=2.8 * scale,
        color=(0.86, 0.95, 0.97),
    )
    add_area_light(
        "RimLight",
        t + Vector((0.6 * scale, 3.0 * scale, 2.2 * scale)),
        t,
        energy=95 * (scale ** 2),
        size=1.8 * scale,
        color=(0.95, 0.98, 1.0),
    )


def make_metal_mat(name, base_color, roughness=0.28, metallic=0.92):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    set_input(bsdf, "Base Color", (*base_color, 1.0))
    set_input(bsdf, "Metallic", metallic)
    set_input(bsdf, "Roughness", roughness)
    set_input(bsdf, "Coat Weight", 0.15)
    return mat


def make_bead_material(style_key):
    mat = bpy.data.materials.new(f"BeadMat_{style_key}")
    mat.use_nodes = True
    nt = mat.node_tree
    nodes = nt.nodes
    links = nt.links
    bsdf = nodes.get("Principled BSDF")

    tex_coord = nodes.new("ShaderNodeTexCoord")
    mapping = nodes.new("ShaderNodeMapping")
    noise = nodes.new("ShaderNodeTexNoise")
    ramp = nodes.new("ShaderNodeValToRGB")
    bump = nodes.new("ShaderNodeBump")

    links.new(tex_coord.outputs["Object"], mapping.inputs["Vector"])

    if style_key == "jade":
        # Adaçayı Yeşimi: luminous sage-jade with soft veining & subsurface warmth
        noise.inputs["Scale"].default_value = 4.2
        noise.inputs["Detail"].default_value = 6.0
        noise.inputs["Roughness"].default_value = 0.58
        noise.inputs["Distortion"].default_value = 0.65
        ramp.color_ramp.elements[0].position = 0.28
        ramp.color_ramp.elements[0].color = (0.045, 0.165, 0.145, 1.0)
        ramp.color_ramp.elements[1].position = 0.74
        ramp.color_ramp.elements[1].color = (0.21, 0.48, 0.42, 1.0)
        set_input(bsdf, "Roughness", 0.14)
        set_input(bsdf, "Coat Weight", 0.75)
        set_input(bsdf, "Coat Roughness", 0.06)
        set_input(bsdf, "Subsurface Weight", 0.25)
        set_input(bsdf, "Subsurface Scale", 0.15)
        bump.inputs["Strength"].default_value = 0.025
    elif style_key == "sapphire":
        # Gece Mavisi: deep slate-sapphire mineral
        noise.inputs["Scale"].default_value = 6.0
        noise.inputs["Detail"].default_value = 7.0
        noise.inputs["Distortion"].default_value = 0.4
        ramp.color_ramp.elements[0].position = 0.25
        ramp.color_ramp.elements[0].color = (0.032, 0.088, 0.165, 1.0)
        ramp.color_ramp.elements[1].position = 0.78
        ramp.color_ramp.elements[1].color = (0.145, 0.295, 0.445, 1.0)
        set_input(bsdf, "Roughness", 0.12)
        set_input(bsdf, "Coat Weight", 0.85)
        set_input(bsdf, "Coat Roughness", 0.05)
        set_input(bsdf, "Subsurface Weight", 0.10)
        bump.inputs["Strength"].default_value = 0.02
    elif style_key == "oltu":
        # Oltu Siyahı: hand-turned obsidian satin-gloss jet stone
        noise.inputs["Scale"].default_value = 9.0
        noise.inputs["Detail"].default_value = 5.0
        ramp.color_ramp.elements[0].position = 0.2
        ramp.color_ramp.elements[0].color = (0.015, 0.022, 0.028, 1.0)
        ramp.color_ramp.elements[1].position = 0.82
        ramp.color_ramp.elements[1].color = (0.075, 0.105, 0.122, 1.0)
        set_input(bsdf, "Roughness", 0.16)
        set_input(bsdf, "Coat Weight", 0.90)
        set_input(bsdf, "Coat Roughness", 0.07)
        bump.inputs["Strength"].default_value = 0.015
    else:
        # Doğal Sedir / Kuka: carved natural walnut-cedar wood grain
        mapping.inputs["Scale"].default_value = (1.0, 1.0, 5.5)
        noise.inputs["Scale"].default_value = 5.5
        noise.inputs["Detail"].default_value = 8.0
        noise.inputs["Distortion"].default_value = 1.45
        ramp.color_ramp.elements[0].position = 0.26
        ramp.color_ramp.elements[0].color = (0.082, 0.042, 0.022, 1.0)
        ramp.color_ramp.elements[1].position = 0.72
        ramp.color_ramp.elements[1].color = (0.285, 0.172, 0.095, 1.0)
        set_input(bsdf, "Roughness", 0.30)
        set_input(bsdf, "Coat Weight", 0.40)
        set_input(bsdf, "Coat Roughness", 0.16)
        bump.inputs["Strength"].default_value = 0.06

    links.new(mapping.outputs["Vector"], noise.inputs["Vector"])
    links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    links.new(noise.outputs["Fac"], bump.inputs["Height"])
    links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def render_tasbih_bead(filename, style_key, collar_color):
    scene = clear_scene()
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512
    setup_studio_lights(target=(0, 0, 0), scale=1.0)

    # Slight 3/4 view so top metal collar catches specular rim
    add_camera(location=(0.0, -3.15, 0.55), target=(0, 0, 0), lens=58.0)

    # Slightly oblate artisan 'beyzi' bead body
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, radius=1.0, location=(0, 0, 0))
    bead = bpy.context.active_object
    bead.scale = (1.0, 1.0, 0.90)
    bpy.ops.object.shade_smooth()
    bead.data.materials.append(make_bead_material(style_key))

    # Top & bottom brushed artisan collars (imame/bore detail)
    collar_mat = make_metal_mat(f"Collar_{style_key}", collar_color, roughness=0.24, metallic=0.88)
    for z_sign in (1.0, -1.0):
        bpy.ops.mesh.primitive_torus_add(
            major_radius=0.22,
            minor_radius=0.055,
            major_segments=48,
            minor_segments=20,
            location=(0, 0, z_sign * 0.87),
        )
        ring = bpy.context.active_object
        bpy.ops.object.shade_smooth()
        ring.data.materials.append(collar_mat)

        # Recessed bore center cap
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=32,
            radius=0.14,
            depth=0.04,
            location=(0, 0, z_sign * 0.89),
        )
        bore = bpy.context.active_object
        bore.data.materials.append(make_metal_mat("BoreDark", (0.04, 0.05, 0.055), roughness=0.65, metallic=0.2))

    # Subtle equatorial hairline lathe groove for tactile realism
    bpy.ops.mesh.primitive_torus_add(
        major_radius=0.992,
        minor_radius=0.012,
        major_segments=64,
        minor_segments=12,
        location=(0, 0, 0),
    )
    band = bpy.context.active_object
    bpy.ops.object.shade_smooth()
    band.data.materials.append(collar_mat)

    scene.render.filepath = os.path.join(OUT_DIR, filename)
    bpy.ops.render.render(write_still=True)


def make_leather_mat():
    mat = bpy.data.materials.new("MushafLeather")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    noise = nt.nodes.new("ShaderNodeTexNoise")
    bump = nt.nodes.new("ShaderNodeBump")
    noise.inputs["Scale"].default_value = 42.0
    noise.inputs["Detail"].default_value = 8.0
    bump.inputs["Strength"].default_value = 0.05
    set_input(bsdf, "Base Color", (0.042, 0.145, 0.148, 1.0))  # Çini Petrolü / Adaçayı Teal
    set_input(bsdf, "Roughness", 0.44)
    set_input(bsdf, "Coat Weight", 0.18)
    set_input(bsdf, "Coat Roughness", 0.35)
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def make_paper_mat(glow=0.0):
    mat = bpy.data.materials.new("MushafPaper")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    set_input(bsdf, "Base Color", (0.86, 0.80, 0.69, 1.0))  # Warm Aharlı Kâğıt
    set_input(bsdf, "Roughness", 0.72)
    set_input(bsdf, "Subsurface Weight", 0.06)
    if glow > 0.0:
        set_input(bsdf, "Emission Color", (0.98, 0.91, 0.76, 1.0))
        set_input(bsdf, "Emission Strength", glow)
    return mat


def make_wood_mat():
    mat = bpy.data.materials.new("RahleWalnut")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    noise = nt.nodes.new("ShaderNodeTexNoise")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    bump = nt.nodes.new("ShaderNodeBump")
    noise.inputs["Scale"].default_value = 10.0
    noise.inputs["Distortion"].default_value = 1.2
    ramp.color_ramp.elements[0].position = 0.25
    ramp.color_ramp.elements[0].color = (0.075, 0.042, 0.024, 1.0)
    ramp.color_ramp.elements[1].position = 0.78
    ramp.color_ramp.elements[1].color = (0.21, 0.125, 0.072, 1.0)
    set_input(bsdf, "Roughness", 0.36)
    set_input(bsdf, "Coat Weight", 0.25)
    bump.inputs["Strength"].default_value = 0.045
    nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(noise.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    return mat


def add_box(name, size, location=(0, 0, 0), rotation=(0, 0, 0), mat=None, bevel=0.02):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location, rotation=rotation)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 3
    bpy.ops.object.shade_smooth()
    if mat:
        obj.data.materials.append(mat)
    return obj


def add_shamsa_emblem(parent_loc, parent_rot, brass_mat, scale=1.0):
    # Clean raised 8-point Seljuk star medallion (no z-fighting: slight Z separation)
    for idx, angle in enumerate((0.0, math.pi / 4.0)):
        loc = Vector(parent_loc) + Vector((0.0, 0.0, idx * 0.0025))
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=parent_rot)
        star = bpy.context.active_object
        star.scale = (0.34 * scale, 0.34 * scale, 0.022)
        bpy.ops.object.transform_apply(scale=True)
        star.rotation_euler.rotate_axis("Z", angle)
        mod = star.modifiers.new("Bevel", "BEVEL")
        mod.width = 0.006
        mod.segments = 2
        star.data.materials.append(brass_mat)
    # Center boss disc for crisp solid reflection
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=32,
        radius=0.11 * scale,
        depth=0.028,
        location=Vector(parent_loc) + Vector((0.0, 0.0, 0.005)),
        rotation=parent_rot,
    )
    boss = bpy.context.active_object
    bpy.ops.object.shade_smooth()
    boss.data.materials.append(brass_mat)


def add_rahle(wood_mat, brass_mat):
    # Classic interlocking X-stand Rahle
    plank_left = add_box(
        "RahleLeft",
        (1.65, 1.05, 0.075),
        location=(0.0, 0.0, 0.0),
        rotation=(0.0, math.radians(-30), 0.0),
        mat=wood_mat,
        bevel=0.016,
    )
    plank_right = add_box(
        "RahleRight",
        (1.65, 1.05, 0.075),
        location=(0.0, 0.0, 0.0),
        rotation=(0.0, math.radians(30), 0.0),
        mat=wood_mat,
        bevel=0.016,
    )
    # Subtle brass hinge rod
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=24,
        radius=0.032,
        depth=1.10,
        location=(0.0, 0.0, 0.0),
        rotation=(math.radians(90), 0.0, 0.0),
    )
    rod = bpy.context.active_object
    bpy.ops.object.shade_smooth()
    rod.data.materials.append(brass_mat)
    return plank_left, plank_right


def render_quran_stage(stage_num, filename):
    scene = clear_scene()
    scene.render.resolution_x = 512
    scene.render.resolution_y = 512

    leather = make_leather_mat()
    brass = make_metal_mat("MatteBrass", (0.58, 0.45, 0.26), roughness=0.30, metallic=0.86)
    sage_accent = make_metal_mat("SageInlay", (0.24, 0.48, 0.43), roughness=0.35, metallic=0.30)
    wood = make_wood_mat()
    paper = make_paper_mat(glow=0.08 if stage_num == 4 else 0.0)

    if stage_num == 1:
        # Stage 1: Closed deluxe Mushaf angled 3/4
        setup_studio_lights(target=(0, 0, 0.05), scale=1.1)
        add_camera(location=(1.85, -2.55, 2.05), target=(0.0, 0.0, 0.05), lens=50.0)

        # Cream page block
        add_box("Pages", (1.22, 1.68, 0.24), location=(0.03, 0.0, 0.0), mat=paper, bevel=0.012)
        # Bottom & top leather covers
        add_box("BackCover", (1.32, 1.78, 0.055), location=(0.0, 0.0, -0.145), mat=leather, bevel=0.014)
        add_box("FrontCover", (1.32, 1.78, 0.055), location=(0.0, 0.0, 0.145), mat=leather, bevel=0.014)
        # Rounded spine
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=32, radius=0.175, depth=1.78, location=(-0.64, 0.0, 0.0), rotation=(math.radians(90), 0, 0)
        )
        spine = bpy.context.active_object
        bpy.ops.object.shade_smooth()
        spine.data.materials.append(leather)
        # Raised spine ribs
        for y_pos in (-0.52, 0.0, 0.52):
            bpy.ops.mesh.primitive_torus_add(
                major_radius=0.18, minor_radius=0.014, major_segments=32, minor_segments=12,
                location=(-0.64, y_pos, 0.0), rotation=(math.radians(90), 0, 0)
            )
            rib = bpy.context.active_object
            bpy.ops.object.shade_smooth()
            rib.data.materials.append(brass)
        # Border frame & central Seljuk shamsa cleanly seated on front cover
        add_box("FrameOuter", (1.06, 1.50, 0.014), location=(0.04, 0.0, 0.174), mat=brass, bevel=0.003)
        add_box("FrameInner", (0.98, 1.42, 0.014), location=(0.04, 0.0, 0.178), mat=leather, bevel=0.003)
        add_shamsa_emblem((0.04, 0.0, 0.194), (0, 0, 0), brass, scale=0.95)
        # Subtle silk ribbon bookmark
        add_box("Ribbon", (0.09, 0.24, 0.015), location=(0.12, -0.96, -0.02), rotation=(0, 0, math.radians(-10)), mat=sage_accent, bevel=0.003)

    elif stage_num == 2:
        # Stage 2: Gently ajar Mushaf showing cream parchment pages
        setup_studio_lights(target=(0, 0, 0.12), scale=1.15)
        add_camera(location=(2.05, -2.50, 1.75), target=(0.0, 0.0, 0.12), lens=50.0)

        add_box("BackCover", (1.32, 1.76, 0.055), location=(0.0, 0.0, -0.14), mat=leather, bevel=0.014)
        add_box("PageBlockLow", (1.22, 1.66, 0.18), location=(0.03, 0.0, -0.02), mat=paper, bevel=0.012)
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=32, radius=0.175, depth=1.76, location=(-0.64, 0.0, 0.0), rotation=(math.radians(90), 0, 0)
        )
        spine = bpy.context.active_object
        bpy.ops.object.shade_smooth()
        spine.data.materials.append(leather)

        # Slightly fanned upper parchment leaves
        for idx, ang_deg in enumerate((8.0, 16.0, 23.0)):
            rad = math.radians(-ang_deg)
            pivot = Vector((-0.58, 0.0, 0.07 + idx * 0.012))
            offset = Vector((0.60 * math.cos(rad), 0.0, -0.60 * math.sin(rad)))
            add_box(
                f"Leaf_{idx}",
                (1.18, 1.62, 0.018),
                location=pivot + offset,
                rotation=(0.0, rad, 0.0),
                mat=paper,
                bevel=0.004,
            )

        # Ajar front leather cover pivoted at spine (~30°)
        rad = math.radians(-31.0)
        pivot = Vector((-0.62, 0.0, 0.13))
        offset = Vector((0.64 * math.cos(rad), 0.0, -0.64 * math.sin(rad)))
        add_box("FrontCoverAjar", (1.32, 1.76, 0.055), location=pivot + offset, rotation=(0.0, rad, 0.0), mat=leather, bevel=0.014)
        emblem_offset = Vector((0.66 * math.cos(rad) + 0.03 * math.sin(rad), 0.0, -0.66 * math.sin(rad) + 0.03 * math.cos(rad)))
        add_shamsa_emblem(pivot + emblem_offset, (0.0, rad, 0.0), brass, scale=0.92)

    elif stage_num == 3:
        # Stage 3: Half-open Mushaf resting on sculpted walnut Rahle
        setup_studio_lights(target=(0, 0, 0.35), scale=1.25)
        add_camera(location=(0.75, -3.45, 2.05), target=(0.0, 0.0, 0.30), lens=50.0)

        add_rahle(wood, brass)
        # Open book covers resting in the V of the Rahle (32° V)
        for sign, side in ((-1.0, "L"), (1.0, "R")):
            ang = math.radians(sign * -32.0)
            cx = sign * 0.62 * math.cos(math.radians(32))
            cz = 0.20 + 0.62 * math.sin(math.radians(32))
            add_box(f"Cover_{side}", (1.18, 1.48, 0.05), location=(cx, 0.0, cz), rotation=(0.0, ang, 0.0), mat=leather, bevel=0.012)
            # Thick cream page halves
            px = sign * 0.56 * math.cos(math.radians(32))
            pz = 0.28 + 0.56 * math.sin(math.radians(32))
            add_box(f"Pages_{side}", (1.08, 1.38, 0.11), location=(px, 0.0, pz), rotation=(0.0, ang, 0.0), mat=paper, bevel=0.016)
            # Subtle decorative border lines on top page
            lx = sign * 0.54 * math.cos(math.radians(32))
            lz = 0.345 + 0.54 * math.sin(math.radians(32))
            add_box(f"PageFrame_{side}", (0.78, 1.06, 0.008), location=(lx, 0.0, lz), rotation=(0.0, ang, 0.0), mat=brass, bevel=0.002)
            add_box(f"PageInner_{side}", (0.72, 1.00, 0.010), location=(lx, 0.0, lz + 0.002), rotation=(0.0, ang, 0.0), mat=paper, bevel=0.002)

    else:
        # Stage 4: Fully open illuminated Mushaf on Rahle with gentle radiant halo
        setup_studio_lights(target=(0, 0, 0.35), scale=1.3)
        add_camera(location=(0.55, -3.55, 2.25), target=(0.0, 0.0, 0.32), lens=50.0)

        add_rahle(wood, brass)
        # Wide open covers (22° gentle arch)
        for sign, side in ((-1.0, "L"), (1.0, "R")):
            ang = math.radians(sign * -21.0)
            cx = sign * 0.68 * math.cos(math.radians(21))
            cz = 0.24 + 0.68 * math.sin(math.radians(21))
            add_box(f"Cover_{side}", (1.28, 1.56, 0.055), location=(cx, 0.0, cz), rotation=(0.0, ang, 0.0), mat=leather, bevel=0.014)
            px = sign * 0.63 * math.cos(math.radians(21))
            pz = 0.32 + 0.63 * math.sin(math.radians(21))
            add_box(f"Pages_{side}", (1.18, 1.44, 0.12), location=(px, 0.0, pz), rotation=(0.0, ang, 0.0), mat=paper, bevel=0.022)
            # Subtle arched upper page for organic open-book curvature
            ax = sign * 0.58 * math.cos(math.radians(14))
            az = 0.39 + 0.58 * math.sin(math.radians(14))
            add_box(f"ArchLeaf_{side}", (1.10, 1.40, 0.024), location=(ax, 0.0, az), rotation=(0.0, math.radians(sign * -14.0), 0.0), mat=paper, bevel=0.008)
            # Ornamental bronze page frames
            add_box(f"Frame_{side}", (0.86, 1.12, 0.009), location=(ax, 0.0, az + 0.015), rotation=(0.0, math.radians(sign * -14.0), 0.0), mat=brass, bevel=0.002)
            add_box(f"Inner_{side}", (0.78, 1.04, 0.011), location=(ax, 0.0, az + 0.016), rotation=(0.0, math.radians(sign * -14.0), 0.0), mat=paper, bevel=0.002)

        # Ornamental bronze double-border & subtle teal calligraphy line bands on open pages
        for sign, side in ((-1.0, "L"), (1.0, "R")):
            ax = sign * 0.58 * math.cos(math.radians(14))
            az = 0.39 + 0.58 * math.sin(math.radians(14))
            rot_y = math.radians(sign * -14.0)
            for row_i in range(-3, 4):
                y_line = row_i * 0.135
                line_w = 0.62 if row_i != -3 else 0.42
                add_box(
                    f"ScriptLine_{side}_{row_i}",
                    (line_w, 0.022, 0.004),
                    location=(ax, y_line, az + 0.025),
                    rotation=(0.0, rot_y, 0.0),
                    mat=sage_accent,
                    bevel=0.001,
                )

        # Warm upward fill bounce light from the open Mushaf pages
        add_area_light("MushafGlow", (0.0, 0.0, 0.68), (0.0, 0.0, 0.15), energy=52, size=1.1, color=(1.0, 0.94, 0.80))

    scene.render.filepath = os.path.join(OUT_DIR, filename)
    bpy.ops.render.render(write_still=True)


def render_qibla_dial(filename):
    scene = clear_scene()
    scene.render.resolution_x = 768
    scene.render.resolution_y = 768
    scene.cycles.samples = 32

    # Top-down orthographic studio render — transparent center & outer corners, NO needle
    add_camera(location=(0.0, 0.0, 4.5), target=(0.0, 0.0, 0.0), ortho=True, ortho_scale=2.26)
    add_area_light("TopKey", (-1.8, 1.6, 3.8), (0, 0, 0), energy=190, size=2.4, color=(1.0, 0.98, 0.95))
    add_area_light("TopFill", (2.0, -1.8, 3.2), (0, 0, 0), energy=85, size=2.8, color=(0.86, 0.96, 0.96))

    bezel_mat = make_metal_mat("DialBezelSage", (0.14, 0.30, 0.29), roughness=0.26, metallic=0.82)
    pewter_mat = make_metal_mat("DialPewter", (0.64, 0.72, 0.70), roughness=0.22, metallic=0.92)
    brass_mat = make_metal_mat("DialAccentBrass", (0.62, 0.50, 0.32), roughness=0.24, metallic=0.90)

    # Outer sculpted bezel ring
    bpy.ops.mesh.primitive_torus_add(
        major_radius=1.00, minor_radius=0.058, major_segments=128, minor_segments=32, location=(0, 0, 0)
    )
    outer = bpy.context.active_object
    outer.scale = (1.0, 1.0, 0.55)
    bpy.ops.object.shade_smooth()
    outer.data.materials.append(bezel_mat)

    # Fine outer metallic trim
    bpy.ops.mesh.primitive_torus_add(
        major_radius=1.052, minor_radius=0.012, major_segments=128, minor_segments=16, location=(0, 0, 0.015)
    )
    trim_out = bpy.context.active_object
    bpy.ops.object.shade_smooth()
    trim_out.data.materials.append(pewter_mat)

    # Inner hairline ring leaving center completely transparent
    bpy.ops.mesh.primitive_torus_add(
        major_radius=0.84, minor_radius=0.014, major_segments=128, minor_segments=16, location=(0, 0, 0.01)
    )
    inner = bpy.context.active_object
    bpy.ops.object.shade_smooth()
    inner.data.materials.append(pewter_mat)

    # 72 precision degree ticks around the ring (every 5°)
    for deg in range(0, 360, 5):
        rad = math.radians(deg)
        is_cardinal = deg % 90 == 0
        is_major = deg % 30 == 0
        is_mid = deg % 10 == 0

        length = 0.088 if is_cardinal else (0.068 if is_major else (0.048 if is_mid else 0.032))
        width = 0.022 if is_cardinal else (0.014 if is_major else 0.008)
        r_mid = 0.918
        x = math.sin(rad) * r_mid
        y = math.cos(rad) * r_mid

        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(x, y, 0.024), rotation=(0.0, 0.0, -rad))
        tick = bpy.context.active_object
        tick.scale = (width, length, 0.016)
        bpy.ops.object.transform_apply(scale=True)
        tick.data.materials.append(brass_mat if is_cardinal else pewter_mat)

    # North 12-o'clock sculpted directional diamond crown
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 1.005, 0.038), rotation=(0.0, 0.0, math.radians(45)))
    crown = bpy.context.active_object
    crown.scale = (0.072, 0.072, 0.024)
    bpy.ops.object.transform_apply(scale=True)
    mod = crown.modifiers.new("Bevel", "BEVEL")
    mod.width = 0.006
    mod.segments = 2
    crown.data.materials.append(brass_mat)

    scene.render.filepath = os.path.join(OUT_DIR, filename)
    bpy.ops.render.render(write_still=True)


def main():
    print("[BLENDER 3D STUDIO] Starting 9 studio-lit Cycles renders...")
    render_tasbih_bead("tasbih_bead_1.png", "jade", (0.64, 0.72, 0.70))
    render_tasbih_bead("tasbih_bead_2.png", "sapphire", (0.62, 0.68, 0.76))
    render_tasbih_bead("tasbih_bead_3.png", "oltu", (0.45, 0.50, 0.54))
    render_tasbih_bead("tasbih_bead_4.png", "cedar", (0.62, 0.46, 0.30))

    for stage in range(1, 5):
        render_quran_stage(stage, f"quran_level_{stage}.png")

    render_qibla_dial("qibla_dial.png")
    print("[BLENDER 3D STUDIO] All 9 PNG renders complete!")


if __name__ == "__main__":
    main()
