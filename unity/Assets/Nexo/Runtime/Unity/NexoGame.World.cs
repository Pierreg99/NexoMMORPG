using System.Collections.Generic;
using System.Threading.Tasks;
using Nexo.Core;
using UnityEngine;

namespace Nexo.Unity
{
    public sealed partial class NexoGame
    {
        // Sky zenith/horizon per biome, as in the Godot atmosphere.
        static readonly string[,] SkyColors = { { "#305978", "#b6c9b7" }, { "#425e7a", "#dae4e5" }, { "#311f32", "#b37562" }, { "#285c83", "#b9d9d8" },
            { "#496078", "#ddc59b" }, { "#263943", "#718986" }, { "#211e4a", "#a29ac3" }, { "#0c102d", "#605c86" }, { "#051a32", "#497e8c" },
            { "#210e2c", "#b06b69" }, { "#100f25", "#756386" } };
        // Patch tint, amount and exposed-rock tint per region (terrain layers).
        static readonly Dictionary<string, (string Tint, float Amount, string Rock)> Layers = new Dictionary<string, (string, float, string)>
        {
            ["auralis"] = ("#7f9a52", .55f, "#a49f96"), ["verdant"] = ("#5b8a3a", .75f, "#8f9a86"), ["frostspire"] = ("#dfe8ec", .2f, "#8d97a3"),
            ["tideglass"] = ("#d8c79a", .25f, "#b7aa98"), ["umbral"] = ("#4f5d3b", .5f, "#77786b"), ["sunscar"] = ("#d0a46a", .35f, "#c49a72"),
            ["celestial"] = ("#9086c4", .35f, "#a8a3c0"), ["emberforge"] = ("#4a2f26", .3f, "#6d625e"), ["devil-haze-sky"] = ("#5a2a2c", .35f, "#7a6466")
        };

        sealed class Motion { public Transform Node; public Vector3 Position; public Quaternion Rotation; public float Speed; }
        sealed class Roamer { public Transform Node; public Vector2 Center; public float Phase, Radius, Speed, Height; }
        sealed class Effect { public Transform Node; public float Age, Duration, Radius; }

        Transform worldRoot;
        NexoFloraRenderer flora;
        Light sun, fill;
        Material sky, terrain;
        readonly List<Light> accentLights = new List<Light>();
        readonly List<Material> liquids = new List<Material>();
        readonly List<Motion> motions = new List<Motion>();
        readonly List<Roamer> roamers = new List<Roamer>();
        readonly List<Effect> effects = new List<Effect>();
        Transform marker;
        Shader surface;

        static Color Hex(string hex) => ColorUtility.TryParseHtmlString(hex, out Color c) ? c : Color.white;

        Material Surface(Color color, Color emission, float alpha = 1, float smoothness = .4f)
        {
            if (surface == null) surface = Resources.Load<Shader>("Shaders/NexoSurface");
            var material = new Material(surface);
            color.a = alpha;
            material.SetColor("_Color", color);
            material.SetColor("_Emission", emission);
            material.SetFloat("_Glossiness", smoothness);
            return material;
        }

        GameObject Shape(PrimitiveType type, Transform parent, Vector3 position, Vector3 scale, Material material, bool collider = false)
        {
            var go = GameObject.CreatePrimitive(type);
            if (!collider) Destroy(go.GetComponent<Collider>());
            go.transform.SetParent(parent, false);
            go.transform.localPosition = position;
            go.transform.localScale = scale;
            go.GetComponent<Renderer>().sharedMaterial = material;
            return go;
        }

        GameObject Ring(Transform parent, Vector3 position, float radius, Material material, bool vertical = false)
        {
            var go = new GameObject("Ring");
            go.transform.SetParent(parent, false);
            go.transform.localPosition = position;
            if (vertical) go.transform.localRotation = Quaternion.Euler(0, 0, 90);
            go.AddComponent<MeshFilter>().sharedMesh = NexoMeshes.Torus(radius, .09f);
            go.AddComponent<MeshRenderer>().sharedMaterial = material;
            return go;
        }

        void Animate(Transform node, float speed) => motions.Add(new Motion { Node = node, Position = node.localPosition, Rotation = node.localRotation, Speed = speed });

        async Task<GameObject> Place(string id, Vector3 position, float yaw, string clip = "Idle", float scale = 1, Transform parent = null)
        {
            var holder = new GameObject(id + "_holder").transform;
            holder.SetParent(parent != null ? parent : worldRoot, false);
            holder.localPosition = position;
            holder.localRotation = Quaternion.Euler(0, yaw, 0);
            holder.localScale = Vector3.one * scale;
            var model = await NexoAssets.Model(id, holder);
            if (holder == null) return null;
            if (model == null) return Fallback(holder, Color.magenta);
            if (!string.IsNullOrEmpty(clip)) NexoAssets.Play(model, clip);
            NexoAssets.SetAnimationSpeed(model, Campaign.ReducedMotion ? 0 : 1);
            return model;
        }

        bool building;

        async Task BuildWorld()
        {
            // Model loads are asynchronous; region switches wait until the current build has finished.
            building = true;
            try { await Build(); }
            finally { building = false; }
        }

        async Task Build()
        {
            if (worldRoot != null) Destroy(worldRoot.gameObject);
            Guardians.Clear(); Patrols.Clear(); accentLights.Clear(); liquids.Clear(); motions.Clear(); roamers.Clear(); effects.Clear();
            var world = World;
            int biome = world.Biome;
            worldRoot = new GameObject("World_" + world.Id).transform;
            Color accent = Hex(world.Accent);
            Material glow = Surface(accent * .4f, accent * 1.6f, 1, .7f);
            Material rock = Surface(new Color(.42f, .41f, .4f), Color.black, 1, .15f);

            // Terrain: indexed 128 x 128 grid with actual collision and layered ground material.
            var ground = new GameObject("Terrain");
            ground.transform.SetParent(worldRoot, false);
            var mesh = NexoMeshes.Terrain(biome);
            ground.AddComponent<MeshFilter>().sharedMesh = mesh;
            ground.AddComponent<MeshCollider>().sharedMesh = mesh;
            terrain = new Material(Resources.Load<Shader>("Shaders/NexoTerrain"));
            ground.AddComponent<MeshRenderer>().sharedMaterial = terrain;
            var layer = Layers.TryGetValue(world.Id, out var l) ? l : ("#ffffff", 0f, "#9a98a6");
            terrain.SetColor("_GroundTint", Hex(layer.Item1));
            terrain.SetFloat("_TintAmount", layer.Item2);
            terrain.SetColor("_RockTint", Hex(layer.Item3));
            terrain.SetFloat("_WetLevel", biome == 3 || biome == 5 ? -.7f : -100);
            terrain.SetFloat("_SlopeStart", biome == 1 ? .3f : .18f);
            terrain.SetFloat("_SlopeEnd", biome == 1 ? .5f : .36f);
            _ = TerrainTextures(terrain, world.Ground);

            // Sky, fog and light.
            sky = new Material(Resources.Load<Shader>("Shaders/NexoSky"));
            sky.SetColor("_Zenith", Hex(SkyColors[biome, 0]));
            sky.SetColor("_Horizon", Hex(SkyColors[biome, 1]));
            sky.SetColor("_CloudTint", biome < 7 ? Hex("#d9e1ea") : Color.Lerp(Hex(SkyColors[biome, 1]), Color.white, .25f));
            RenderSettings.skybox = sky;
            RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Flat;
            RenderSettings.ambientLight = (biome >= 6 ? Hex("#b5c5dc") : Hex("#c2d1ce")) * .62f;
            RenderSettings.fog = true;
            RenderSettings.fogMode = FogMode.Exponential;
            RenderSettings.fogColor = Hex(world.Fog);
            RenderSettings.fogDensity = biome == 5 || biome == 9 ? .005f : .002f;
            sun = new GameObject("Sun").AddComponent<Light>();
            sun.transform.SetParent(worldRoot, false);
            sun.type = LightType.Directional;
            sun.transform.rotation = Quaternion.Euler(biome >= 6 ? 28 : 38, -35, 0);
            sun.intensity = biome >= 6 ? .9f : 1.25f;
            sun.color = biome == 2 || biome == 9 ? Hex("#ffad7a") : Hex("#f5e7cf");
            sun.shadows = LightShadows.Soft;
            RenderSettings.sun = sun;
            sky.SetVector("_SunDirection", -sun.transform.forward);
            fill = new GameObject("Fill").AddComponent<Light>();
            fill.transform.SetParent(worldRoot, false);
            fill.type = LightType.Directional;
            fill.transform.rotation = Quaternion.Euler(24, 145, 0);
            fill.color = biome != 9 ? Hex("#8cb8e8") : Hex("#b5a2ed");
            fill.intensity = .3f;
            fill.shadows = LightShadows.None;

            // Water or lava outside the walking district.
            if (biome == 2 || biome == 3 || biome == 5 || biome == 9)
            {
                bool lava = biome == 2 || biome == 9;
                var liquid = lava ? Surface(new Color(.25f, .05f, .01f), new Color(1, .23f, .025f) * 1.6f, 1, .2f) : Surface(new Color(.035f, .24f, .29f), Color.black, .82f, .78f);
                liquid.SetFloat("_Wave", 1);
                liquids.Add(liquid);
                Shape(PrimitiveType.Plane, worldRoot, lava ? new Vector3(61, .65f, 0) : new Vector3(0, -.7f, 0), lava ? new Vector3(7, 1, 14) : new Vector3(400, 1, 400), liquid);
            }

            // Distant broken rocks ring the region, as in the other clients.
            var random = new System.Random(8171 + Campaign.World * 137);
            var stoneMesh = NexoMeshes.Flora(NexoFlora.Stone(8171, true), "Boulder");
            for (int i = 0; i < 66; i++)
            {
                float angle = i * 2.399963f, radius = 34 + (float)random.NextDouble() * 42, size = 2 + (float)random.NextDouble() * 4;
                var stone = new GameObject("Rock");
                stone.transform.SetParent(worldRoot, false);
                float x = Mathf.Cos(angle) * radius, z = Mathf.Sin(angle) * radius;
                stone.transform.localPosition = new Vector3(x, (float)NexoRules.Height(biome, x, z) + size * .12f, z);
                stone.transform.localRotation = Quaternion.Euler(0, angle * Mathf.Rad2Deg, 0);
                stone.transform.localScale = new Vector3(size, size * .7f, size * .85f);
                stone.AddComponent<MeshFilter>().sharedMesh = stoneMesh;
                stone.AddComponent<MeshRenderer>().sharedMaterial = rock;
            }

            // Portal and three guarded anchors.
            Vector3 portal = Ground(Portal) + Vector3.up * 1.5f;
            Ring(worldRoot, portal, 1.9f, glow, true);
            Ring(worldRoot, portal, 2.2f, glow, true);
            Shape(PrimitiveType.Cube, worldRoot, portal - Vector3.up * 1.5f, new Vector3(1.6f, .25f, 3.8f), rock, true);
            AccentLight(portal, accent);
            var progress = Campaign.For(world.Id);
            bool infernal = biome == 2 || biome == 9 || biome == 10;
            for (int i = 0; i < Anchors.Length; i++)
            {
                Vector3 at = Ground(Anchors[i]);
                Shape(PrimitiveType.Cube, worldRoot, at, new Vector3(1.3f, .25f, 1.3f), rock, true);
                Shape(PrimitiveType.Cube, worldRoot, at + Vector3.up * 1.1f, new Vector3(.48f, 1.7f, .48f), glow).transform.localRotation = Quaternion.Euler(0, 0, 11);
                Ring(worldRoot, at + Vector3.up * .15f, .8f, glow);
                AccentLight(at + Vector3.up * 1.7f, accent);
                var guardian = await Creature(infernal ? "enemy-infernal-sentinel" : "enemy-shardling", at + new Vector3(0, .1f, 2.3f), false, i, 1);
                if (((progress.Defeated | progress.Anchors) & (1 << i)) != 0) guardian.MarkDefeated();
            }
            if (world.Id == "endworld")
            {
                var boss = await Creature(infernal ? "enemy-abyssal-archon" : "enemy-bogwraith", Ground(Portal) + new Vector3(-3.5f, .1f, 0), true, 3, infernal ? 1 : 1.5f);
                if (progress.BossDefeated || progress.Claimed) boss.MarkDefeated();
            }
            marker = Ring(worldRoot, Vector3.zero, 1.15f, Surface(Hex("#f5d38b") * .4f, Hex("#f5d38b") * 1.5f)).transform;

            Landmarks(biome, glow, rock, random);

            // Camp, companion, mounts, visitors and roaming wildlife from the shared GLBs.
            string[] camp = { "prop-crate", "prop-barrel", "prop-signpost", "prop-lantern", "prop-banner", "prop-campfire", "prop-chest" };
            string[] clips = { "", "", "", "", "Wave", "Loop", "" };
            for (int i = 0; i < camp.Length; i++)
            {
                float x = -4.5f + (i % 3) * 1.5f, z = 2f + (i / 3) * 1.5f;
                _ = Place(camp[i], Ground(new Vector2(x, z)), 0, clips[i]);
            }
            _ = Place(world.Dragon, Ground(new Vector2(6, -6)), 160);
            string[] mounts = { "mount-tidestrider", "mount-emberhound", "mount-tidestrider-blocky" };
            _ = Place(mounts[Campaign.World % 3], Ground(new Vector2(-11, 5)), -30);
            if (Campaign.World >= 8)
            {
                string[] visitors = { "terragon", "nyxflame", "pyrax-blocky", "sylvara-blocky" };
                _ = Place(visitors[Campaign.World - 8], Ground(new Vector2(-17, 6)), -40);
            }
            string fauna = biome == 3 || biome == 5 ? "fauna-frog" : biome == 4 || biome == 2 || biome == 9 ? "fauna-beetle" : "fauna-fox";
            _ = Place(fauna, Ground(new Vector2(-10, -6.5f)), 60);
            for (int i = 0; i < 5; i++)
            {
                Vector2 center = Vector2.zero;
                for (int attempt = 0; attempt < 24; attempt++)
                {
                    float a = (float)random.NextDouble() * Mathf.PI * 2;
                    center = new Vector2(Mathf.Cos(a), Mathf.Sin(a)) * (26 + (float)random.NextDouble() * 18);
                    if (NexoRules.Height(biome, center.x, center.y) > -.2 && !((biome == 2 || biome == 9) && center.x > 20) && !(biome >= 6 && center.x > 22)) break;
                }
                var node = await Place(fauna, Vector3.zero, 0, fauna == "fauna-frog" ? "Hop" : "Walk");
                if (node != null) roamers.Add(new Roamer { Node = node.transform.parent, Center = center, Phase = (float)random.NextDouble() * 6.28f, Radius = 3 + (float)random.NextDouble() * 3, Speed = .12f + (float)random.NextDouble() * .08f });
            }
            for (int i = 0; i < 3; i++)
            {
                var bird = await Place("fauna-bird", Vector3.zero, 0, "Fly");
                if (bird != null) roamers.Add(new Roamer { Node = bird.transform.parent, Center = new Vector2((float)random.NextDouble() * 20 - 10, (float)random.NextDouble() * 20 - 10), Phase = i * 2.1f, Radius = 14 + i * 6, Speed = .22f - i * .04f, Height = 9 + i * 2.5f });
            }

            // Wild patrols from the shared catalog.
            var kind = Catalog.PatrolKindFor(biome);
            for (int i = 0; i < Mathf.Min(NexoRules.PatrolCount(Campaign.World), Catalog.PatrolHomes.Count); i++)
            {
                var home = Catalog.PatrolHomes[i];
                var patrol = await Creature(kind.Model, Ground(new Vector2((float)home.X, (float)home.Z)) + Vector3.up * .1f, false, -1, (float)kind.Scale);
                patrol.Patrol = true;
                patrol.Label = kind.Name;
                patrol.Level = 1 + Campaign.World * 2;
                patrol.MaxHealth = patrol.Health = (float)NexoRules.PatrolHealth(Campaign.World);
                patrol.Damage = (float)NexoRules.PatrolDamage(Campaign.World);
                patrol.Aggro = (float)Catalog.PatrolAggro; patrol.Leash = (float)Catalog.PatrolLeash;
                patrol.Wander = (float)Catalog.PatrolWander; patrol.RespawnSeconds = (float)Catalog.PatrolRespawn;
                Guardians.Remove(patrol);
                Patrols.Add(patrol);
            }

            // Worldscale flora and blockers.
            flora = new GameObject("Flora").AddComponent<NexoFloraRenderer>();
            flora.transform.SetParent(worldRoot, false);
            flora.Build(Catalog, world, Campaign.World, Campaign.Quality);

            Player.Teleport(Ground(Camp) + Vector3.up * .2f);
            ApplyQuality();
        }

        async Task TerrainTextures(Material material, string groundName)
        {
            var diffuse = await NexoAssets.Texture(groundName + "-diff.jpg", false);
            var normal = await NexoAssets.Texture(groundName + "-nor_gl.jpg", true);
            var rockDiffuse = await NexoAssets.Texture("dark_rock_02-diff.jpg", false);
            var rockNormal = await NexoAssets.Texture("dark_rock_02-nor_gl.jpg", true);
            if (material == null) return;
            if (diffuse != null) material.SetTexture("_MainTex", diffuse);
            if (normal != null) material.SetTexture("_GroundNormal", normal);
            if (rockDiffuse != null) material.SetTexture("_RockTex", rockDiffuse);
            if (rockNormal != null) material.SetTexture("_RockNormal", rockNormal);
        }

        async Task<NexoCreature> Creature(string model, Vector3 position, bool boss, int anchor, float scale)
        {
            var go = new GameObject(boss ? "NexusGuardian" : anchor >= 0 ? "Guardian_" + anchor : "Patrol");
            go.transform.SetParent(worldRoot, false);
            go.transform.position = position;
            var creature = go.AddComponent<NexoCreature>();
            creature.Boss = boss;
            creature.Anchor = anchor;
            creature.Home = position;
            creature.Label = boss ? "Nexus-Wächter" : "Ankerwächter";
            creature.MaxHealth = creature.Health = boss ? 300 : 70;
            creature.Damage = boss ? 24 : 12;
            if (boss) creature.Configure(2.5f, .55f);
            Guardians.Add(creature);
            var holder = new GameObject("Model").transform;
            holder.SetParent(go.transform, false);
            holder.localScale = Vector3.one * scale;
            creature.Model = await NexoAssets.Model(model, holder) ?? Fallback(holder, new Color(.8f, .3f, .3f));
            NexoAssets.Play(creature.Model, creature.Alive ? "Idle" : "Death", creature.Alive);
            return creature;
        }

        void AccentLight(Vector3 position, Color color)
        {
            var light = new GameObject("Accent").AddComponent<Light>();
            light.transform.SetParent(worldRoot, false);
            light.transform.localPosition = position;
            light.type = LightType.Point;
            light.color = color;
            light.intensity = 1.2f;
            light.range = 6.5f;
            light.shadows = LightShadows.None;
            accentLights.Add(light);
        }

        void Landmarks(int biome, Material glow, Material rock, System.Random random)
        {
            if (biome == 7)
            {
                // Nested rotating cube frames form a tesseract-like gate.
                for (int layer = 0; layer < 4; layer++)
                {
                    var group = new GameObject("CubeFrame").transform;
                    group.SetParent(worldRoot, false);
                    group.localPosition = new Vector3(30, 13 + layer * 1.9f, 0);
                    group.localRotation = Quaternion.Euler(layer * 22, layer * 31, layer * 17);
                    float r = 4.6f - layer * .65f;
                    for (int axis = 0; axis < 3; axis++)
                        for (int a = -1; a <= 1; a += 2)
                            for (int b = -1; b <= 1; b += 2)
                            {
                                var at = Vector3.zero; var scale = Vector3.one * .07f;
                                at[(axis + 1) % 3] = a * r; at[(axis + 2) % 3] = b * r; scale[axis] = r * 2;
                                Shape(PrimitiveType.Cube, group, at, scale, glow);
                            }
                    Animate(group, .12f + layer * .025f);
                }
            }
            else if (biome == 8)
            {
                Shape(PrimitiveType.Sphere, worldRoot, new Vector3(29, 15, 0), Vector3.one * 3, glow);
                for (int i = 0; i < 5; i++)
                {
                    var orbit = new GameObject("Orbit").transform;
                    orbit.SetParent(worldRoot, false);
                    orbit.localPosition = new Vector3(29, 15, 0);
                    orbit.localRotation = Quaternion.Euler(i * 33, 0, i * 38);
                    Ring(orbit, Vector3.zero, 5.5f, glow);
                    Shape(PrimitiveType.Sphere, orbit, new Vector3(5.5f, 0, 0), Vector3.one * .8f, glow);
                    Animate(orbit, .2f + i * .025f);
                }
            }
            else if (biome == 9 || biome == 10)
            {
                var eclipse = new GameObject("Eclipse").transform;
                eclipse.SetParent(worldRoot, false);
                eclipse.localPosition = new Vector3(38, 24, 0);
                Ring(eclipse, Vector3.zero, biome == 10 ? 8.5f : 6.2f, glow, true);
                Shape(PrimitiveType.Sphere, eclipse, Vector3.zero, Vector3.one * (biome == 10 ? 14 : 10), Surface(Hex("#191320"), Color.black));
                for (int i = 0; i < 14; i++)
                {
                    float angle = i * 2.399963f, radius = 30 + (float)random.NextDouble() * 35;
                    var island = new GameObject("Island").transform;
                    island.SetParent(worldRoot, false);
                    island.localPosition = new Vector3(Mathf.Cos(angle) * radius, 8 + (float)random.NextDouble() * 10, Mathf.Sin(angle) * radius);
                    Shape(PrimitiveType.Sphere, island, Vector3.zero, new Vector3(5, 3, 5), rock);
                    Shape(PrimitiveType.Cube, island, new Vector3(0, 1.4f, 0), new Vector3(4.5f, .35f, 4.5f), rock);
                    Animate(island, .04f);
                }
            }
        }

        void SpawnEffect(Vector3 position, AbilityInfo skill, float radius)
        {
            Color color = Hex(skill.Color);
            var ring = Ring(worldRoot, position + Vector3.up * .15f, 1, Surface(color * .3f, color * 2, .8f));
            effects.Add(new Effect { Node = ring.transform, Duration = Mathf.Max(.3f, (float)skill.Duration), Radius = radius });
        }

        void AnimateWorld(float dt)
        {
            bool still = Campaign.ReducedMotion;
            for (int i = 0; i < motions.Count; i++)
            {
                var m = motions[i];
                if (m.Node == null) continue;
                m.Node.localPosition = m.Position + Vector3.up * (still ? 0 : Mathf.Sin(Clock * .6f + i) * .65f);
                m.Node.localRotation = still ? m.Rotation : m.Rotation * Quaternion.Euler(Clock * m.Speed * Mathf.Rad2Deg, Clock * m.Speed * .7f * Mathf.Rad2Deg, 0);
            }
            if (!still)
                foreach (var r in roamers)
                {
                    if (r.Node == null) continue;
                    float a = r.Phase + Clock * r.Speed;
                    var at = r.Center + new Vector2(Mathf.Cos(a), Mathf.Sin(a)) * r.Radius;
                    r.Node.position = new Vector3(at.x, (float)NexoRules.Height(World.Biome, at.x, at.y) + r.Height, at.y);
                    r.Node.rotation = Quaternion.LookRotation(new Vector3(-Mathf.Sin(a), 0, Mathf.Cos(a)));
                }
            for (int i = effects.Count - 1; i >= 0; i--)
            {
                var e = effects[i];
                e.Age += dt;
                float p = Mathf.Clamp01(e.Age / e.Duration);
                if (e.Node != null)
                {
                    e.Node.localScale = Vector3.one * (still ? 1 : Mathf.Lerp(.5f, e.Radius, p));
                    e.Node.position = Player.transform.position + Vector3.up * (.15f + Mathf.Sin(p * Mathf.PI) * .4f);
                }
                if (p >= 1) { if (e.Node != null) Destroy(e.Node.gameObject); effects.RemoveAt(i); }
            }
            if (marker == null) return;
            var objective = Objective();
            marker.gameObject.SetActive(objective.Kind != "complete" && objective.Kind != "travel" && !MenuOpen);
            marker.position = new Vector3(objective.Position.x, (float)NexoRules.Height(World.Biome, objective.Position.x, objective.Position.z) + .12f, objective.Position.z);
        }

        public void ApplyQuality()
        {
            int q = Campaign.Quality;
            Application.targetFrameRate = q == 0 ? 30 : 60;
            QualitySettings.antiAliasing = q == 0 ? 0 : q == 1 ? 2 : 4;
            QualitySettings.shadowDistance = q == 0 ? 25 : q == 1 ? 45 : 70;
            QualitySettings.pixelLightCount = q == 0 ? 1 : 4;
            if (sun != null) sun.shadows = q == 0 ? LightShadows.None : LightShadows.Soft;
            if (fill != null) fill.enabled = q > 0;
            for (int i = 0; i < accentLights.Count; i++) accentLights[i].enabled = i < new[] { 0, 2, 4 }[q];
            if (sky != null) sky.SetFloat("_CloudDetail", q > 0 ? 1 : 0);
            if (terrain != null) terrain.SetFloat("_Detail", q > 0 ? 1 : 0);
            foreach (var liquid in liquids) liquid.SetFloat("_MotionEnabled", Campaign.ReducedMotion ? 0 : 1);
            if (flora != null) flora.ApplyQuality(q, Campaign.ReducedMotion);
            if (worldRoot != null) NexoAssets.SetAnimationSpeed(worldRoot.gameObject, Campaign.ReducedMotion ? 0 : 1);
            Save();
        }
    }
}
