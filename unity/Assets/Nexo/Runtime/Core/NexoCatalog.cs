using System;
using System.Collections.Generic;

namespace Nexo.Core
{
    public sealed class WorldInfo
    {
        public string Id, Name, Ground, Dragon, Objective, Accent, Fog;
        public int Biome;
    }

    public sealed class ModelInfo
    {
        public string Id, Name, Category;
        public bool Skeletal;
        public List<string> Clips = new List<string>();
    }

    public sealed class AbilityInfo
    {
        public string Id, Name, Color;
        public int Mode;
        public double Duration, Cooldown;
    }

    public sealed class PatrolKind { public List<int> Biomes = new List<int>(); public string Model, Name; public double Scale; }

    /// <summary>Typed view of the shared catalogs in unreal/Content/Data (worlds, models, abilities, worldscale).</summary>
    public sealed class NexoCatalog
    {
        public readonly List<WorldInfo> Worlds = new List<WorldInfo>();
        public readonly List<ModelInfo> Models = new List<ModelInfo>();
        public readonly List<AbilityInfo> Abilities = new List<AbilityInfo>();
        public readonly List<string> Palettes = new List<string>();
        /// <summary>Primary, secondary and trim hex colors per palette (runtime recolors of existing meshes).</summary>
        public readonly List<string[]> PaletteColors = new List<string[]>();
        public Dictionary<string, object> Worldscale = new Dictionary<string, object>();
        public double[] Density = { .25, .6, 1 };
        public readonly Dictionary<string, double[]> Ranges = new Dictionary<string, double[]>();
        public readonly Dictionary<string, double[]> Colliders = new Dictionary<string, double[]>();
        public double ColliderRadius = 28;
        public readonly List<(double X, double Z)> PatrolHomes = new List<(double, double)>();
        public readonly List<PatrolKind> PatrolKinds = new List<PatrolKind>();
        public double PatrolAggro = 7, PatrolLeash = 14, PatrolWander = 3.5, PatrolRespawn = 45;

        public static NexoCatalog Load(string worlds, string models, string abilities, string worldscale, string skins = null)
        {
            var c = new NexoCatalog();
            foreach (object row in NexoJson.Obj(NexoJson.Parse(worlds)).Arr("worlds"))
            {
                var w = NexoJson.Obj(row);
                c.Worlds.Add(new WorldInfo { Id = w.Str("id"), Name = w.Str("name"), Ground = w.Str("ground"), Dragon = w.Str("dragon"),
                    Objective = w.Str("objective"), Accent = w.Str("accent", "#58f4ec"), Fog = w.Str("fog", "#84988b"), Biome = (int)w.Num("biome") });
            }
            foreach (object row in NexoJson.Obj(NexoJson.Parse(models)).Arr("models"))
            {
                var m = NexoJson.Obj(row);
                var info = new ModelInfo { Id = m.Str("id"), Name = m.Str("name"), Category = m.Str("category"), Skeletal = m.Bool("skeletal") };
                foreach (object clip in m.Arr("clips")) if (clip is string s) info.Clips.Add(s);
                c.Models.Add(info);
            }
            foreach (object row in NexoJson.Obj(NexoJson.Parse(abilities)).Arr("abilities"))
            {
                var a = NexoJson.Obj(row);
                c.Abilities.Add(new AbilityInfo { Id = a.Str("id"), Name = a.Str("name"), Color = a.Str("color", "#58f4ec"), Mode = (int)a.Num("mode"),
                    Duration = a.Num("duration", 1), Cooldown = a.Num("cooldown", 6) });
            }
            if (skins != null)
                foreach (object row in NexoJson.Obj(NexoJson.Parse(skins)).Arr("skins"))
                {
                    var skin = NexoJson.Obj(row); var palette = skin.Obj("palette");
                    c.Palettes.Add(skin.Str("id"));
                    c.PaletteColors.Add(new[] { palette.Str("primary", "#ffffff"), palette.Str("secondary", "#ffffff"), palette.Str("trim", "#ffffff") });
                }
            var data = NexoJson.Obj(NexoJson.Parse(worldscale));
            c.Worldscale = data;
            var density = data.Arr("densityByProfile");
            if (density.Count == 3) c.Density = new[] { (double)density[0], (double)density[1], (double)density[2] };
            foreach (var pair in data.Obj("rangesMetres")) c.Ranges[pair.Key] = Numbers(pair.Value);
            foreach (var pair in data.Obj("collidersMetres")) c.Colliders[pair.Key] = Numbers(pair.Value);
            c.ColliderRadius = data.Num("colliderRadiusMetres", 28);
            var patrol = data.Obj("patrol");
            foreach (object home in patrol.Arr("homes")) { var p = Numbers(home); c.PatrolHomes.Add((p[0], p[1])); }
            foreach (object row in patrol.Arr("kinds"))
            {
                var k = NexoJson.Obj(row);
                var kind = new PatrolKind { Model = k.Str("model"), Name = k.Str("name"), Scale = k.Num("scale", 1) };
                foreach (double biome in Numbers(k.Arr("biomes"))) kind.Biomes.Add((int)biome);
                c.PatrolKinds.Add(kind);
            }
            c.PatrolAggro = patrol.Num("aggroMetres", 7); c.PatrolLeash = patrol.Num("leashMetres", 14);
            c.PatrolWander = patrol.Num("wanderMetres", 3.5); c.PatrolRespawn = patrol.Num("respawnSeconds", 45);
            return c;
        }

        static double[] Numbers(object value)
        {
            var list = NexoJson.Arr(value);
            var result = new double[list.Count];
            for (int i = 0; i < list.Count; i++) result[i] = list[i] is double d ? d : 0;
            return result;
        }

        public ModelInfo Model(string id) => Models.Find(m => m.Id == id);
        public int WorldIndex(string id) => Worlds.FindIndex(w => w.Id == id);

        public PatrolKind PatrolKindFor(int biome)
        {
            foreach (var kind in PatrolKinds) if (kind.Biomes.Count == 0 || kind.Biomes.Contains(biome)) return kind;
            return PatrolKinds.Count > 0 ? PatrolKinds[PatrolKinds.Count - 1] : new PatrolKind { Model = "enemy-shardling", Name = "Splitterling", Scale = .85 };
        }

        public NexoFlora.Layout LayoutFor(int biome)
        {
            var d = Worldscale;
            var layout = new NexoFlora.Layout { Span = d.Num("spanMetres", 78) };
            foreach (object row in d.Arr("clearings"))
            {
                var c = NexoJson.Obj(row); var at = Numbers(c.Arr("at"));
                layout.Clearings.Add(new NexoFlora.Clearing { X = at[0], Z = at[1], Large = c.Num("large"), Small = c.Num("small") });
            }
            double homeClearing = d.Obj("patrol").Num("clearing", 4);
            foreach (var home in PatrolHomes) layout.Clearings.Add(new NexoFlora.Clearing { X = home.X, Z = home.Z, Large = homeClearing, Small = 0 });
            var trails = d.Obj("trails"); var from = Numbers(trails.Arr("from"));
            foreach (object to in trails.Arr("to"))
            {
                var t = Numbers(to);
                layout.Trails.Add(new NexoFlora.Trail { AX = from[0], AZ = from[1], BX = t[0], BZ = t[1], Large = trails.Num("large"), Small = trails.Num("small") });
            }
            string key = biome.ToString();
            if (d.Obj("landmarkBoxes").TryGetValue(key, out object box))
            {
                var b = Numbers(box);
                layout.Landmarks.Add(new NexoFlora.Box { X = b[0], Z = b[1], W = b[2], D = b[3] });
            }
            if (d.Obj("water").TryGetValue(key, out object water))
            {
                var w = NexoJson.Obj(water);
                layout.Liquid.Present = true;
                layout.Liquid.Level = w.Num("level");
                if (w.TryGetValue("lava", out object lava))
                {
                    var b = Numbers(lava);
                    layout.Liquid.LavaBox = true;
                    layout.Liquid.Lava = new NexoFlora.Box { X = b[0], Z = b[1], W = b[2], D = b[3] };
                }
            }
            return layout;
        }

        public List<NexoFlora.Entry> KitFor(string worldId, string accent)
        {
            var entries = new List<NexoFlora.Entry>();
            foreach (object row in Worldscale.Obj("kits").Arr(worldId))
            {
                var r = NexoJson.Obj(row);
                var e = new NexoFlora.Entry { Kind = r.Str("kind"), Count = Math.Max(0, Math.Min(20000, (int)r.Num("count"))),
                    Patch = r.Num("patch", -1), MinRadius = r.Num("min", 0), Height = r.Num("height", 1), Snow = r.Bool("snow"),
                    Solid = r.Bool("solid"), SmallCrystal = r.Bool("small"), Moss = r.Bool("moss"), Water = r.Str("water", "land") };
                foreach (object color in r.Arr("colors")) e.Colors.Add(NexoFlora.Hex(color as string == "accent" ? accent : color as string));
                string glow = r.Str("glow", null);
                if (glow != null) { e.HasGlow = true; e.Glow = NexoFlora.Hex(glow == "accent" ? accent : glow); }
                entries.Add(e);
            }
            return entries;
        }
    }
}
