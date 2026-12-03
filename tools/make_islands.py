"""Writes the starting .tscn for every island from one spec table.

Each island gets the same recipe (see docs/ISLANDS_PLAN.md):
  terrain (IslandProfile)  -  landmark + main ClimbPath (chest)  -
  two mini Pillar climbs (Golden Yarn)  -  themed MeadowDecor  -  lighthouse  -
  landing beach + cannon facing the hub  -  a friend kitten  -  signature activities

Run it, then bake the climbs (this script only writes empty ClimbPaths):
  python tools/make_islands.py [island_id ...]
  godot --headless --path . res://tools/bake_world.tscn -- res://world/islands/<id>.tscn

Re-running overwrites the scene, so bake again afterwards.
"""
import math
import sys

HUB = (0.0, 0.0)

# Look / decor kind numbers (ClimbPlatform.Look, MeadowDecor.Kind).
BEACH, MUSHROOM, CANDY, SNOW, WIZARD, SKY, FAIRY, JUNGLE = 1, 2, 3, 4, 5, 6, 7, 8
# Pillar.Kind
PALM, SEA_STACK, TOADSTOOL, CRYSTAL, LOLLIPOP, ICE, PINE, BOOKS, CLOUD, STATUE, FLOWER, BAMBOO = range(12)

ISLANDS = {
    "beach_bay": dict(
        title="Beach Bay", pos=(30, 240), R=40, stretch=(1.0, 0.88), plateau=1.6, hills=0.5, seed=31,
        grass=(0.6, 0.78, 0.38), grass2=(0.72, 0.82, 0.44), sand=(0.98, 0.88, 0.64), rock=(0.72, 0.66, 0.6),
        path=(0.96, 0.86, 0.64), seabed=(0.55, 0.82, 0.76),
        landmark=("sandcastle.gd", "Sandcastle", {}), lm_r=6.5, look=BEACH, climb_seed=5, comfort=(0.5, 0.7),
        reward="ride_turtle",
        minis=[(PALM, 7.5, 0.5, 110, 0.55, 3), (SEA_STACK, 8.0, 1.0, -125, 0.62, 4)],
        decor=dict(kind=BEACH, trees=18, bushes=40, rocks=10, flowers=100, tufts=350,
                   flowers_c=[(1.0, 0.55, 0.7), (1.0, 0.85, 0.35), (1, 1, 1)]),
        friend=("Pebble", "calico", 4, 40, 0.42),
        acts=[("WaterSlide", "slide", 35, 0.5, 0, dict(chute_color=(0.35, 0.8, 0.95), chute_color_2=(1, 1, 1), tower_color=(1, 1, 1), roof_color=(0.95, 0.35, 0.38), turn=0.6)),
              ("BeachTrampoline", "trampoline", -40, 0.45, 0, dict(frame_color=(1, 1, 1), pad_color=(0.35, 0.75, 0.95), mat_color=(0.95, 0.45, 0.4))),
              ("BeachBall", "ball", -20, 0.4, 0, {})],
    ),
    "mushroom_forest": dict(
        title="Mushroom Forest", pos=(255, 55), R=37, stretch=(1.0, 0.9), plateau=3.2, hills=1.4, seed=32,
        grass=(0.34, 0.56, 0.36), grass2=(0.42, 0.5, 0.6), sand=(0.86, 0.8, 0.66), rock=(0.5, 0.5, 0.56),
        path=(0.58, 0.46, 0.4), seabed=(0.42, 0.62, 0.6),
        landmark=("giant_toadstool.gd", "GiantToadstool", {}), lm_r=5.5, look=MUSHROOM, climb_seed=7, comfort=(0.52, 0.74),
        reward="ability_wallclimb",
        minis=[(TOADSTOOL, 8.0, 0.7, 115, 0.55, 5), (CRYSTAL, 7.0, 0.7, -120, 0.58, 6)],
        decor=dict(kind=MUSHROOM, trees=22, bushes=46, rocks=12, flowers=160, tufts=500,
                   flowers_c=[(0.6, 1.0, 0.9), (0.75, 0.6, 1.0), (1.0, 0.7, 0.85)]),
        friend=("Mint", "russian_blue", 3, -35, 0.42),
        acts=[("BounceCap1", "trampoline", 30, 0.45, 0, dict(frame_color=(0.95, 0.93, 0.86), pad_color=(0.92, 0.3, 0.35), mat_color=(0.92, 0.3, 0.35), mat_height=0.9)),
              ("BounceCap2", "trampoline", 48, 0.56, 0, dict(frame_color=(0.95, 0.93, 0.86), pad_color=(0.6, 0.45, 0.95), mat_color=(0.6, 0.45, 0.95), mat_height=1.6, radius=1.6)),
              ("VineSwings", "swings", -45, 0.5, 90, dict(frame_color=(0.45, 0.33, 0.25), seats=2, width=4.4))],
    ),
    "candy_clouds": dict(
        title="Candy Clouds", pos=(-205, 165), R=38, stretch=(1.0, 0.86), plateau=2.4, hills=0.8, seed=33,
        grass=(1.0, 0.74, 0.86), grass2=(0.78, 0.95, 0.88), sand=(1.0, 0.93, 0.8), rock=(0.82, 0.72, 0.92),
        path=(0.6, 0.38, 0.28), seabed=(0.6, 0.85, 0.9),
        landmark=("cake_tower.gd", "CakeTower", {}), lm_r=5.5, look=CANDY, climb_seed=9, comfort=(0.52, 0.74),
        reward="ability_dash",
        minis=[(LOLLIPOP, 8.0, 0.5, 115, 0.56, 7), (CLOUD, 8.0, 0.9, -120, 0.58, 8)],
        decor=dict(kind=CANDY, trees=20, bushes=50, rocks=0, flowers=140, tufts=300,
                   flowers_c=[(1.0, 0.45, 0.6), (0.55, 0.85, 1.0), (1.0, 0.95, 0.4)]),
        friend=("Choco", "bengal", 3, 25, 0.38),
        acts=[("RainbowSlide", "slide", 38, 0.5, 0, dict(chute_color=(1.0, 0.5, 0.65), chute_color_2=(1.0, 0.9, 0.4), tower_color=(0.6, 0.9, 0.75), roof_color=(1.0, 0.6, 0.8), turn=0.85, deck_height=4.6)),
              ("JellyTrampoline", "trampoline", -35, 0.45, 0, dict(frame_color=(1, 1, 1), pad_color=(0.55, 0.85, 1.0), mat_color=(1.0, 0.55, 0.75))),
              ("CandyRoundabout", "roundabout", -65, 0.55, 0, {})],
    ),
    "snowy_peaks": dict(
        title="Snowy Peaks", pos=(-235, -135), R=42, stretch=(1.0, 0.88), plateau=3.0, hills=1.8, seed=34,
        grass=(0.94, 0.97, 1.0), grass2=(0.84, 0.9, 0.98), sand=(0.9, 0.92, 0.95), rock=(0.6, 0.64, 0.72),
        path=(0.72, 0.78, 0.88), seabed=(0.5, 0.65, 0.75),
        landmark=("ice_peak.gd", "IcePeak", {}), lm_r=11.5, look=SNOW, climb_seed=11, comfort=(0.55, 0.76),
        reward="ability_glide",
        minis=[(ICE, 8.0, 0.9, 115, 0.62, 9), (PINE, 8.0, 0.5, -120, 0.62, 10)],
        decor=dict(kind=SNOW, trees=26, bushes=30, rocks=12, flowers=0, tufts=250,
                   flowers_c=[(1, 1, 1)]),
        friend=("Powder", "snowy", 3, -32, 0.47),
        acts=[("SledRun", "slide", 38, 0.56, 0, dict(chute_color=(0.75, 0.9, 1.0), chute_color_2=(1, 1, 1), tower_color=(0.62, 0.45, 0.32), roof_color=(1, 1, 1), turn=0.7)),
              ("CocoaFire", "campfire", -38, 0.5, 0, {})],
    ),
    "wizards_tower": dict(
        title="Wizard's Tower", pos=(35, -285), R=38, stretch=(1.0, 0.9), plateau=3.0, hills=1.0, seed=35,
        grass=(0.38, 0.58, 0.42), grass2=(0.48, 0.52, 0.7), sand=(0.88, 0.84, 0.74), rock=(0.56, 0.54, 0.64),
        path=(0.62, 0.6, 0.68), seabed=(0.42, 0.55, 0.65),
        landmark=("wizard_tower.gd", "WizardTower", {}), lm_r=5.0, look=WIZARD, climb_seed=13, comfort=(0.55, 0.78),
        reward="outfit_wizard",
        minis=[(BOOKS, 7.5, 0.9, 115, 0.56, 11), (CRYSTAL, 8.0, 0.7, -120, 0.58, 12)],
        decor=dict(kind=WIZARD, trees=20, bushes=40, rocks=10, flowers=140, tufts=420,
                   flowers_c=[(0.75, 0.55, 1.0), (0.5, 0.85, 1.0), (1.0, 0.85, 0.4)]),
        friend=("Merlin", "midnight", 3, 22, 0.32),
        acts=[("PortalA", "portal", 35, 0.48, 0, {}), ("PortalB", "portal", 175, 0.62, 0, {})],
    ),
    "fairy_ballet": dict(
        title="Fairy Ballet Isle", pos=(210, 215), R=36, stretch=(1.0, 0.9), plateau=2.4, hills=0.7, seed=36,
        grass=(0.98, 0.8, 0.9), grass2=(0.84, 0.82, 1.0), sand=(1.0, 0.94, 0.9), rock=(0.85, 0.78, 0.88),
        path=(1.0, 0.92, 0.82), seabed=(0.65, 0.8, 0.92),
        landmark=("music_box_tower.gd", "MusicBoxTower", {}), lm_r=5.5, look=FAIRY, climb_seed=15, comfort=(0.52, 0.72),
        reward="ability_flutter",
        minis=[(FLOWER, 7.5, 0.5, 115, 0.55, 13), (CRYSTAL, 7.0, 0.7, -120, 0.57, 14)],
        decor=dict(kind=FAIRY, trees=18, bushes=46, rocks=6, flowers=260, tufts=380,
                   flowers_c=[(1.0, 0.6, 0.8), (0.85, 0.7, 1.0), (1, 1, 1), (1.0, 0.9, 0.5)]),
        friend=("Prima", "super_fluffy", 3, 0, 0.0),
        acts=[("DanceStage", "stage", 32, 0.45, 0, {}),
              ("Carousel", "roundabout", -38, 0.48, 0, {}),
              ("FairySwings", "swings", -72, 0.55, 90, dict(frame_color=(1.0, 0.8, 0.9), seats=2, width=4.4))],
    ),
    "jungle_forest": dict(
        title="Jungle Forest", pos=(-150, -290), R=40, stretch=(1.0, 0.88), plateau=3.0, hills=1.4, seed=37,
        grass=(0.28, 0.55, 0.28), grass2=(0.38, 0.62, 0.3), sand=(0.92, 0.84, 0.62), rock=(0.55, 0.55, 0.48),
        path=(0.55, 0.42, 0.3), seabed=(0.4, 0.62, 0.55),
        landmark=("jungle_temple.gd", "JungleTemple", {}), lm_r=6.8, look=JUNGLE, climb_seed=17, comfort=(0.55, 0.76),
        reward="ability_vine",
        minis=[(BAMBOO, 8.0, 0.8, 115, 0.57, 15), (PALM, 8.0, 0.5, -125, 0.6, 16)],
        decor=dict(kind=JUNGLE, trees=34, bushes=60, rocks=10, flowers=160, tufts=500,
                   flowers_c=[(1.0, 0.4, 0.5), (1.0, 0.7, 0.2), (0.9, 0.5, 1.0)]),
        friend=("Mango", "ginger_tabby", 3, -30, 0.4),
        acts=[("ZipLine", "zipline", 30, 0.0, 0, {}),
              ("JungleSwings", "swings", -45, 0.52, 90, dict(frame_color=(0.42, 0.32, 0.22), seats=3, width=6.0, bar_height=4.2)),
              ("FlowerBounce", "trampoline", -75, 0.55, 0, dict(frame_color=(0.35, 0.6, 0.3), pad_color=(1.0, 0.85, 0.35), mat_color=(0.9, 0.3, 0.25)))],
    ),
    "sky_castle": dict(
        title="Sky Castle", pos=(195, -205), R=30, stretch=(1.0, 0.9), plateau=2.0, hills=0.6, seed=38, lift=70.0,
        grass=(0.62, 0.82, 0.45), grass2=(0.85, 0.85, 0.55), sand=(0.98, 0.95, 0.85), rock=(0.8, 0.8, 0.86),
        path=(0.98, 0.92, 0.7), seabed=(0.7, 0.7, 0.75), sea_depth=-6.0,
        landmark=("sky_keep.gd", "SkyKeep", {}), lm_r=5.5, look=SKY, climb_seed=19, comfort=(0.6, 0.84),
        reward="outfit_crown",
        minis=[(CLOUD, 7.0, 0.9, 115, 0.55, 17), (STATUE, 8.0, 0.9, -120, 0.55, 18)],
        decor=dict(kind=SKY, trees=12, bushes=30, rocks=4, flowers=160, tufts=260,
                   flowers_c=[(1.0, 0.85, 0.35), (1, 1, 1), (0.75, 0.85, 1.0)]),
        friend=("Aurum", "galaxy_kitty", 3, 15, 0.4),
        acts=[("CloudBounce", "trampoline", 35, 0.45, 0, dict(frame_color=(1.0, 0.85, 0.35), pad_color=(1, 1, 1), mat_color=(0.85, 0.9, 1.0))),
              ("RainbowSlide", "slide", -40, 0.48, 0, dict(chute_color=(1.0, 0.85, 0.35), chute_color_2=(0.7, 0.8, 1.0), tower_color=(1, 1, 1), roof_color=(1.0, 0.82, 0.35), turn=0.5))],
    ),
}

# Friend kittens' outfits (OutfitCatalog ids).
OUTFITS = {'Pebble': ['sunglasses_coal', 'sun_hat_bubblegum'], 'Mint': ['flower_crown_lavender'], 'Choco': ['party_hat_bubblegum', 'bow_tie_sky'], 'Powder': ['beanie_cherry', 'scarf_cherry'], 'Merlin': ['wizard_hat_lavender', 'round_glasses_golden'], 'Prima': ['tiara_silver', 'tutu_bubblegum'], 'Mango': ['bandana_leafy', 'lei_sunny'], 'Aurum': ['crown_golden', 'cape_golden']}

SCRIPTS = {
    "island": "res://world/islands/island.gd", "terrain": "res://world/island/island_terrain.gd",
    "profile": "res://world/island/island_profile.gd", "climb": "res://world/climb/climb_path.gd",
    "pillar": "res://world/landmarks/pillar.gd", "decor": "res://world/props/meadow_decor.gd",
    "lighthouse": "res://world/props/lighthouse.gd", "cannon": "res://world/rides/cannon.gd",
    "npc": "res://world/npc/npc_kitten.gd", "slide": "res://world/activities/slide.gd",
    "trampoline": "res://world/activities/trampoline.gd", "roundabout": "res://world/activities/roundabout.gd",
    "swings": "res://world/activities/swing_set.gd", "ball": "res://world/activities/kick_ball.gd",
    "campfire": "res://world/props/campfire.gd", "portal": "res://world/activities/magic_portal.gd",
    "stage": "res://world/activities/dance_stage.gd", "floating": "res://world/props/floating_base.gd",
    "crowd": "res://world/npc/kitten_crowd.gd",
}
TYPES = {"slide": "Node3D", "trampoline": "StaticBody3D", "roundabout": "AnimatableBody3D", "swings": "Node3D",
         "ball": "RigidBody3D", "campfire": "Node3D", "portal": "Area3D", "stage": "Area3D", "zipline": "Node3D"}


def v3(x, y, z):
    return "Vector3(%s, %s, %s)" % (f(x), f(y), f(z))


def f(x):
    s = ("%.3f" % x).rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def col(c):
    return "Color(%s, %s, %s, 1)" % tuple(f(x) for x in c)


def xform_s(x, y, z, sz):
    """Identity basis squashed along z (oval islands)."""
    return "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, %s, %s, %s, %s)" % (f(sz), f(x), f(y), f(z))


def xform(x, y, z, yaw=0.0):
    c, s = math.cos(yaw), math.sin(yaw)
    # Godot stores basis rows: Ry(yaw) = [[c,0,s],[0,1,0],[-s,0,c]].
    return "Transform3D(%s, 0, %s, 0, 1, 0, %s, 0, %s, %s, %s, %s)" % (f(c), f(s), f(-s), f(c), f(x), f(y), f(z))


def polar(ang_deg, dist, st):
    a = math.radians(ang_deg)
    return (math.cos(a) * dist * st[0], math.sin(a) * dist * st[1])


def make(iid, spec):
    R = spec["R"]
    st = spec["stretch"]
    lift = spec.get("lift", 0.0)
    plateau = spec["plateau"]
    top_y = lift + plateau
    px, pz = spec["pos"]
    dx, dz = HUB[0] - px, HUB[1] - pz
    dl = math.hypot(dx, dz)
    d_ang = math.degrees(math.atan2(dz / dl, dx / dl))
    ext = []
    ids = {}

    def res(path, kind="Script"):
        if path not in ids:
            ids[path] = "%d_%s" % (len(ids) + 1, path.split("/")[-1].split(".")[0][:6])
            ext.append('[ext_resource type="%s" path="%s" id="%s"]' % (kind, path, ids[path]))
        return 'ExtResource("%s")' % ids[path]

    nodes = []
    flat = [(0.0, 0.0, spec["lm_r"] + 3.0, 0.0)]
    keep = [(0.0, 0.0, spec["lm_r"] + 4.0)]

    # Landing beach facing the hub, cannon beside it, lighthouse along the coast.
    lx, lz = polar(d_ang, R * 0.84, st)
    land_yaw = math.atan2(-lx, -lz)
    cx, cz = polar(d_ang + 9, R * 0.8, st)
    hx, hz = polar(d_ang + 48, R * 0.9, st)
    keep += [(lx, lz, 3.0), (cx, cz, 2.5), (hx, hz, 3.0)]

    root = ['[node name="%s" type="Node3D"]' % "".join(w.capitalize() for w in iid.split("_")),
            "script = " + res(SCRIPTS["island"]),
            'island_id = "%s"' % iid, 'title = "%s"' % spec["title"], 'reward_flag = "%s"' % spec["reward"],
            "radius = %s" % f(R)]
    if lift:
        root += ["floating = true", "ground_y = %s" % f(lift)]
    nodes.append("\n".join(root))

    nodes.append('[node name="Terrain" type="Node3D" parent="."]\ntransform = %s\nscript = %s\nprofile = SubResource("Profile")' % (xform(0, lift, 0), res(SCRIPTS["terrain"])))
    if lift:
        nodes.append('[node name="FloatingBase" type="Node3D" parent="."]\ntransform = %s\nscript = %s\nradius = %s' % (xform_s(0, lift - 2.5, 0, st[1]), res(SCRIPTS["floating"]), f(R * 1.05)))

    lm_script, lm_name, lm_props = spec["landmark"]
    lm = ['[node name="Landmark" type="Node3D" parent="."]', "transform = " + xform(0, top_y, 0), "script = " + res("res://world/landmarks/" + lm_script)]
    for k, v in lm_props.items():
        lm.append("%s = %s" % (k, v))
    nodes.append("\n".join(lm))
    comfort = spec["comfort"]
    nodes.append("\n".join(['[node name="ClimbPath" type="Node3D" parent="Landmark"]', "script = " + res(SCRIPTS["climb"]),
                            "seed = %d" % spec["climb_seed"], 'metrics = ' + res("res://world/kitten_moves.tres", "Resource"),
                            "start_angle = %s" % f(d_ang), "comfort_start = %s" % f(comfort[0]), "comfort_end = %s" % f(comfort[1]),
                            'chest_flag = "%s_chest"' % iid, "look = %d" % spec["look"]]))

    for i, (kind, h, th, rel, dist, seed) in enumerate(spec["minis"]):
        mx, mz = polar(d_ang + rel, R * dist, st)
        flat.append((mx, mz, 4.5, 0.0))
        keep.append((mx, mz, 4.0))
        name = "Mini%s" % "AB"[i]
        nodes.append("\n".join(['[node name="%s" type="Node3D" parent="."]' % name, "transform = " + xform(mx, top_y, mz),
                                "script = " + res(SCRIPTS["pillar"]), "kind = %d" % kind, "height = %s" % f(h), "thickness = %s" % f(th),
                                "climb_top = %s" % f(h)]))
        out_ang = math.degrees(math.atan2(-mz, -mx))
        nodes.append("\n".join(['[node name="ClimbPath" type="Node3D" parent="%s"]' % name, "script = " + res(SCRIPTS["climb"]),
                                "seed = %d" % seed, 'metrics = ' + res("res://world/kitten_moves.tres", "Resource"),
                                "start_angle = %s" % f(out_ang), "comfort_start = 0.5", "comfort_end = 0.62",
                                "checkpoint_every = 99", "side_yarn = 0", "look = %d" % spec["look"], "reward = 1"]))

    for name, kind, rel, dist, yaw_deg, props in spec["acts"]:
        if kind == "zipline":
            # From the landmark's second tier out towards the beach.
            a = d_ang + rel
            sx, sz = polar(a, 4.25, (1, 1))
            ex, ez = polar(a, R * 0.78, st)
            pts = [(sx, top_y + 7.0 + 2.2, sz), ((sx + ex) * 0.5, top_y + 5.0, (sz + ez) * 0.5), (ex, top_y + 1.9, ez)]
            keep.append((ex, ez, 2.5))
            nodes.append("\n".join(['[node name="%s" type="Node3D" parent="."]' % name, "script = " + res(SCRIPTS["slide"]),
                                    "tower = false", "zipline = true",
                                    "points = PackedVector3Array(%s)" % ", ".join("%s, %s, %s" % (f(p[0]), f(p[1]), f(p[2])) for p in pts),
                                    "tower_color = " + col((0.45, 0.33, 0.24)), "roof_color = " + col((0.95, 0.6, 0.25))]))
            continue
        ax, az = polar(d_ang + rel, R * dist, st)
        flat.append((ax, az, 5.5 if kind in ("slide", "swings") else 4.0, 0.0))
        keep.append((ax, az, 5.0 if kind in ("slide", "swings") else 3.0))
        yaw = math.atan2(-ax, -az) + math.radians(yaw_deg) if kind in ("slide", "swings", "portal", "stage") else 0.0
        y = top_y + (0.6 if kind == "ball" else 0.0)
        n = ['[node name="%s" type="%s" parent="."]' % (name, TYPES[kind]), "transform = " + xform(ax, y, az, yaw), "script = " + res(SCRIPTS[kind])]
        for k, v in props.items():
            n.append("%s = %s" % (k, col(v) if isinstance(v, tuple) else (f(v) if isinstance(v, float) else v)))
        if kind == "portal":
            other = "PortalB" if name == "PortalA" else "PortalA"
            n[0] = n[0].replace("]", ' node_paths=PackedStringArray("partner")]')
            n.append('partner = NodePath("../%s")' % other)
        nodes.append("\n".join(n))

    # The friend kitten.
    fname, breed, pose, rel, dist = spec["friend"]
    if dist == 0.0:
        # On top of the landmark (Prima dances on the music box).
        fx, fy, fz = 0.0, top_y + 19.2, 0.0
        mode = 4
    else:
        fx, fz = polar(d_ang + rel, R * dist, st)
        fy = top_y
        mode = 0
    nodes.append("\n".join(['[node name="%s" type="Node3D" parent="."]' % fname, "transform = " + xform(fx, fy, fz, math.atan2(lx - fx, lz - fz)),
                            "script = " + res(SCRIPTS["npc"]), "breed = " + res("res://kittens/breeds/%s.tres" % breed, "Resource"),
                            'display_name = "%s"' % fname, "outfit = PackedStringArray(%s)" % ", ".join('"%s"' % i for i in OUTFITS.get(fname, [])), "mode = %d" % mode, "pose = %d" % pose, "metadata/snap = %s" % ("false" if dist == 0.0 else "true")]))

    # A crowd of random roaming kittens (new ones every visit).
    crowd_avoid = [(0.0, 0.0, spec["lm_r"] + 1.5)] + [polar(d_ang + m[3], R * m[4], st) + (2.5,) for m in spec["minis"]]
    nodes.append("\n".join(['[node name="KittenCrowd" type="Node3D" parent="."]', "transform = " + xform(0, lift, 0),
                            "script = " + res(SCRIPTS["crowd"]), "count = 5", "radius = %s" % f(R * 0.78),
                            "avoid = Array[Vector3]([%s])" % ", ".join(v3(*a) for a in crowd_avoid), "min_height = 0.6"]))

    nodes.append('[node name="Lighthouse" type="Node3D" parent="."]\ntransform = %s\nscript = %s\nmetadata/snap = true' % (xform(hx, top_y, hz), res(SCRIPTS["lighthouse"])))
    nodes.append('[node name="Landing" type="Marker3D" parent="."]\ntransform = %s' % xform(lx, top_y, lz, land_yaw))
    nodes.append('[node name="Cannon" type="Area3D" parent="."]\ntransform = %s\nscript = %s\nmetadata/snap = true' % (xform(cx, top_y, cz, math.atan2(cx, cz)), res(SCRIPTS["cannon"])))

    dec = spec["decor"]
    nodes.append("\n".join(['[node name="Decor" type="Node3D" parent="." node_paths=PackedStringArray("terrain")]', "transform = " + xform(0, lift, 0),
                            "script = " + res(SCRIPTS["decor"]), 'terrain = NodePath("../Terrain")', "kind = %d" % dec["kind"],
                            "seed = %d" % (spec["seed"] + 100), "trees = %d" % dec["trees"], "bushes = %d" % dec["bushes"],
                            "rocks = %d" % dec["rocks"], "flowers = %d" % dec["flowers"], "tufts = %d" % dec["tufts"],
                            "keep_out = Array[Vector3]([%s])" % ", ".join(v3(*k) for k in keep),
                            "flower_colors = Array[Color]([%s])" % ", ".join(col(c) for c in dec["flowers_c"])]))

    # Profile, with a dirt path from the landing to the landmark.
    px1, pz1 = lx * 0.95, lz * 0.95
    ex, ez = polar(d_ang, spec["lm_r"] + 2.0, (1, 1))
    prof = ['[sub_resource type="Resource" id="Profile"]', "script = " + res(SCRIPTS["profile"]),
            "radius = %s" % f(R), "stretch = Vector2(%s, %s)" % (f(st[0]), f(st[1])),
            "plateau_height = %s" % f(plateau), "hill_height = %s" % f(spec["hills"]), "seed = %d" % spec["seed"],
            "sea_depth = %s" % f(spec.get("sea_depth", -7.0)),
            "grass_color = " + col(spec["grass"]), "grass_color_2 = " + col(spec["grass2"]), "sand_color = " + col(spec["sand"]),
            "rock_color = " + col(spec["rock"]), "path_color = " + col(spec["path"]), "seabed_color = " + col(spec["seabed"]),
            "flat_zones = Array[Vector4]([%s])" % ", ".join("Vector4(%s, %s, %s, %s)" % tuple(f(x) for x in z) for z in flat),
            "paths = Array[PackedVector2Array]([PackedVector2Array(%s, %s, %s, %s, %s, %s)])" % (f(px1), f(pz1), f((px1 + ex) * 0.5), f((pz1 + ez) * 0.5), f(ex), f(ez))]
    out = "[gd_scene format=3]\n\n" + "\n".join(ext) + "\n\n" + "\n".join(prof) + "\n\n" + "\n\n".join(nodes) + "\n"
    path = "world/islands/%s.tscn" % iid
    open(path, "w", encoding="utf-8").write(out)
    print("wrote", path)


if __name__ == "__main__":
    which = sys.argv[1:] or list(ISLANDS)
    for iid in which:
        make(iid, ISLANDS[iid])
