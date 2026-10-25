using System.Collections.Generic;
using Nexo.Core;
using UnityEngine;
using UnityEngine.Rendering;

namespace Nexo.Unity
{
    /// <summary>Worldscale flora for one region: portable geometry from NexoFlora, GPU-instanced in 32 m chunks with
    /// three density groups (Performance / Balanced / Cinematic), per-profile view distances and capsule blockers.
    /// Uses the same per-entry random streams and mesh seeds as the Unreal director.</summary>
    public sealed class NexoFloraRenderer : MonoBehaviour
    {
        const int BatchSize = 511;

        sealed class Chunk
        {
            public Vector3 Center;
            public readonly List<Matrix4x4>[] Groups = { new List<Matrix4x4>(), new List<Matrix4x4>(), new List<Matrix4x4>() };
        }

        sealed class Batch
        {
            public Mesh Mesh;
            public Material[] Materials;
            public bool Small;
            public double[] Range;
            public readonly List<Chunk> Chunks = new List<Chunk>();
        }

        readonly List<Batch> batches = new List<Batch>();
        readonly List<Material> materials = new List<Material>();
        readonly Matrix4x4[] buffer = new Matrix4x4[BatchSize];
        int quality = 1;
        public int Instances { get; private set; }
        public int Blockers { get; private set; }

        Material Role(Shader shader, float sway, float swayHeight, bool twoSided, Color? glow = null, float smoothness = .18f)
        {
            var material = new Material(shader) { enableInstancing = true };
            material.SetFloat("_Sway", sway);
            material.SetFloat("_SwayHeight", swayHeight);
            material.SetFloat("_Cull", twoSided ? (float)CullMode.Off : (float)CullMode.Back);
            material.SetFloat("_Glossiness", smoothness);
            if (glow.HasValue) material.SetColor("_Emission", glow.Value * 1.5f);
            materials.Add(material);
            return material;
        }

        static Color ToColor(NexoFlora.Color c) => new Color((float)c.R, (float)c.G, (float)c.B, 1);

        public void Build(NexoCatalog catalog, WorldInfo world, int worldIndex, int profile)
        {
            quality = profile;
            var shader = Resources.Load<Shader>("Shaders/NexoFlora");
            if (shader == null) { Debug.LogError("NEXO: Resources/Shaders/NexoFlora missing"); return; }
            Material bark = Role(shader, .05f, 9, false), leaf = Role(shader, .22f, 9, true), blades = Role(shader, .16f, .7f, true);
            Material low = Role(shader, .08f, 1, true), stiff = Role(shader, 0, 1, false, null, .1f);
            // Stones carry white vertex colors; their tint stands in for the photographic rock used by Godot.
            Material stone = Role(shader, 0, 1, false, null, .08f), moss = Role(shader, 0, 1, false, null, .08f);
            stone.SetColor("_Tint", new Color(.62f, .6f, .57f));
            moss.SetColor("_Tint", new Color(.62f, .72f, .54f));
            var layout = catalog.LayoutFor(world.Biome);
            var kit = catalog.KitFor(world.Id, world.Accent);
            var colliders = new GameObject("FloraColliders").transform;
            colliders.SetParent(transform, false);
            for (int index = 0; index < kit.Count; index++)
            {
                var entry = kit[index];
                bool solid = NexoFlora.IsSolid(entry), small = NexoFlora.IsSmall(entry);
                int variants = NexoFlora.VariantCount(entry.Kind);
                var stream = new NexoFlora.Random(50021u + (uint)worldIndex * 811u + (uint)index * 7177u);
                var placed = NexoFlora.Scatter(entry, layout, (x, z) => NexoRules.Height(world.Biome, x, z), stream, variants);
                Instances += placed.Count;
                if (solid && catalog.Colliders.TryGetValue(entry.Kind, out double[] size))
                    foreach (var p in placed)
                    {
                        if (System.Math.Sqrt(p.X * p.X + p.Z * p.Z) >= catalog.ColliderRadius) continue;
                        var blocker = new GameObject("Blocker").AddComponent<CapsuleCollider>();
                        blocker.transform.SetParent(colliders, false);
                        blocker.radius = (float)(size[0] * p.Scale);
                        blocker.height = Mathf.Max((float)(size[1] * p.Scale), blocker.radius * 2);
                        blocker.transform.localPosition = new Vector3((float)p.X, (float)p.Y + blocker.height * .5f, (float)p.Z);
                        Blockers++;
                    }
                Color? glow = entry.HasGlow ? ToColor(entry.Glow) : (Color?)null;
                Material primary;
                switch (entry.Kind)
                {
                    case "grass": case "fern": case "flower": primary = blades; break;
                    case "cactus": case "columns": primary = stiff; break;
                    case "pebble": case "boulder": primary = entry.Moss ? moss : stone; break;
                    case "crystal": case "spike": primary = Role(shader, 0, 1, false, glow ?? ToColor(NexoFlora.Pick(entry, 0)) * .45f, .82f); break;
                    case "reeds": case "mushroom": primary = glow.HasValue ? Role(shader, .08f, 1, true, glow) : entry.Kind == "reeds" ? blades : low; break;
                    case "shrub": case "coral": primary = low; break;
                    default: primary = bark; break;
                }
                catalog.Ranges.TryGetValue(entry.Kind, out double[] range);
                for (int variant = 0; variant < variants; variant++)
                {
                    var model = NexoFlora.Build(entry, 50021u + (uint)index * 131u, variant);
                    var batch = new Batch { Mesh = NexoMeshes.Flora(model, entry.Kind + "_" + variant), Small = small, Range = range,
                        Materials = model.Canopy.Vertices.Count > 0 ? new[] { primary, leaf } : new[] { primary } };
                    var chunks = new Dictionary<Vector2Int, Chunk>();
                    for (int i = 0; i < placed.Count; i++)
                    {
                        var p = placed[i];
                        if (p.Variant != variant) continue;
                        var key = small ? new Vector2Int(Mathf.FloorToInt((float)(p.X + layout.Span) / 32f), Mathf.FloorToInt((float)(p.Z + layout.Span) / 32f)) : Vector2Int.zero;
                        if (!chunks.TryGetValue(key, out var chunk))
                        {
                            chunks[key] = chunk = new Chunk { Center = small ? new Vector3(key.x * 32 + 16 - (float)layout.Span, 0, key.y * 32 + 16 - (float)layout.Span) : Vector3.zero };
                            batch.Chunks.Add(chunk);
                        }
                        // Density groups: Performance draws the first, Balanced also the second, Cinematic all.
                        double fraction = (double)i / System.Math.Max(1, placed.Count);
                        int group = solid ? 0 : fraction < catalog.Density[0] ? 0 : fraction < catalog.Density[1] ? 1 : 2;
                        var axis = new Vector3((float)p.TiltAxisX, 0, (float)p.TiltAxisZ);
                        var rotation = Quaternion.AngleAxis((float)(p.Tilt * Mathf.Rad2Deg), axis.sqrMagnitude > 0 ? axis.normalized : Vector3.right) * Quaternion.AngleAxis((float)(p.Yaw * Mathf.Rad2Deg), Vector3.up);
                        float s = (float)p.Scale;
                        var scale = entry.Kind == "pebble" || entry.Kind == "boulder" ? new Vector3(s, s * .7f, s * .85f) : Vector3.one * s;
                        chunk.Groups[group].Add(Matrix4x4.TRS(new Vector3((float)p.X, (float)p.Y, (float)p.Z), rotation, scale));
                    }
                    batches.Add(batch);
                }
            }
        }

        public void ApplyQuality(int profile, bool reducedMotion)
        {
            quality = profile;
            foreach (var material in materials) material.SetFloat("_MotionEnabled", reducedMotion ? 0 : 1);
        }

        public int VisibleInstances()
        {
            int count = 0;
            foreach (var batch in batches) foreach (var chunk in batch.Chunks) for (int g = 0; g <= quality; g++) count += chunk.Groups[g].Count;
            return count;
        }

        void Update()
        {
            var camera = Camera.main;
            if (camera == null) return;
            Vector3 eye = camera.transform.position;
            foreach (var batch in batches)
            {
                float range = batch.Range != null && batch.Range.Length == 3 ? (float)batch.Range[quality] : 0;
                foreach (var chunk in batch.Chunks)
                {
                    if (range > 0 && batch.Small && Vector2.Distance(new Vector2(eye.x, eye.z), new Vector2(chunk.Center.x, chunk.Center.z)) > range + 23f) continue;
                    for (int g = 0; g <= quality; g++) Draw(batch, chunk.Groups[g]);
                }
            }
        }

        void Draw(Batch batch, List<Matrix4x4> matrices)
        {
            for (int start = 0; start < matrices.Count; start += BatchSize)
            {
                int count = Mathf.Min(BatchSize, matrices.Count - start);
                matrices.CopyTo(start, buffer, 0, count);
                for (int submesh = 0; submesh < batch.Mesh.subMeshCount; submesh++)
                {
                    var parameters = new RenderParams(batch.Materials[Mathf.Min(submesh, batch.Materials.Length - 1)])
                    {
                        shadowCastingMode = batch.Small || quality == 0 ? ShadowCastingMode.Off : ShadowCastingMode.On,
                        receiveShadows = true
                    };
                    Graphics.RenderMeshInstanced(parameters, batch.Mesh, submesh, buffer, count);
                }
            }
        }

        void OnDestroy()
        {
            foreach (var batch in batches) if (batch.Mesh != null) Destroy(batch.Mesh);
            foreach (var material in materials) if (material != null) Destroy(material);
        }
    }
}
