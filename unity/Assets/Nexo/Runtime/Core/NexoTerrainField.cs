using System;
using System.IO;
using System.IO.Compression;

namespace Nexo.Core
{
    /// <summary>Shared region heightfields (scripts/generate-terrain.py), sampled exactly like
    /// godot/scripts/terrain_field.gd and unreal/.../NexoTerrainField.h.
    /// - Inner field: 1025 x 1025 samples over 2560 m around the Nexus clearing.
    /// - Outer field: 257 x 257 samples over 10240 m for the horizon; the inner field fades into it over its
    ///   last 100 m.
    /// - Masks: flow and sediment, 513 x 513.
    /// Godot metres (x, z), Y up.</summary>
    public sealed class NexoTerrainField
    {
        public int InnerN = 1025, OuterN = 257, MaskN = 513;
        public double InnerSpan = 2560.0, OuterSpan = 10240.0, Fade = 100.0;
        public double Min, Max = 1.0, Radius = 1000.0, WaterLevel = double.NaN;
        public string WaterKind = "none";
        public byte[] Bytes = Array.Empty<byte>();

        /// <summary>Reads Data/terrain/&lt;region&gt;.bin.gz with its terrain.json entry.</summary>
        public static NexoTerrainField Load(string gzPath, System.Collections.Generic.Dictionary<string, object> info)
        {
            var field = new NexoTerrainField { Min = info.Num("min"), Max = info.Num("max", 1) };
            var water = info.Obj("water");
            field.WaterKind = water.Str("kind", "none");
            if (water.TryGetValue("level", out object level) && level is double l) field.WaterLevel = l;
            using (var input = new GZipStream(File.OpenRead(gzPath), CompressionMode.Decompress))
            using (var buffer = new MemoryStream())
            {
                input.CopyTo(buffer);
                field.Bytes = buffer.ToArray();
            }
            return field;
        }

        public bool Valid => Bytes.Length == InnerN * InnerN * 2 + OuterN * OuterN * 2 + MaskN * MaskN * 2;

        double Raw(int high, int low, int k) => (Bytes[high + k] << 8) | Bytes[low + k];

        double Bilinear(double x, double z, double half, double cell, int n, int high, int low)
        {
            double fx = Math.Clamp((x + half) / cell, 0.0, n - 1.001), fz = Math.Clamp((z + half) / cell, 0.0, n - 1.001);
            int i = (int)fx, j = (int)fz;
            double u = fx - i, v = fz - j;
            int k = j * n + i;
            double a = Raw(high, low, k), b = Raw(high, low, k + 1), c = Raw(high, low, k + n), d = Raw(high, low, k + n + 1);
            return Min + (Max - Min) / 65535.0 * ((a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v);
        }

        double Inner(double x, double z) => Bilinear(x, z, InnerSpan * .5, InnerSpan / (InnerN - 1), InnerN, 0, InnerN * InnerN);

        double Outer(double x, double z)
        {
            int baseIndex = InnerN * InnerN * 2;
            return Bilinear(x, z, OuterSpan * .5, OuterSpan / (OuterN - 1), OuterN, baseIndex, baseIndex + OuterN * OuterN);
        }

        /// <summary>Ground height in metres at Godot (x, z).</summary>
        public double Height(double x, double z)
        {
            double half = InnerSpan * .5, edge = Math.Max(Math.Abs(x), Math.Abs(z));
            if (edge <= half - Fade) return Inner(x, z);
            double far = Outer(x, z);
            if (edge >= half) return far;
            double t = (edge - half + Fade) / Fade;
            return Inner(x, z) + (far - Inner(x, z)) * t * t * (3 - 2 * t);
        }

        public bool HasWater => WaterKind != "none" && !double.IsNaN(WaterLevel);
        public bool InLava(double x, double z) => WaterKind == "lava" && Height(x, z) < WaterLevel + .25;
        public bool Deep(double x, double z, double depth) => WaterKind == "water" && Height(x, z) < WaterLevel - depth;
    }
}
