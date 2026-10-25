using System;
using System.Collections.Generic;

namespace Nexo.Core
{
    public sealed class RegionProgress
    {
        public int Anchors, Defeated;
        public bool Claimed, BossDefeated;
    }

    public enum AnchorResult { Activated, GuardianAlive, AlreadyActive, OutOfReach }
    public enum PortalResult { Claimed, BossAlive, Incomplete }

    /// <summary>Local campaign state with once-only rewards, the Endworld gate and experience. The save is the
    /// Godot client's v1 JSON format, so the same rules and migration apply to both clients.</summary>
    public sealed class NexoCampaign
    {
        public static readonly string[] Dimensions = { "hyper-dimension", "quantum-realms", "devil-haze-sky" };
        public readonly Dictionary<string, RegionProgress> Progress = new Dictionary<string, RegionProgress>();
        public readonly Dictionary<string, int> Inventory = new Dictionary<string, int>();
        public int Essence, Xp, World, Palette = -1, Quality = 1;
        public string Avatar = "nexus-scout-full-pilot", Equipped = "", ClassStyle = "Scout";
        public bool ReducedMotion;
        readonly NexoCatalog catalog;
        readonly List<string> items = new List<string>();

        public NexoCampaign(NexoCatalog catalog)
        {
            this.catalog = catalog;
            foreach (var model in catalog.Models) if (model.Category == "item") items.Add(model.Id);
        }

        public int Level => NexoRules.LevelForXp(Xp);
        public double MaxHealth => NexoRules.MaxHealth(Level);

        public RegionProgress For(string id)
        {
            if (!Progress.TryGetValue(id, out var p)) Progress[id] = p = new RegionProgress();
            return p;
        }

        public bool EndworldUnlocked()
        {
            foreach (string id in Dimensions) if (!(Progress.TryGetValue(id, out var p) && p.Claimed)) return false;
            return true;
        }

        public bool CanEnter(int index) => index >= 0 && index < catalog.Worlds.Count && (catalog.Worlds[index].Id != "endworld" || EndworldUnlocked());

        public int NextCampaignWorld()
        {
            for (int i = 0; i < catalog.Worlds.Count; i++)
            {
                string id = catalog.Worlds[i].Id;
                if (Progress.TryGetValue(id, out var p) && p.Claimed) continue;
                if (id == "endworld" && !EndworldUnlocked()) continue;
                return i;
            }
            return -1;
        }

        void Give(string id)
        {
            Inventory.TryGetValue(id, out int count);
            Inventory[id] = Math.Min(999, count + 1);
        }

        /// <summary>Returns true when the level increased.</summary>
        public bool GrantXp(int amount)
        {
            if (amount <= 0) return false;
            int before = Level;
            Xp = Math.Min(Xp + amount, NexoRules.XpForLevel(NexoRules.MaxLevel));
            return Level > before;
        }

        /// <summary>Records a defeated guardian (anchor 0-2) or the Endworld boss once, with loot and experience.</summary>
        public bool DefeatGuardian(string worldId, int anchor, bool boss)
        {
            var p = For(worldId);
            if (boss)
            {
                if (p.BossDefeated) return false;
                p.BossDefeated = true;
                Give("item-artifact");
                GrantXp(NexoRules.BossReward);
                return true;
            }
            if (anchor < 0 || anchor > 2 || (p.Defeated & (1 << anchor)) != 0) return false;
            p.Defeated |= 1 << anchor;
            Give("item-crystal");
            GrantXp(NexoRules.GuardianReward);
            return true;
        }

        public bool GuardianDefeated(string worldId, int anchor) => (For(worldId).Defeated & (1 << anchor)) != 0;

        public AnchorResult ActivateAnchor(int worldIndex, int anchor, double distance, out string item)
        {
            item = null;
            string id = catalog.Worlds[worldIndex].Id;
            var p = For(id);
            if (distance > 2.5) return AnchorResult.OutOfReach;
            if ((p.Defeated & (1 << anchor)) == 0 && (p.Anchors & (1 << anchor)) == 0) return AnchorResult.GuardianAlive;
            if (!NexoRules.Activate(p, anchor, distance)) return AnchorResult.AlreadyActive;
            if (items.Count > 0) { item = items[(anchor + worldIndex * 3) % items.Count]; Give(item); }
            return AnchorResult.Activated;
        }

        public PortalResult ClaimPortal(int worldIndex, double distance)
        {
            var world = catalog.Worlds[worldIndex];
            var p = For(world.Id);
            if (world.Id == "endworld" && !p.BossDefeated) return PortalResult.BossAlive;
            if (!NexoRules.Claim(p, distance)) return PortalResult.Incomplete;
            Essence += 50;
            return PortalResult.Claimed;
        }

        public string Serialize()
        {
            var progress = new Dictionary<string, object>();
            foreach (var pair in Progress)
                progress[pair.Key] = new Dictionary<string, object> { ["anchors"] = pair.Value.Anchors, ["claimed"] = pair.Value.Claimed,
                    ["defeated"] = pair.Value.Defeated, ["boss_defeated"] = pair.Value.BossDefeated };
            var inventory = new Dictionary<string, object>();
            foreach (var pair in Inventory) inventory[pair.Key] = pair.Value;
            return NexoJson.Write(new Dictionary<string, object> { ["version"] = 1, ["world"] = World, ["avatar"] = Avatar, ["palette"] = Palette,
                ["class_style"] = ClassStyle, ["progress"] = progress, ["inventory"] = inventory, ["essence"] = Essence, ["xp"] = Xp,
                ["quality"] = Quality, ["reduced_motion"] = ReducedMotion, ["equipped"] = Equipped });
        }

        /// <summary>Loads a v1 save; essence is re-derived from genuine region claims so it can never be duplicated.</summary>
        public void Load(string text)
        {
            if (!(NexoJson.Parse(text) is Dictionary<string, object> data) || (int)data.Num("version") != 1) return;
            Progress.Clear(); Inventory.Clear(); Essence = 0;
            string avatar = data.Str("avatar");
            if (catalog.Model(avatar)?.Category == "avatar") Avatar = avatar;
            Palette = Math.Max(-1, Math.Min(catalog.Palettes.Count - 1, (int)data.Num("palette", -1)));
            ClassStyle = data.Str("class_style", "Scout");
            World = Math.Max(0, Math.Min(catalog.Worlds.Count - 1, (int)data.Num("world")));
            Quality = Math.Max(0, Math.Min(2, (int)data.Num("quality", Quality)));
            ReducedMotion = data.Bool("reduced_motion");
            var saved = data.Obj("progress");
            foreach (var world in catalog.Worlds)
            {
                if (!saved.TryGetValue(world.Id, out object raw) || !(raw is Dictionary<string, object> s)) continue;
                int anchors = (int)s.Num("anchors") & 7;
                bool claimed = s.Bool("claimed") && anchors == 7;
                Progress[world.Id] = new RegionProgress { Anchors = anchors, Claimed = claimed, Defeated = ((int)s.Num("defeated") | anchors) & 7,
                    BossDefeated = s.Bool("boss_defeated") || (world.Id == "endworld" && claimed) };
                if (claimed) Essence += 50;
            }
            var inventory = data.Obj("inventory");
            foreach (string item in items)
            {
                int count = Math.Max(0, Math.Min(999, (int)inventory.Num(item)));
                if (count > 0) Inventory[item] = count;
            }
            string equipped = data.Str("equipped");
            Equipped = Inventory.ContainsKey(equipped) ? equipped : "";
            Xp = Math.Max(0, Math.Min(NexoRules.XpForLevel(NexoRules.MaxLevel), (int)data.Num("xp")));
            if (catalog.Worlds[World].Id == "endworld" && !EndworldUnlocked()) World = 0;
        }
    }
}
