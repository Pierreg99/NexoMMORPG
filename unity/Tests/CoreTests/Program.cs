using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using Nexo.Core;

// Checks of the Unity client's engine-independent core with plain .NET:
// native C++ parity, the real shared catalogs, Worldscale scatter rules and a complete scripted campaign.
static class Program
{
    static readonly List<string> Failures = new List<string>();
    static int checks;

    static void Check(bool condition, string message)
    {
        checks++;
        if (!condition) { Failures.Add(message); Console.Error.WriteLine("FAIL " + message); }
    }

    static bool Near(double a, double b) => Math.Abs(a - b) <= 1e-9 * Math.Max(1, Math.Abs(b));
    static double D(string s) => double.Parse(s, CultureInfo.InvariantCulture);

    static int Main(string[] args)
    {
        string data = "../../../unreal/Content/Data", parity = null, report = null;
        for (int i = 0; i + 1 < args.Length; i += 2)
        {
            if (args[i] == "--data") data = args[i + 1];
            if (args[i] == "--parity") parity = args[i + 1];
            if (args[i] == "--report") report = args[i + 1];
        }
        var summary = new Dictionary<string, object>();
        if (parity != null) Parity(parity, summary);
        var catalog = NexoCatalog.Load(File.ReadAllText(Path.Combine(data, "worlds.json")), File.ReadAllText(Path.Combine(data, "models.json")),
            File.ReadAllText(Path.Combine(data, "abilities.json")), File.ReadAllText(Path.Combine(data, "worldscale.json")), File.ReadAllText(Path.Combine(data, "skins.json")));
        Catalogs(catalog, summary);
        Worldscale(catalog, summary);
        Campaign(catalog, summary);
        Terrain(data, summary);
        Json();
        summary["status"] = Failures.Count == 0 ? "pass" : "fail";
        summary["checks"] = checks;
        summary["failures"] = Failures;
        summary["scope"] = "Unity client core compiled and executed with .NET 8 (C# 9): native C++ geometry/rules parity, shared catalogs, Worldscale scatter and a scripted twelve-region campaign with save/load. No Unity Editor, rendering, physics or device run.";
        if (report != null) File.WriteAllText(report, NexoJson.Write(summary));
        Console.WriteLine((Failures.Count == 0 ? "PASS" : "FAIL") + $" Unity core: {checks} checks, {Failures.Count} failures");
        return Failures.Count == 0 ? 0 : 1;
    }

    static void Parity(string path, Dictionary<string, object> summary)
    {
        int heights = 0, vertices = 0, models = 0, instances = 0;
        var lines = File.ReadAllLines(path);
        for (int i = 0; i < lines.Length; i++)
        {
            var p = lines[i].Split(' ');
            if (p[0] == "H")
            {
                int biome = int.Parse(p[1]), x = int.Parse(p[2]), z = int.Parse(p[3]);
                Check(Near(NexoRules.Height(biome, x * 1.3, z * 1.1), D(p[4])), $"height parity {biome} {x} {z}");
                heights++;
            }
            else if (p[0] == "X")
            {
                int level = int.Parse(p[1]);
                Check(NexoRules.XpForLevel(level) == int.Parse(p[2]) && Near(NexoRules.MaxHealth(level), D(p[3])) && Near(NexoRules.DamageScale(level), D(p[4])), "experience parity " + level);
            }
            else if (p[0] == "M")
            {
                var e = new NexoFlora.Entry { Kind = p[1], Colors = { NexoFlora.Hex("#6a5039"), NexoFlora.Hex("#4a6e2d"), NexoFlora.Hex("#58f4ec") }, Snow = p[2] == "977" };
                var model = NexoFlora.Build(e, uint.Parse(p[2]), int.Parse(p[3]));
                int primary = int.Parse(p[4]), canopy = int.Parse(p[5]);
                bool counts = model.Primary.Vertices.Count == primary && model.Canopy.Vertices.Count == canopy;
                Check(counts, $"vertex count parity {p[1]} seed {p[2]} variant {p[3]}: {model.Primary.Vertices.Count}/{model.Canopy.Vertices.Count} vs {primary}/{canopy}");
                var all = new List<NexoFlora.Vertex>(model.Primary.Vertices);
                all.AddRange(model.Canopy.Vertices);
                bool same = counts;
                for (int v = 0; v < primary + canopy; v++)
                {
                    var q = lines[++i].Split(' ');
                    if (!counts) continue;
                    var x = all[v];
                    same &= Near(x.P.X, D(q[1])) && Near(x.P.Y, D(q[2])) && Near(x.P.Z, D(q[3])) && Near(x.N.X, D(q[4])) && Near(x.N.Y, D(q[5])) && Near(x.N.Z, D(q[6]))
                        && Near(x.C.R, D(q[7])) && Near(x.C.G, D(q[8])) && Near(x.C.B, D(q[9]));
                    vertices++;
                }
                Check(same, $"vertex parity {p[1]} seed {p[2]} variant {p[3]}");
                models++;
            }
            else if (p[0] == "S")
            {
                string kind = p[1];
                int count = int.Parse(p[2]);
                var layout = new NexoFlora.Layout();
                layout.Clearings.AddRange(new[] { new NexoFlora.Clearing { X = -4.5, Z = 2, Large = 7.5, Small = 4 }, new NexoFlora.Clearing { X = 16, Z = 0, Large = 5, Small = 3 },
                    new NexoFlora.Clearing { X = 6, Z = 5, Large = 3.6, Small = 2 }, new NexoFlora.Clearing { X = 14, Z = -7, Large = 3.6, Small = 2 }, new NexoFlora.Clearing { X = -9, Z = -10, Large = 3.6, Small = 2 } });
                layout.Trails.Add(new NexoFlora.Trail { AX = -6, AZ = 0, BX = 6, BZ = 5, Large = 2.6, Small = .8 });
                layout.Trails.Add(new NexoFlora.Trail { AX = -6, AZ = 0, BX = 16, BZ = 0, Large = 2.6, Small = .8 });
                layout.Landmarks.Add(new NexoFlora.Box { X = 25, Z = -22, W = 22, D = 44 });
                var e = new NexoFlora.Entry { Kind = kind, Count = 300, Patch = kind == "grass" ? .45 : -1, MinRadius = kind == "broadleaf" ? 13 : 0 };
                var placed = NexoFlora.Scatter(e, layout, (x, z) => NexoRules.Height(0, x, z), new NexoFlora.Random(4242), NexoFlora.VariantCount(kind));
                Check(placed.Count == count, $"scatter count parity {kind}: {placed.Count} vs {count}");
                bool same = placed.Count == count;
                for (int k = 0; k < count; k++)
                {
                    var q = lines[++i].Split(' ');
                    if (!same) continue;
                    var s = placed[k];
                    same &= Near(s.X, D(q[1])) && Near(s.Y, D(q[2])) && Near(s.Z, D(q[3])) && Near(s.Yaw, D(q[4])) && Near(s.Scale, D(q[5])) && Near(s.Tilt, D(q[6])) && s.Variant == int.Parse(q[7]);
                    instances++;
                }
                Check(same, "scatter instance parity " + kind);
            }
        }
        summary["parity"] = new Dictionary<string, object> { ["heights"] = heights, ["models"] = models, ["vertices"] = vertices, ["scatterInstances"] = instances };
    }

    static void Catalogs(NexoCatalog c, Dictionary<string, object> summary)
    {
        Check(c.Worlds.Count == 12 && c.Abilities.Count == 9 && c.Palettes.Count == 100, "catalog counts");
        Check(c.Models.FindAll(m => m.Category == "avatar").Count == 4, "four avatars");
        Check(c.Worlds[c.Worlds.Count - 1].Id == "endworld", "Endworld is the final region");
        Check(c.PatrolHomes.Count == 5 && c.PatrolKinds.Count == 3, "patrol layout");
        foreach (var kind in c.PatrolKinds) Check(c.Model(kind.Model) != null, "patrol model exists " + kind.Model);
        foreach (var w in c.Worlds) Check(c.Model(w.Dragon) != null, "companion exists " + w.Id);
        summary["catalog"] = new Dictionary<string, object> { ["worlds"] = c.Worlds.Count, ["models"] = c.Models.Count, ["abilities"] = c.Abilities.Count };
    }

    static void Worldscale(NexoCatalog c, Dictionary<string, object> summary)
    {
        var rows = new List<object>();
        int total = 0;
        foreach (var w in c.Worlds)
        {
            var layout = c.LayoutFor(w.Biome);
            var kit = c.KitFor(w.Id, w.Accent);
            int placedTotal = 0, solids = 0, violations = 0;
            for (int index = 0; index < kit.Count; index++)
            {
                var e = kit[index];
                var placed = NexoFlora.Scatter(e, layout, (x, z) => NexoRules.Height(w.Biome, x, z), new NexoFlora.Random(50021u + (uint)c.WorldIndex(w.Id) * 811u + (uint)index * 7177u), NexoFlora.VariantCount(e.Kind));
                foreach (var p in placed)
                {
                    if (!NexoFlora.Clear(p.X, p.Z, layout, NexoFlora.IsSmall(e))) violations++;
                    if (NexoFlora.IsSolid(e) && Math.Sqrt(p.X * p.X + p.Z * p.Z) < c.ColliderRadius) solids++;
                }
                placedTotal += placed.Count;
                Check(NexoFlora.Build(e, 50021u + (uint)index * 131u, 0).Triangles > 0, $"{w.Id} {e.Kind} builds geometry");
            }
            Check(kit.Count >= 5 && placedTotal >= 900, $"{w.Id} has a populated kit ({placedTotal})");
            Check(violations == 0, $"{w.Id} keeps clearings and trails free");
            Check(solids >= 3, $"{w.Id} has blockers in the playable area");
            total += placedTotal;
            rows.Add(new Dictionary<string, object> { ["world"] = w.Id, ["instances"] = placedTotal, ["blockers"] = solids });
        }
        summary["worldscale"] = new Dictionary<string, object> { ["instances"] = total, ["worlds"] = rows };
    }

    static void Campaign(NexoCatalog c, Dictionary<string, object> summary)
    {
        var game = new NexoCampaign(c);
        Check(!game.CanEnter(11) && game.NextCampaignWorld() == 0, "fresh campaign starts in Auralis with Endworld locked");
        for (int world = 0; world < 12; world++)
        {
            string id = c.Worlds[world].Id;
            Check(game.CanEnter(world), "region accessible " + id);
            Check(game.ActivateAnchor(world, 0, 1, out _) == AnchorResult.GuardianAlive, "living guardian blocks its anchor " + id);
            for (int anchor = 0; anchor < 3; anchor++)
            {
                Check(game.DefeatGuardian(id, anchor, false) && !game.DefeatGuardian(id, anchor, false), "guardian loot only once " + id);
                Check(game.ActivateAnchor(world, anchor, 3, out _) == AnchorResult.OutOfReach, "anchor distance enforced");
                Check(game.ActivateAnchor(world, anchor, 2.5, out string item) == AnchorResult.Activated && item != null, "anchor activates " + id);
                Check(game.ActivateAnchor(world, anchor, 1, out _) == AnchorResult.AlreadyActive, "anchor reward only once " + id);
            }
            if (id == "endworld")
            {
                Check(game.ClaimPortal(world, 1) == PortalResult.BossAlive, "Endworld boss gates the portal");
                Check(game.DefeatGuardian(id, 3, true), "boss defeat recorded");
            }
            int essence = game.Essence;
            Check(game.ClaimPortal(world, 3.1) == PortalResult.Incomplete && game.ClaimPortal(world, 3) == PortalResult.Claimed && game.Essence == essence + 50, "portal claim grants fifty essence " + id);
            Check(game.ClaimPortal(world, 1) == PortalResult.Incomplete && game.Essence == essence + 50, "no duplicate claim " + id);
            if (world < 10) Check(!game.CanEnter(11), "Endworld stays locked until the three dimensions are claimed");
        }
        Check(game.Essence == 600 && game.NextCampaignWorld() == -1, "complete campaign yields exactly 600 essence");
        int expectedXp = 12 * 3 * NexoRules.GuardianReward + NexoRules.BossReward;
        Check(game.Xp == expectedXp && game.Level == NexoRules.LevelForXp(expectedXp), "guardian experience totals " + game.Xp);
        game.GrantXp(NexoRules.PatrolReward(7));
        var copy = new NexoCampaign(c);
        string saved = game.Serialize();
        copy.Load(saved);
        copy.Load(saved);
        Check(copy.Essence == 600 && copy.Xp == game.Xp && copy.Inventory.Count == game.Inventory.Count && copy.EndworldUnlocked(), "save/load restores progress without duplicating essence");
        // An older save without experience or defeat flags migrates like the Godot client.
        var legacy = NexoJson.Obj(NexoJson.Parse(saved));
        legacy.Remove("xp");
        foreach (var state in legacy.Obj("progress").Values) { var s = NexoJson.Obj(state); s.Remove("defeated"); s.Remove("boss_defeated"); }
        var old = new NexoCampaign(c);
        old.Load(NexoJson.Write(legacy));
        Check(old.Xp == 0 && old.Level == 1 && old.Essence == 600 && old.For("endworld").BossDefeated && old.For("auralis").Defeated == 7, "legacy v1 save migration");
        summary["campaign"] = new Dictionary<string, object> { ["essence"] = game.Essence, ["experience"] = game.Xp, ["level"] = game.Level };
    }

    /// <summary>Every region's shared heightfield matches the reference probes in terrain.json (1 mm).</summary>
    static void Terrain(string data, Dictionary<string, object> summary)
    {
        string metaPath = Path.Combine(data, "terrain.json");
        if (!File.Exists(metaPath)) return;
        var regions = NexoJson.Obj(NexoJson.Parse(File.ReadAllText(metaPath))).Obj("regions");
        int sampled = 0;
        foreach (var pair in regions)
        {
            var info = NexoJson.Obj(pair.Value);
            var field = NexoTerrainField.Load(Path.Combine(data, "terrain", pair.Key + ".bin.gz"), info);
            Check(field.Valid, "terrain payload size: " + pair.Key);
            if (!field.Valid) continue;
            foreach (var probe in info.Arr("probes"))
            {
                var p = NexoJson.Arr(probe);
                double x = (double)p[0], z = (double)p[1], h = (double)p[2];
                Check(Math.Abs(field.Height(x, z) - h) <= 1e-3, $"terrain probe {pair.Key} ({x}, {z})");
                sampled++;
            }
            Check(!field.Deep(-6, 0, .6) && !field.InLava(-6, 0), "the clearing stays dry: " + pair.Key);
        }
        summary["terrainProbes"] = sampled;
    }

    static void Json()
    {
        var value = NexoJson.Parse("{\"a\":[1,2.5,-3e2,true,false,null,\"x\\\"y\\u00e4\"],\"b\":{}}");
        var a = NexoJson.Obj(value).Arr("a");
        Check(a.Count == 7 && (double)a[2] == -300 && (string)a[6] == "x\"yä", "JSON reader handles numbers, literals and escapes");
        Check(NexoJson.Write(value) == "{\"a\":[1,2.5,-300,true,false,null,\"x\\\"yä\"],\"b\":{}}", "JSON writer round trip");
        bool rejected = false;
        try { NexoJson.Parse("{\"a\":1,}"); } catch (FormatException) { rejected = true; }
        Check(rejected, "invalid JSON is rejected");
    }
}
