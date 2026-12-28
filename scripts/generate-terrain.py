#!/usr/bin/env python3
"""Large-scale, eroded landscapes for the twelve regions, shared by every client.

Each region gets a heightfield in two rings around its Nexus clearing:
- inner: 1025 x 1025 samples over 2560 m (2.5 m spacing). This covers the explorable area
  (radius 1000 m) and its natural boundary (mountain rims, open sea or a lava sea).
- outer: 257 x 257 samples over 10240 m (40 m spacing), for the horizon.
- masks: two 513 x 513 maps over the inner span (5 m spacing):
  - flow: where rain water runs (gullies, streams, river beds),
  - sediment: where eroded material settled (fans, valley floors).

How the landform is built:
- Domain-warped fBm with ridged mountain ranges.
- Region features: lakes and rivers, glacial valleys, volcanoes with craters, archipelagos, marsh pools,
  dunes and mesas, plateaus cut by canyons, geometric terraces, crater fields.
- Simulated rain-droplet erosion in two passes (valleys on 5 m, then gullies on 2.5 m), then a talus pass.
- The Nexus clearing (camp, anchors, portal) keeps the former hand-tuned terrain inside 45 m and blends
  into the landscape by 150 m. Erosion leaves the clearing alone.

Output:
- unreal/Content/Data/terrain.json: metadata, water, peaks.
- unreal/Content/Data/terrain/<region>.bin.gz, gzip of these byte planes in order:
  1. inner high bytes, 2. inner low bytes, 3. outer high bytes, 4. outer low bytes, 5. flow u8, 6. sediment u8.
  Rows run along +Z and columns along +X. height = min + v / 65535 * (max - min).

python3 scripts/generate-terrain.py [--only auralis,frostspire] [--preview DIR]
"""
import argparse
import gzip
import json
import time
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / 'unreal/Content/Data'
INNER_N, INNER_SPAN = 1025, 2560.0
OUTER_N, OUTER_SPAN = 257, 10240.0
MASK_N = 513
RADIUS = 1000.0
HUB_IN, HUB_OUT = 45.0, 150.0
REGIONS = ['auralis', 'frostspire', 'emberforge', 'tideglass', 'verdant', 'umbral', 'sunscar', 'celestial',
           'hyper-dimension', 'quantum-realms', 'devil-haze-sky', 'endworld',
           # Realms and planets (realms.json), reached through the star gate.
           'unterwelt', 'ueberwelt', 'himmel', 'hoelle', 'daemonenwelt', 'fantasia', 'selene', 'xeno-prime',
           'borealis', 'ferrum', 'thalassa', 'vespera']
BIOMES = [0, 1, 2, 3, 0, 5, 4, 6, 7, 8, 9, 10, 5, 6, 6, 9, 2, 0, 10, 3, 1, 2, 3, 4]

# ---------------------------------------------------------------- noise

GRADIENTS = np.array([[1, 0], [-1, 0], [0, 1], [0, -1], [.7071, .7071], [-.7071, .7071], [.7071, -.7071], [-.7071, -.7071]])


def _perm(seed):
    p = np.random.default_rng(seed).permutation(256)
    return np.concatenate([p, p]).astype(np.int64)


PERMS = {}


def perlin(x, z, seed):
    if seed not in PERMS: PERMS[seed] = _perm(seed)
    perm = PERMS[seed]
    xi = np.floor(x).astype(np.int64)
    zi = np.floor(z).astype(np.int64)
    xf = x - xi
    zf = z - zi
    xi &= 255
    zi &= 255
    u = xf * xf * xf * (xf * (xf * 6 - 15) + 10)
    v = zf * zf * zf * (zf * (zf * 6 - 15) + 10)

    def g(h, dx, dz):
        grad = GRADIENTS[h & 7]
        return grad[..., 0] * dx + grad[..., 1] * dz
    aa = perm[perm[xi] + zi]
    ab = perm[perm[xi] + zi + 1]
    ba = perm[perm[xi + 1] + zi]
    bb = perm[perm[xi + 1] + zi + 1]
    x1 = g(aa, xf, zf) * (1 - u) + g(ba, xf - 1, zf) * u
    x2 = g(ab, xf, zf - 1) * (1 - u) + g(bb, xf - 1, zf - 1) * u
    return (x1 * (1 - v) + x2 * v) * 1.414


def fbm(x, z, wavelength, octaves, seed, gain=.5):
    """Fractal noise, roughly -1..1 (most values within +-0.6)."""
    total = np.zeros_like(x)
    amp, norm, freq = 1.0, 0.0, 1.0 / wavelength
    for o in range(octaves):
        total += perlin(x * freq + o * 17.3, z * freq - o * 9.1, seed + o) * amp
        norm += amp
        amp *= gain
        freq *= 2.0
    return total / norm


def ridged(x, z, wavelength, octaves, seed):
    """Ridged multifractal, 0..1: sharp crests, smooth valleys."""
    total = np.zeros_like(x)
    weight = np.ones_like(x)
    amp, norm, freq = .5, 0.0, 1.0 / wavelength
    for o in range(octaves):
        n = 1.0 - np.abs(perlin(x * freq + o * 31.7, z * freq + o * 7.3, seed + 100 + o))
        n = n * n * weight
        weight = np.clip(n * 2.0, 0, 1)
        total += n * amp
        norm += amp
        amp *= .5
        freq *= 2.0
    return total / norm


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def channel(x, z, wavelength, width, seed):
    """1 along the zero-crossings of a noise field: meandering river and canyon courses."""
    return 1.0 - smoothstep(0, width, np.abs(fbm(x, z, wavelength, 4, seed)))


def terrace(h, step, sharp):
    k = h / step
    base = np.floor(k)
    return (base + smoothstep(1 - sharp, 1, k - base)) * step


def warp(X, Z, amount, wavelength, seed):
    return (X + fbm(X, Z, wavelength, 3, seed + 900) * amount, Z + fbm(X, Z, wavelength, 3, seed + 901) * amount)


def cone(X, Z, cx, cz, radius, height, power=1.6):
    d = np.sqrt((X - cx) ** 2 + (Z - cz) ** 2)
    return height * np.clip(1 - d / radius, 0, 1) ** power, d


# ---------------------------------------------------------------- the Nexus clearing (former terrain)

def _hash(x, y):
    return np.mod(np.sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0)


def _value(x, y):
    ix = np.floor(x)
    iy = np.floor(y)
    fx = x - ix
    fy = y - iy
    u = fx * fx * (3 - 2 * fx)
    v = fy * fy * (3 - 2 * fy)
    a = _hash(ix, iy) * (1 - u) + _hash(ix + 1, iy) * u
    b = _hash(ix, iy + 1) * (1 - u) + _hash(ix + 1, iy + 1) * u
    return a * (1 - v) + b * v


def hub(biome, x, y):
    """world_rules.gd height() without its outer walls; lava regions sit 1 m higher above the lava."""
    r = np.sqrt(x * x + y * y)
    n = _value(x * .055 + 17, y * .055 + 9)
    f = _value(x * .22, y * .22) * .17
    if biome == 1: return .6 + n * 3 + f
    if biome == 2: return 1.1 + n * 1.4 - np.exp(-((x - 38) / 8) ** 2) * 4 + f
    if biome == 3: return 1.6 + n * .65 + np.sin(x * .11 + y * .08) * .35 + f
    if biome == 4: return 1.5 + np.sin(x * .065 + np.sin(y * .038)) * 1.5 + np.sin(x * .16 + y * .025) * .42 + n * 1.6 + f
    if biome == 5: return -.27 + n * .78 + f * .3
    if biome == 6: return 1.5 + n * 1.4 + f
    if biome == 7: return 1.3 + n * .8 + np.sin(x * .14) * np.cos(y * .14) * .45
    if biome == 8: return 1 + n * .65 + np.sin(r * .19) * .3
    if biome == 9: return 1.3 + n * 1.7 + f
    if biome == 10: return 1.8 + n * .5 + np.sin(r * .12) * .2
    return .3 + n * 2 + f


# ---------------------------------------------------------------- region landforms

def land(region, X, Z, s):
    """The landform before erosion. Distances use a warped radius so rims and ranges are not circles."""
    R = np.sqrt(X * X + Z * Z)
    Rw = R + fbm(X, Z, 700, 3, s + 50) * 190 * smoothstep(150, 500, R)
    calm = smoothstep(120, 480, Rw)
    far = smoothstep(220, 680, Rw)
    rim_at = smoothstep(900, 1240, Rw)
    if region == 'auralis':
        x, z = warp(X, Z, 190, 900, s)
        hills = fbm(x, z, 380, 5, s + 1) * 22 + fbm(x, z, 110, 3, s + 2) * 2.5
        mask = smoothstep(-.02, .3, fbm(x, z, 1900, 2, s + 3) - Z / 2400)
        ranges = ridged(x, z, 900, 6, s + 4) ** 1.35 * 300 * mask * far
        lakes = smoothstep(.2, .45, fbm(x, z, 1300, 3, s + 5)) * 14 * calm
        h = 1.3 + hills * (.25 + .75 * calm) + ranges - lakes
        return h + rim_at * (230 + 180 * ridged(x, z, 520, 4, s + 7))
    if region == 'verdant':
        x, z = warp(X, Z, 240, 700, s)
        hills = fbm(x, z, 300, 6, s + 1) * 42 * calm + fbm(x, z, 90, 3, s + 2) * 3
        mask = smoothstep(-.1, .3, fbm(x, z, 1900, 2, s + 3))
        ridges = ridged(x, z, 650, 5, s + 4) ** 1.2 * 190 * mask * far
        lake, _ = cone(X, Z, -560, 340, 300, 1.0, 1.2)
        return 1.2 + hills + ridges - lake * 34 + rim_at * (210 + 150 * ridged(x, z, 480, 4, s + 6))
    if region == 'frostspire':
        x, z = warp(X, Z, 260, 1100, s)
        mask = smoothstep(-.2, .25, fbm(x, z, 2200, 2, s + 1))
        peaks = ridged(x, z, 760, 6, s + 2) ** 1.5 * 760 * mask * far
        hills = fbm(x, z, 360, 5, s + 3) * 32 * calm + fbm(x, z, 100, 3, s + 4) * 3
        h = 2.2 + hills + peaks
        tarns = smoothstep(.3, .5, fbm(x, z, 520, 3, s + 7)) * 16 * calm
        return h - tarns + rim_at * (300 + 200 * ridged(x, z, 600, 5, s + 8))
    if region == 'emberforge':
        x, z = warp(X, Z, 200, 800, s)
        plains = fbm(x, z, 320, 5, s + 1) * 10 * calm + fbm(x, z, 70, 3, s + 2) * 1.6
        mask = smoothstep(0, .35, fbm(x, z, 2000, 2, s + 3))
        ranges = ridged(x, z, 700, 5, s + 4) ** 1.4 * 200 * mask * far
        h = 2.0 + plains + ranges
        for cx, cz, radius, height, crater in [(560, -380, 430, 400, 95), (-660, 520, 340, 270, 70), (180, 780, 270, 190, 55)]:
            c, d = cone(X + fbm(X, Z, 240, 3, s + 5) * 40, Z, cx, cz, radius, height, 1.7)
            ribs = 1 + .12 * ridged(x, z, 90, 3, s + 6)
            bowl = np.clip(1 - d / crater, 0, 1) ** .7 * height * .38
            h = np.maximum(h, c * ribs - bowl)
        basins = smoothstep(.25, .45, fbm(x, z, 1500, 3, s + 7)) * 16 * calm
        return h - basins + rim_at * (280 + 200 * ridged(x, z, 500, 4, s + 9))
    if region == 'tideglass':
        x, z = warp(X, Z, 160, 600, s)
        isl = fbm(x, z, 620, 6, s + 1) + .55 * np.exp(-(R / 330) ** 2) - .06
        h = np.where(isl > 0, isl * 52 + ridged(x, z, 260, 4, s + 2) * 34 * np.clip(isl * 4, 0, 1), isl * 40)
        sandbanks = smoothstep(-.06, 0, isl) * (1 - smoothstep(0, .05, isl))
        h = h + (-.35 - h) * sandbanks * .7
        h = np.maximum(h, -26)
        h = 1.8 + (h - 1.8) * calm
        return h - smoothstep(940, 1200, Rw) * 45
    if region == 'umbral':
        x, z = warp(X, Z, 120, 500, s)
        h = -.25 + fbm(x, z, 85, 4, s + 1) * 1.7 + fbm(x, z, 520, 3, s + 2) * 1.4 * calm
        mask = smoothstep(.1, .45, fbm(x, z, 1400, 3, s + 3))
        h = h + ridged(x, z, 480, 4, s + 4) * 42 * mask * far
        return h + rim_at * (140 + 110 * ridged(x, z, 420, 4, s + 6))
    if region == 'sunscar':
        x, z = warp(X, Z, 140, 700, s)
        field = smoothstep(-.15, .2, fbm(x, z, 1600, 2, s + 1))
        crest = 1 - np.abs(np.sin(x / 41.0 + fbm(x, z, 420, 3, s + 2) * 3.2 + z / 230.0))
        dunes = crest ** 2.2 * 15 * field * calm + fbm(x, z, 160, 3, s + 3) * 3 * calm
        mesas = smoothstep(.16, .21, fbm(x, z, 780, 4, s + 4)) * (62 + fbm(x, z, 200, 3, s + 5) * 6) * far
        h = 1.5 + dunes + np.maximum(mesas, terrace(mesas, 21, .2) * .98) + fbm(x, z, 500, 4, s + 6) * 7 * calm
        return h + rim_at * (230 + 120 * fbm(x, z, 300, 4, s + 8))
    if region == 'celestial':
        x, z = warp(X, Z, 220, 900, s)
        rise = fbm(x, z, 950, 5, s + 1) * 160 * calm + 1.5
        h = np.where(rise > 1.5, terrace(rise, 24, .14), rise)
        h = h + fbm(x, z, 60, 3, s + 3) * 1.2
        return h + rim_at * (300 + 150 * ridged(x, z, 520, 4, s + 4))
    if region == 'hyper-dimension':
        x, z = warp(X, Z, 120, 600, s)
        lift = fbm(x, z, 650, 4, s + 1) * 110 * calm + ridged(x, z, 420, 4, s + 2) ** 3 * 160 * far
        return terrace(1.3 + lift + rim_at * 320, 9, .06)
    if region == 'quantum-realms':
        x, z = warp(X, Z, 90, 500, s)
        rings = (np.sin(R / 36.0 + fbm(x, z, 500, 2, s + 1) * 2) * .5 + .5) * 6 * calm
        lift = fbm(x, z, 560, 4, s + 2) * 70 * calm
        return 1.0 + terrace(lift + rings, 6, .1) + rim_at * (260 + 120 * ridged(x, z, 500, 3, s + 3))
    if region == 'devil-haze-sky':
        x, z = warp(X, Z, 200, 520, s)
        isl = fbm(x, z, 540, 6, s + 1) + .6 * np.exp(-(R / 300) ** 2) - .04
        crags = ridged(x, z, 300, 5, s + 2) ** 1.5 * 120 * np.clip(isl * 3, 0, 1)
        h = np.where(isl > 0, isl * 45 + crags, isl * 30) + 1.5
        h = 2.0 + (h - 2.0) * calm
        return h - smoothstep(940, 1200, Rw) * 30
    if region == 'endworld':
        x, z = warp(X, Z, 160, 700, s)
        h = 1.8 + fbm(x, z, 260, 5, s + 1) * 10 * calm
        rng = np.random.default_rng(s + 2)
        for k in range(14):
            a = rng.uniform(0, 2 * np.pi)
            dist = rng.uniform(260, 950)
            r = rng.uniform(50, 210)
            d = np.sqrt((X - np.cos(a) * dist) ** 2 + (Z - np.sin(a) * dist) ** 2)
            depth = r * .22
            h = h - depth * np.clip(1 - (d / r) ** 2, 0, 1) + depth * .55 * np.exp(-((d - r) / (r * .22)) ** 2)
        spires = ridged(x, z, 380, 5, s + 3) ** 5 * 230 * smoothstep(0, .3, fbm(x, z, 1200, 2, s + 4)) * far
        return h + spires + rim_at * (330 + 200 * ridged(x, z, 480, 4, s + 5))
    if region == 'unterwelt':
        # Caverns opened to the dark: winding chasms, a black lake, stalagmite forests, walls of rock.
        x, z = warp(X, Z, 170, 600, s)
        floor = fbm(x, z, 260, 5, s + 1) * 9 * calm + fbm(x, z, 60, 3, s + 2) * 1.5
        mites = ridged(x, z, 140, 4, s + 3) ** 6 * 70 * smoothstep(.05, .35, fbm(x, z, 900, 2, s + 4)) * far
        towers = ridged(x, z, 520, 5, s + 5) ** 4 * 260 * smoothstep(.2, .5, fbm(x, z, 1500, 2, s + 6)) * far
        lake, _ = cone(X, Z, 420, -380, 380, 1.0, 1.1)
        h = 1.0 + floor + mites + towers - lake * 22 * calm
        return h + rim_at * (420 + 220 * ridged(x, z, 380, 5, s + 7))
    if region == 'ueberwelt':
        # The upper world: grassy plateaus separated by deep cloud chasms, with high sky crags.
        x, z = warp(X, Z, 220, 650, s)
        isl = fbm(x, z, 700, 5, s + 1) + .7 * np.exp(-(R / 340) ** 2) + .05
        plateau = terrace(np.maximum(isl, 0) * 140, 18, .25) + fbm(x, z, 90, 3, s + 2) * 2.0
        crags = ridged(x, z, 420, 5, s + 3) ** 2.2 * 180 * np.clip(isl * 2.5, 0, 1) * far
        h = np.where(isl > 0, 2.0 + plateau + crags, isl * 260 - 30)
        h = 1.5 + (h - 1.5) * smoothstep(60, 260, Rw)
        return h + rim_at * (260 + 160 * ridged(x, z, 520, 4, s + 4))
    if region == 'himmel':
        # Heaven: soft cloud hills, broad terraces of light and a ring of luminous peaks.
        x, z = warp(X, Z, 260, 900, s)
        swell = fbm(x, z, 520, 4, s + 1) * 26 * calm + fbm(x, z, 120, 3, s + 2) * 2.0
        stairs = terrace(np.maximum(fbm(x, z, 1100, 3, s + 3), 0) * 180 * far, 30, .1)
        peaks = ridged(x, z, 700, 5, s + 4) ** 2.6 * 260 * smoothstep(.15, .45, fbm(x, z, 1800, 2, s + 5)) * far
        return 1.6 + swell + stairs + peaks + rim_at * (380 + 160 * ridged(x, z, 600, 4, s + 6))
    if region == 'hoelle':
        # Hell: a lava sea broken by obsidian islands, spires and three burning craters.
        x, z = warp(X, Z, 180, 520, s)
        isl = fbm(x, z, 560, 6, s + 1) + .65 * np.exp(-(R / 320) ** 2) - .02
        spires = ridged(x, z, 180, 4, s + 2) ** 5 * 110 * np.clip(isl * 3, 0, 1) * far
        h = np.where(isl > 0, isl * 40 + spires, isl * 24) + 1.6
        for cx, cz, radius, height, crater in [(-520, -420, 360, 320, 80), (600, 300, 300, 240, 70), (-150, 760, 240, 180, 55)]:
            c, d = cone(X + fbm(X, Z, 200, 3, s + 3) * 30, Z, cx, cz, radius, height, 1.8)
            h = np.maximum(h, c - np.clip(1 - d / crater, 0, 1) ** .7 * height * .4)
        h = 2.0 + (h - 2.0) * calm
        return h - smoothstep(940, 1200, Rw) * 28
    if region == 'daemonenwelt':
        # The demon realm: corrupted plains ribbed with bone ridges, pits of fire and needle spires.
        x, z = warp(X, Z, 150, 600, s)
        plains = fbm(x, z, 300, 5, s + 1) * 12 * calm + fbm(x, z, 70, 3, s + 2) * 1.8
        ribs = (1 - np.abs(np.sin(x / 34.0 + fbm(x, z, 500, 2, s + 3) * 4))) ** 6 * 16 * smoothstep(.1, .4, fbm(x, z, 1100, 2, s + 4)) * far
        needles = ridged(x, z, 260, 5, s + 5) ** 7 * 240 * far
        pits = smoothstep(.28, .48, fbm(x, z, 900, 3, s + 6)) * 18 * calm
        return 2.0 + plains + ribs + needles - pits + rim_at * (300 + 220 * ridged(x, z, 420, 5, s + 7))
    if region == 'fantasia':
        # The fantasy world: rolling meadows, round flat-topped knolls, a lake and a winding river.
        x, z = warp(X, Z, 200, 700, s)
        hills = fbm(x, z, 340, 5, s + 1) * 24 * calm + fbm(x, z, 100, 3, s + 2) * 2.0
        knolls = smoothstep(.18, .26, fbm(x, z, 420, 3, s + 3)) * (34 + fbm(x, z, 160, 2, s + 4) * 8) * far
        ranges = ridged(x, z, 800, 5, s + 5) ** 1.6 * 220 * smoothstep(0, .3, fbm(x, z, 2000, 2, s + 6) + Z / 2600) * far
        lake, _ = cone(X, Z, 380, 420, 300, 1.0, 1.2)
        return 1.3 + hills + knolls + ranges - lake * 18 * calm + rim_at * (240 + 160 * ridged(x, z, 480, 4, s + 7))
    if region == 'selene':
        # The moon: a smooth regolith plain pocked by craters of every size, and crater-rim mountains.
        x, z = warp(X, Z, 120, 900, s)
        h = 1.8 + fbm(x, z, 380, 4, s + 1) * 6 * calm
        rng = np.random.default_rng(s + 2)
        for k in range(46):
            a = rng.uniform(0, 2 * np.pi)
            dist = rng.uniform(180, 1250)
            r = rng.uniform(25, 260) if k > 5 else rng.uniform(220, 420)
            d = np.sqrt((X - np.cos(a) * dist) ** 2 + (Z - np.sin(a) * dist) ** 2)
            depth = r * .2
            h = h - depth * np.clip(1 - (d / r) ** 2, 0, 1) + depth * .6 * np.exp(-((d - r) / (r * .2)) ** 2)
        return h + rim_at * (260 + 140 * ridged(x, z, 600, 4, s + 3))
    if region == 'xeno-prime':
        # An alien archipelago: jungle islands in a warm sea with towering spore pillars.
        x, z = warp(X, Z, 170, 640, s)
        isl = fbm(x, z, 600, 6, s + 1) + .6 * np.exp(-(R / 320) ** 2) - .03
        h = np.where(isl > 0, isl * 58 + ridged(x, z, 280, 4, s + 2) * 30 * np.clip(isl * 4, 0, 1), isl * 36)
        pillars = (ridged(x, z, 190, 3, s + 3) ** 9 * 150) * np.clip(isl * 5, 0, 1) * far
        h = np.maximum(h + pillars, -24)
        h = 1.8 + (h - 1.8) * calm
        return h - smoothstep(940, 1200, Rw) * 40
    if region == 'borealis':
        # Parallel ice ridges scoured by a broad glacier. The central corridor
        # and a second pass between the ice walls keep the basin traversable.
        x, z = warp(X, Z, 135, 780, s)
        moraine = np.abs(x * .82 + z * .39 + 95 * np.sin(z / 246))
        walls = smoothstep(110, 475, moraine) * (1 - smoothstep(520, 800, moraine))
        seracs = ridged(x * 1.8, z * .65, 305, 5, s + 1)
        h = fbm(x, z, 280, 5, s + 2) * 11 + walls * (64 + seracs * 136)
        return 2.0 + calm * h + rim_at * (185 + 225 * ridged(x, z, 560, 5, s + 3))
    if region == 'ferrum':
        # Basalt terraces and two nested calderas split by a lava channel.
        x, z = warp(X, Z, 120, 650, s)
        lava = terrace(fbm(x, z, 480, 5, s + 1) * 28 + 9, 7.5, .52)
        for cx, cz, r, h in [(-480, -440, 470, 190), (580, 280, 325, 128)]:
            _, d = cone(x, z, cx, cz, r, 1)
            lava += h * np.clip(1 - np.abs(d / r - .34) / .66, 0, 1) ** 1.6
            lava -= h * np.clip(1 - d / (.28 * r), 0, 1)
        return 2.0 + lava * calm + far * ridged(x, z, 240, 4, s + 2) * 13 + rim_at * (65 + 180 * ridged(x, z, 450, 4, s + 3))
    if region == 'thalassa':
        # An eroded ring atoll, with sheltered shallows between the landing
        # island and the outer reef. Breaks in the rim open onto a deep ocean.
        x, z = warp(X, Z, 135, 550, s)
        reef = np.exp(-((np.hypot(x, z) - 590) / 135) ** 2)
        swells = fbm(x, z, 340, 5, s + 1)
        bank = 13 * np.exp(-(Rw / 240) ** 2)
        h = bank + reef * (19 + swells * 43) + swells * 9 - 6
        h += reef * ridged(x, z, 160, 4, s + 2) ** 5 * 78
        return 1.4 + (h - 1.4) * smoothstep(110, 270, R) - 28 * rim_at
    if region == 'vespera':
        # Windblown copper dunes, broken table mountains and a winding canyon.
        x, z = warp(X, Z, 140, 755, s)
        sand = 3.8 * np.sin(x / 21 + z / 48) + fbm(x, z, 160, 4, s + 1) * 9
        plateau = smoothstep(.02, .22, fbm(x, z, 590, 4, s + 2))
        mesas = terrace(plateau * (92 + 35 * fbm(x, z, 320, 3, s + 3)), 15, .41)
        gorge = np.exp(-((z - np.sin(x / 260) * 180 + 260) / 53) ** 2)
        return 1.8 + calm * (sand + mesas * (1 - gorge) - gorge * 37) + rim_at * plateau * 135
    raise ValueError(region)


def carve(region, X, Z, s, H):
    """Rivers, gorges, canyons and lava flows, cut after erosion so sediment does not fill them."""
    R = np.sqrt(X * X + Z * Z)
    calm = smoothstep(130, 480, R) * (1 - smoothstep(880, 1000, R))
    x, z = warp(X, Z, 190, 900, s)
    # (wavelength, bed width, valley width, bed level, profile power); widths are in noise units:
    # 0.01 at a 2300 m wavelength is a bed of about 25 m.
    cuts = {'auralis': [(2300, .012, .06, -6.5, 1.0)], 'verdant': [(1800, .014, .05, -6.0, .6)],
            'frostspire': [(1900, .012, .07, -8.0, 1.0)], 'emberforge': [(1500, .01, .03, -1.2, 1.0)],
            'umbral': [(1200, .012, .03, -2.6, 1.0)], 'sunscar': [(1700, .01, .04, -2.0, 1.0)],
            'celestial': [(1500, .03, .05, -95.0, 1.6)],
            'unterwelt': [(1300, .014, .04, -3.5, 1.0)], 'fantasia': [(1900, .012, .05, -4.0, .8)],
            'daemonenwelt': [(1400, .01, .03, -1.0, 1.0)], 'himmel': [(1700, .02, .04, -60.0, 1.6)],
            'borealis': [(1450, .011, .035, -9.0, .85)], 'ferrum': [(1900, .015, .034, -2.5, 1.0)]}
    for wavelength, width, valley, floor, power in cuts.get(region, []):
        wide = channel(x, z, wavelength, valley, s + 6) * calm
        H = H + (np.minimum(H, floor + 7.0) - H) * smoothstep(0, 1, wide) * .75
        bed = channel(x, z, wavelength, width, s + 6) * calm
        H = H + (floor - H) * bed ** power * .95
    return H


SETTINGS = {  # erosion strength (coarse, fine), talus, water level and kind
    'auralis': (1.0, .8, True, -4.0, 'water'), 'verdant': (1.1, .9, True, -3.0, 'water'),
    'frostspire': (1.2, .8, True, -6.0, 'water'), 'emberforge': (.6, .5, True, .65, 'lava'),
    'tideglass': (.8, .6, True, -.7, 'water'), 'umbral': (.3, .3, True, -.7, 'water'),
    'sunscar': (.2, .15, True, None, 'none'), 'celestial': (.5, .35, False, None, 'none'),
    'hyper-dimension': (.1, .05, False, None, 'none'), 'quantum-realms': (.1, .05, False, None, 'none'),
    'devil-haze-sky': (.6, .5, True, .65, 'lava'), 'endworld': (.5, .4, True, None, 'none'),
    'unterwelt': (.7, .5, True, -2.0, 'water'), 'ueberwelt': (.4, .3, False, None, 'none'), 'himmel': (.3, .2, False, None, 'none'),
    'hoelle': (.6, .5, True, .65, 'lava'), 'daemonenwelt': (.6, .5, True, .65, 'lava'), 'fantasia': (1.0, .8, True, -3.0, 'water'),
    'selene': (.2, .15, False, None, 'none'), 'xeno-prime': (.8, .6, True, -.7, 'water'),
    'borealis': (.7, .55, True, -6.0, 'water'), 'ferrum': (.45, .35, True, .65, 'lava'),
    'thalassa': (.5, .35, True, -.7, 'water'), 'vespera': (.3, .2, False, None, 'none')}


# ---------------------------------------------------------------- erosion

def erode(H, cell, strength, droplets, seed, protect, steps=48, capacity=4.0, erode_rate=.3, deposit_rate=.3,
          inertia=.05, evaporate=.02, min_slope=.01, gravity=4.0):
    """Rain-droplet hydraulic erosion, vectorised over batches of droplets. Heights in metres."""
    n = H.shape[0]
    h = (H / cell).ravel().copy()
    flow = np.zeros(n * n)
    settled = np.zeros(n * n)
    guard = protect.ravel()
    rng = np.random.default_rng(seed)
    batch = 40000
    for start in range(0, droplets, batch):
        m = min(batch, droplets - start)
        px = rng.uniform(1, n - 2, m)
        pz = rng.uniform(1, n - 2, m)
        dx = np.zeros(m)
        dz = np.zeros(m)
        speed = np.ones(m)
        water = np.ones(m)
        sediment = np.zeros(m)
        alive = np.ones(m, bool)
        for _ in range(steps):
            ix = px.astype(np.int64)
            iz = pz.astype(np.int64)
            fx = px - ix
            fz = pz - iz
            i00 = iz * n + ix
            h00, h10, h01, h11 = h[i00], h[i00 + 1], h[i00 + n], h[i00 + n + 1]
            gx = (h10 - h00) * (1 - fz) + (h11 - h01) * fz
            gz = (h01 - h00) * (1 - fx) + (h11 - h10) * fx
            here = h00 * (1 - fx) * (1 - fz) + h10 * fx * (1 - fz) + h01 * (1 - fx) * fz + h11 * fx * fz
            dx = dx * inertia - gx * (1 - inertia)
            dz = dz * inertia - gz * (1 - inertia)
            length = np.sqrt(dx * dx + dz * dz)
            still = length < 1e-9
            angle = rng.uniform(0, 2 * np.pi, m)
            dx = np.where(still, np.cos(angle), dx / np.maximum(length, 1e-9))
            dz = np.where(still, np.sin(angle), dz / np.maximum(length, 1e-9))
            nx = px + dx
            nz = pz + dz
            alive &= (nx >= 1) & (nx < n - 2) & (nz >= 1) & (nz < n - 2)
            nx = np.clip(nx, 1, n - 2.001)
            nz = np.clip(nz, 1, n - 2.001)
            jx = nx.astype(np.int64)
            jz = nz.astype(np.int64)
            gx2 = nx - jx
            gz2 = nz - jz
            j00 = jz * n + jx
            there = h[j00] * (1 - gx2) * (1 - gz2) + h[j00 + 1] * gx2 * (1 - gz2) + h[j00 + n] * (1 - gx2) * gz2 + h[j00 + n + 1] * gx2 * gz2
            dh = there - here
            cap = np.maximum(-dh, min_slope) * speed * water * capacity
            depositing = (sediment > cap) | (dh > 0)
            put = np.where(dh > 0, np.minimum(dh, sediment), (sediment - cap) * deposit_rate)
            take = np.minimum((cap - sediment) * erode_rate, -dh) * strength
            delta = np.where(depositing, put, -np.maximum(take, 0))
            # Droplets of one batch move together; where several share a cell they split its change,
            # or converging rivulets would dig the same cell many times over in one step.
            crowd = np.bincount(i00[alive], minlength=n * n)[i00]
            delta = np.where(alive, delta * guard[i00] / np.maximum(crowd, 1), 0.0)
            sediment = sediment - delta
            w = (1 - fx) * (1 - fz), fx * (1 - fz), (1 - fx) * fz, fx * fz
            for offset, weight in zip((0, 1, n, n + 1), w):
                h += np.bincount(i00 + offset, delta * weight, n * n)
            flow += np.bincount(i00, water * alive, n * n)
            settled += np.bincount(i00, np.maximum(delta, 0), n * n)
            speed = np.sqrt(np.maximum(0, speed * speed - dh * gravity))
            water *= 1 - evaporate
            px, pz = nx, nz
            if not alive.any(): break
    return (h * cell).reshape(n, n), flow.reshape(n, n), settled.reshape(n, n) * cell


def talus(H, cell, protect, angle=1.15, rate=.25, iterations=12):
    """Thermal erosion: slopes steeper than `angle` (rise per run) shed material downhill."""
    h = H.copy()
    limit = angle * cell
    for _ in range(iterations):
        for axis, shift in ((0, 1), (0, -1), (1, 1), (1, -1)):
            other = np.roll(h, shift, axis)
            excess = (h - other) - limit
            move = np.where(excess > 0, excess * rate * .5, 0) * protect
            h -= move
            h += np.roll(move, -shift, axis)
    return h


# ---------------------------------------------------------------- assembly

def grid(n, span):
    c = np.linspace(-span / 2, span / 2, n)
    return np.meshgrid(c, c)  # X varies along columns, Z along rows


def region_field(index, region):
    biome = BIOMES[index]
    seed = 7000 + index * 131
    coarse_strength, fine_strength, use_talus, level, kind = SETTINGS[region]
    # Coarse level (5 m): landform and valley erosion.
    Xc, Zc = grid(MASK_N, INNER_SPAN)
    Rc = np.sqrt(Xc * Xc + Zc * Zc)
    blend_c = smoothstep(HUB_IN, HUB_OUT, Rc)
    Hc = hub(biome, Xc, Zc) * (1 - blend_c) + land(region, Xc, Zc, seed) * blend_c
    edge_c = 1 - smoothstep(1060, 1260, np.maximum(np.abs(Xc), np.abs(Zc)))
    protect_c = smoothstep(80, 220, Rc) * edge_c
    flow = np.zeros_like(Hc)
    settled = np.zeros_like(Hc)
    if coarse_strength > 0:
        Hc, flow, settled = erode(Hc, INNER_SPAN / (MASK_N - 1), coarse_strength, int(MASK_N * MASK_N * .55), seed + 1, protect_c,
                                  capacity=6.0, erode_rate=.35, deposit_rate=.25)
    # Fine level (2.5 m): upsample, add small relief, gully erosion and talus.
    X, Z = grid(INNER_N, INNER_SPAN)
    R = np.sqrt(X * X + Z * Z)
    up = np.zeros((INNER_N, INNER_N))
    up[::2, ::2] = Hc
    up[1::2, ::2] = (Hc[:-1] + Hc[1:]) * .5
    up[:, 1::2] = (up[:, :-1:2] + up[:, 2::2]) * .5
    blend = smoothstep(HUB_IN, HUB_OUT, R)
    detail = (fbm(X, Z, 28, 3, seed + 3) * .45 + fbm(X, Z, 9, 2, seed + 4) * .14) * smoothstep(60, 200, R)
    if region in ('hyper-dimension', 'quantum-realms'): detail *= .2
    H = hub(biome, X, Z) * (1 - blend) + (up + detail) * blend
    edge = 1 - smoothstep(1060, 1260, np.maximum(np.abs(X), np.abs(Z)))
    protect = smoothstep(80, 220, R) * edge
    if fine_strength > 0:
        H, fine_flow, fine_settled = erode(H, INNER_SPAN / (INNER_N - 1), fine_strength, int(INNER_N * INNER_N * .22), seed + 5, protect,
                                           steps=36, capacity=3.0, erode_rate=.25, deposit_rate=.3)
        flow = flow + fine_flow[::2, ::2] * .5
        settled = settled + fine_settled[::2, ::2]
    if use_talus: H = talus(H, INNER_SPAN / (INNER_N - 1), protect)
    H = carve(region, X, Z, seed, H)
    # The clearing keeps the hand-tuned terrain exactly.
    core = 1 - smoothstep(HUB_IN, HUB_IN + 25, R)
    H = H * (1 - core) + hub(biome, X, Z) * core
    # Outer ring for the horizon; inside the inner span it carries the inner samples.
    Xo, Zo = grid(OUTER_N, OUTER_SPAN)
    Ho = carve(region, Xo, Zo, seed, land(region, Xo, Zo, seed))
    lo = int(round((OUTER_SPAN - INNER_SPAN) / 2 / (OUTER_SPAN / (OUTER_N - 1))))
    step = int(round((OUTER_SPAN / (OUTER_N - 1)) / (INNER_SPAN / (INNER_N - 1))))
    Ho[lo:lo + (INNER_N - 1) // step + 1, lo:lo + (INNER_N - 1) // step + 1] = H[::step, ::step]
    return H, Ho, flow, settled, level, kind


def peaks(H, count=6, spacing=260.0):
    """Highest summits inside the explorable radius, at least `spacing` apart: natural viewpoints."""
    cell = INNER_SPAN / (INNER_N - 1)
    X, Z = grid(INNER_N, INNER_SPAN)
    R = np.sqrt(X * X + Z * Z)
    candidates = np.where((R < RADIUS - 60) & (R > 160), H, -1e9)
    picked = []
    order = np.argsort(candidates.ravel())[::-1]
    for flat in order[:200000]:
        z, x = divmod(int(flat), INNER_N)
        if candidates[z, x] < -1e8: break
        at = (round(float(X[z, x]), 1), round(float(Z[z, x]), 1))
        if all((at[0] - p[0]) ** 2 + (at[1] - p[1]) ** 2 > spacing ** 2 for p in picked):
            picked.append(at + (round(float(H[z, x]), 1),))
        if len(picked) >= count: break
    return [list(p) for p in picked], cell


def write(region, H, Ho, flow, settled, level, kind, preview):
    lo_h = float(min(H.min(), Ho.min())) - 1.0
    hi_h = float(max(H.max(), Ho.max())) + 1.0
    q = lambda a: np.clip(np.round((a - lo_h) / (hi_h - lo_h) * 65535), 0, 65535).astype(np.uint16)
    inner = q(H)
    outer = q(Ho)
    f = np.log1p(flow)
    f = np.clip(f / max(np.percentile(f, 99.7), 1e-6), 0, 1)
    sd = np.clip(settled / max(np.percentile(settled, 99.5), 1e-6), 0, 1)
    payload = b''.join([(inner >> 8).astype(np.uint8).tobytes(), (inner & 255).astype(np.uint8).tobytes(),
                        (outer >> 8).astype(np.uint8).tobytes(), (outer & 255).astype(np.uint8).tobytes(),
                        (f * 255).astype(np.uint8).tobytes(), (sd * 255).astype(np.uint8).tobytes()])
    out = DATA / 'terrain' / (region + '.bin.gz')
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(gzip.compress(payload, 9, mtime=0))
    tops, _ = peaks(H)
    if preview: _preview(region, H, f, level, kind, Path(preview))
    return {'biome': BIOMES[REGIONS.index(region)], 'min': round(lo_h, 3), 'max': round(hi_h, 3), 'water': {'level': level, 'kind': kind}, 'peaks': tops,
            'bytes': out.stat().st_size, 'highest': round(float(H.max()), 1), 'lowest': round(float(H.min()), 1)}


def _preview(region, H, flow, level, kind, folder):
    from PIL import Image
    folder.mkdir(parents=True, exist_ok=True)
    h = H[::2, ::2]
    gx = np.gradient(h, axis=1) / 5.0
    gz = np.gradient(h, axis=0) / 5.0
    shade = np.clip((-gx * .6 - gz * .5 + 1) / np.sqrt(gx * gx + gz * gz + 1) * .9, 0, 1.2)
    t = np.clip((h - h.min()) / max(np.ptp(h), 1), 0, 1)[..., None]
    color = (np.array([70, 110, 60]) * (1 - t) + np.array([235, 230, 220]) * t) * shade[..., None]
    color = color * (1 - flow[..., None] * .35)
    if level is not None:
        wet = (h < level)[..., None]
        color = np.where(wet, np.array([230, 90, 20]) if kind == 'lava' else np.array([30, 80, 120]), color)
    Image.fromarray(np.clip(color, 0, 255).astype(np.uint8)).save(folder / (region + '.png'))


def sample(payload, info, x, z):
    """Bilinear height as every client samples it (inner field, fading into the outer one)."""
    n, on = INNER_N, OUTER_N
    inner_half, outer_half = INNER_SPAN / 2, OUTER_SPAN / 2
    ic, oc = INNER_SPAN / (n - 1), OUTER_SPAN / (on - 1)
    scale = (info['max'] - info['min']) / 65535.0

    def bilinear(half, cell, size, high, low):
        fx = min(max((x + half) / cell, 0.0), size - 1.001)
        fz = min(max((z + half) / cell, 0.0), size - 1.001)
        i, j = int(fx), int(fz)
        u, v = fx - i, fz - j
        k = j * size + i
        raw = lambda q: (payload[high + q] << 8) | payload[low + q]
        a, b, c, d = raw(k), raw(k + 1), raw(k + size), raw(k + size + 1)
        return info['min'] + scale * ((a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v)
    edge = max(abs(x), abs(z))
    inner = lambda: bilinear(inner_half, ic, n, 0, n * n)
    if edge <= inner_half - 100: return inner()
    outer = bilinear(outer_half, oc, on, 2 * n * n, 2 * n * n + on * on)
    if edge >= inner_half: return outer
    t = (edge - inner_half + 100) / 100
    return inner() + (outer - inner()) * t * t * (3 - 2 * t)


PROBES = [(-6.0, 0.0), (16.0, 0.0), (123.4, -56.7), (-480.25, 333.3), (705.0, 610.5), (-1215.0, 40.0), (2600.0, -1900.0), (-4000.0, 4100.0)]


def add_probes(meta):
    """Reference samples for the other clients' tests (Unreal NexoTerrainField.h, Unity)."""
    for region, info in meta['regions'].items():
        payload = gzip.decompress((DATA / 'terrain' / (region + '.bin.gz')).read_bytes())
        info['probes'] = [[x, z, round(sample(payload, info, x, z), 4)] for x, z in PROBES]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--only', default='')
    parser.add_argument('--preview', default='')
    parser.add_argument('--probes', action='store_true', help='only refresh the reference samples')
    args = parser.parse_args()
    meta_path = DATA / 'terrain.json'
    meta = json.loads(meta_path.read_text()) if meta_path.exists() else {}
    meta.update({'version': 1, 'radius': RADIUS, 'hub': [HUB_IN, HUB_OUT],
                 'inner': {'samples': INNER_N, 'span': INNER_SPAN}, 'outer': {'samples': OUTER_N, 'span': OUTER_SPAN},
                 'masks': {'samples': MASK_N, 'span': INNER_SPAN, 'channels': ['flow', 'sediment']},
                 'scope': 'Shared region heightfields for Godot, Unreal and Unity: generated by scripts/generate-terrain.py; metres, Y up.'})
    meta.setdefault('regions', {})
    if args.probes:
        add_probes(meta)
        meta_path.write_text(json.dumps(meta, indent=2) + '\n')
        return
    only = [r for r in args.only.split(',') if r]
    for index, region in enumerate(REGIONS):
        if only and region not in only: continue
        started = time.time()
        H, Ho, flow, settled, level, kind = region_field(index, region)
        meta['regions'][region] = write(region, H, Ho, flow, settled, level, kind, args.preview)
        print('%-16s %5.1f s  %6.1f .. %6.1f m  %4d KB' % (region, time.time() - started, H.min(), H.max(), meta['regions'][region]['bytes'] // 1024), flush=True)
    meta['regions'] = {r: meta['regions'][r] for r in REGIONS if r in meta['regions']}
    add_probes(meta)
    meta_path.write_text(json.dumps(meta, indent=2) + '\n')


if __name__ == '__main__':
    main()
