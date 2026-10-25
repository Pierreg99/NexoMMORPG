using System.Collections.Generic;
using System.IO;
using System.Threading.Tasks;
using Nexo.Core;
using UnityEngine;

namespace Nexo.Unity
{
    /// <summary>Unity client entry point. Loads the shared catalogs and the v1 save, builds the selected region and
    /// runs movement, abilities, guardians, patrols, anchors and the portal. Works in any scene: a bootstrap creates
    /// the game object automatically.</summary>
    public sealed partial class NexoGame : MonoBehaviour
    {
        public static readonly Vector2[] Anchors = { new Vector2(6, 5), new Vector2(14, -7), new Vector2(-9, -10) };
        public static readonly Vector2 Portal = new Vector2(16, 0), Camp = new Vector2(-6, 0);

        public NexoCatalog Catalog { get; private set; }
        public NexoCampaign Campaign { get; private set; }
        public WorldInfo World => Catalog.Worlds[Campaign.World];
        public NexoPlayer Player { get; private set; }
        public readonly List<NexoCreature> Guardians = new List<NexoCreature>();
        public readonly List<NexoCreature> Patrols = new List<NexoCreature>();
        public string Notice = "WASD / Touch · E: Anker · Q: Fähigkeit · rechte Maustaste: Kamera";
        public string Error;
        public bool MenuOpen;
        public int SelectedSkill;
        public float Clock;
        readonly Dictionary<string, float> cooldowns = new Dictionary<string, float>();
        readonly System.Random wander = new System.Random(4049);
        bool loading = true;
        float respawnAt = -1;
        string SavePath => Path.Combine(Application.persistentDataPath, "nexo_progress_v1.json");

        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
        static void Bootstrap()
        {
            if (FindAnyObjectByType<NexoGame>() == null) new GameObject("NEXO").AddComponent<NexoGame>();
        }

        async void Start()
        {
            Application.targetFrameRate = 60;
            string worlds = await NexoAssets.Text("Data/worlds.json"), models = await NexoAssets.Text("Data/models.json");
            string abilities = await NexoAssets.Text("Data/abilities.json"), worldscale = await NexoAssets.Text("Data/worldscale.json");
            string skins = await NexoAssets.Text("Data/skins.json");
            if (worlds == null || models == null || abilities == null || worldscale == null || skins == null)
            {
                Error = "Gemeinsame Daten fehlen. Führe im Repository `python3 scripts/prepare-unity-assets.py` aus.";
                return;
            }
            Catalog = NexoCatalog.Load(worlds, models, abilities, worldscale, skins);
            Campaign = new NexoCampaign(Catalog) { Quality = Application.isMobilePlatform ? 0 : 1 };
            if (File.Exists(SavePath))
            {
                try { Campaign.Load(File.ReadAllText(SavePath)); }
                catch (System.Exception error) { Debug.LogWarning("NEXO save ignored: " + error.Message); }
            }
            Player = new GameObject("Player").AddComponent<NexoPlayer>();
            Player.Game = this;
            Player.Health = (float)Campaign.MaxHealth;
            await ApplyAvatar();
            await BuildWorld();
            loading = false;
        }

        public void Save()
        {
            if (Campaign == null) return;
            try { File.WriteAllText(SavePath, Campaign.Serialize()); }
            catch (IOException error) { Debug.LogWarning("NEXO save failed: " + error.Message); }
        }

        public async Task ApplyAvatar()
        {
            if (Player.Model != null) Destroy(Player.Model);
            Player.Model = await NexoAssets.Model(Campaign.Avatar, Player.transform);
            if (Player.Model == null) { Player.Model = Fallback(Player.transform, new Color(.3f, .8f, .8f)); return; }
            ApplyPalette(Player.Model);
        }

        void ApplyPalette(GameObject model)
        {
            if (Campaign.Palette < 0 || Campaign.Palette >= Catalog.PaletteColors.Count) return;
            string[] palette = Catalog.PaletteColors[Campaign.Palette];
            foreach (var renderer in model.GetComponentsInChildren<Renderer>())
                foreach (var material in renderer.materials)
                {
                    string slot = material.name.ToLowerInvariant();
                    if (slot.Contains("skin") || slot.Contains("leather") || slot.Contains("boot")) continue;
                    string hex = slot.Contains("cloth") || slot.Contains("fabric") || slot.Contains("mantle") ? palette[1] : slot.Contains("gold") || slot.Contains("trim") ? palette[2] : palette[0];
                    if (!ColorUtility.TryParseHtmlString(hex, out Color color)) continue;
                    if (material.HasProperty("baseColorFactor")) material.SetColor("baseColorFactor", color);
                    else material.color = color;
                }
        }

        public static GameObject Fallback(Transform parent, Color color)
        {
            // Visible stand-in when a staged GLB is missing; the HUD reports the staging step.
            var capsule = GameObject.CreatePrimitive(PrimitiveType.Capsule);
            Destroy(capsule.GetComponent<Collider>());
            capsule.transform.SetParent(parent, false);
            capsule.transform.localPosition = Vector3.up * .9f;
            capsule.GetComponent<Renderer>().material.color = color;
            return capsule;
        }

        public bool SwitchWorld(int index)
        {
            if (building) { Notice = "Die Region wird noch aufgebaut."; return false; }
            if (!Campaign.CanEnter(index))
            {
                Notice = "Endworld: Schließe Hyper Dimension, Quantum Realms und Devil Haze Sky ab.";
                return false;
            }
            Campaign.World = index;
            Save();
            _ = BuildWorld();
            return true;
        }

        void Update()
        {
            if (loading || building || Player == null) return;
            float dt = Mathf.Min(Time.deltaTime, .1f);
            Clock += dt;
            if (NexoInput.Menu()) { MenuOpen = !MenuOpen; NexoInput.Clear(); }
            if (respawnAt > 0 && Clock >= respawnAt) Respawn();
            Player.Tick(dt, Clock, MenuOpen);
            if (!MenuOpen)
            {
                foreach (var creature in Guardians) if (creature != null) creature.Tick(dt, Clock, Player, (float)wander.NextDouble());
                foreach (var creature in Patrols) if (creature != null) creature.Tick(dt, Clock, Player, (float)wander.NextDouble());
                if (NexoInput.Interact()) Interact();
                if (NexoInput.Cast()) Cast(SelectedSkill);
                if (NexoInput.Dash()) Cast(FindMode(4));
                if (NexoInput.Shield()) Cast(FindMode(2));
            }
            AnimateWorld(dt);
        }

        int FindMode(int mode) => Catalog.Abilities.FindIndex(a => a.Mode == mode);

        public void PlayerDefeated()
        {
            if (respawnAt < 0) respawnAt = Clock + 1.5f;
        }

        void Respawn()
        {
            respawnAt = -1;
            Player.Health = (float)Campaign.MaxHealth;
            Player.Teleport(Ground(Camp) + Vector3.up * .3f);
            Notice = "Du bist zum Expeditionslager zurückgekehrt. Dein Fortschritt bleibt erhalten.";
        }

        public Vector3 Ground(Vector2 at) => new Vector3(at.x, (float)NexoRules.Height(World.Biome, at.x, at.y), at.y);

        void Interact()
        {
            Vector3 p = Player.transform.position;
            for (int i = 0; i < Anchors.Length; i++)
            {
                float distance = Vector3.Distance(p, Ground(Anchors[i]));
                if (distance > 2.5f) continue;
                switch (Campaign.ActivateAnchor(Campaign.World, i, distance, out string item))
                {
                    case AnchorResult.GuardianAlive: Notice = "Besiege zuerst den Wächter dieses Ankers mit Q."; return;
                    case AnchorResult.AlreadyActive: Notice = "Diesen Anker hast du bereits aktiviert."; return;
                    case AnchorResult.Activated: Notice = "Anker aktiviert · " + ItemLabel(item) + " aufgenommen."; Save(); return;
                }
            }
            float portal = Vector3.Distance(p, Ground(Portal));
            if (portal <= 3)
            {
                switch (Campaign.ClaimPortal(Campaign.World, portal))
                {
                    case PortalResult.BossAlive: Notice = "Besiege zuerst den Nexus-Wächter."; break;
                    case PortalResult.Incomplete: Notice = "Aktiviere drei Anker. Gebietsbelohnungen gibt es einmalig."; break;
                    case PortalResult.Claimed: Notice = "Gebiet abgeschlossen · +50 Nexus-Essenz! Wähle dein nächstes Ziel im Menü."; Save(); break;
                }
                return;
            }
            Notice = "Gehe zu einem Resonanzanker oder zum leuchtenden Portal. E aktiviert das Ziel in deiner Nähe.";
        }

        public bool Cast(int index)
        {
            if (MenuOpen || Player.Health <= 0 || index < 0 || index >= Catalog.Abilities.Count) return false;
            var skill = Catalog.Abilities[index];
            cooldowns.TryGetValue(skill.Id, out float readyAt);
            if (!NexoRules.CanCast(Clock, readyAt)) { Notice = "Die Fähigkeit lädt noch auf."; return false; }
            cooldowns[skill.Id] = Clock + (float)skill.Cooldown;
            if (skill.Mode == 2) Player.ShieldUntil = Clock + (float)skill.Duration;
            if (skill.Mode == 4 || skill.Mode == 6) Player.Dash(Clock);
            int levelBefore = Campaign.Level;
            float damage = NexoRules.AbilityDamage[skill.Mode] * (float)NexoRules.DamageScale(Campaign.Level);
            float radius = (float)NexoRules.AbilityRadius(skill.Mode);
            float root = skill.Mode == 3 ? 4 : skill.Mode == 7 ? 1 : 0;
            if (damage > 0)
            {
                foreach (var guardian in Guardians)
                {
                    if (guardian == null || !guardian.Alive || Vector3.Distance(guardian.transform.position, Player.transform.position) > radius) continue;
                    guardian.Hit(damage, root, Clock);
                    // Guardian loot and experience are recorded once, at the moment of defeat.
                    if (!guardian.Alive && Campaign.DefeatGuardian(World.Id, guardian.Anchor, guardian.Boss)) Save();
                }
                foreach (var patrol in Patrols)
                {
                    if (patrol == null || !patrol.Alive || Vector3.Distance(patrol.transform.position, Player.transform.position) > radius) continue;
                    patrol.Hit(damage, root, Clock);
                    // Patrols grant experience only; inventory and essence remain campaign rewards.
                    if (!patrol.Alive) { Campaign.GrantXp(NexoRules.PatrolReward(Campaign.World)); Save(); }
                }
            }
            SpawnEffect(Player.transform.position, skill, radius);
            Notice = skill.Name;
            if (Campaign.Level > levelBefore)
            {
                Player.Health = (float)Campaign.MaxHealth;
                Notice = $"Stufe {Campaign.Level} erreicht · mehr Leben und Fähigkeitsschaden";
            }
            return true;
        }

        public float Cooldown(int index) =>
            index >= 0 && index < Catalog.Abilities.Count && cooldowns.TryGetValue(Catalog.Abilities[index].Id, out float ready) ? Mathf.Max(0, ready - Clock) : 0;

        public static string ItemLabel(string id) => string.IsNullOrEmpty(id) ? "" : char.ToUpperInvariant(id.Replace("item-", "")[0]) + id.Replace("item-", "").Substring(1);

        public void UseItem(string id)
        {
            Campaign.Inventory.TryGetValue(id, out int count);
            if ((id != "item-potion" && id != "item-food") || count < 1 || Player.Health >= Campaign.MaxHealth)
            {
                Notice = "Nahrung und Tränke heilen, wenn dir Leben fehlt.";
                return;
            }
            Campaign.Inventory[id] = count - 1;
            Player.Health = Mathf.Min((float)Campaign.MaxHealth, Player.Health + 40);
            Notice = "+40 Leben";
            Save();
        }

        /// <summary>Nearest open objective: living guardian, inactive anchor, Endworld boss, then the portal.</summary>
        public (string Kind, Vector3 Position, int Index) Objective()
        {
            var state = Campaign.For(World.Id);
            if (state.Claimed) return (Campaign.NextCampaignWorld() < 0 ? "complete" : "travel", Vector3.zero, -1);
            float best = float.MaxValue;
            (string, Vector3, int) result = ("", Vector3.zero, -1);
            for (int i = 0; i < Anchors.Length; i++)
            {
                if ((state.Anchors & (1 << i)) != 0) continue;
                var guardian = Guardians.Find(g => g != null && g.Anchor == i && !g.Boss);
                bool guarded = guardian != null && guardian.Alive;
                Vector3 position = guarded ? guardian.transform.position : Ground(Anchors[i]);
                float distance = Vector3.Distance(Player.transform.position, position);
                if (distance < best) { best = distance; result = (guarded ? "guardian" : "anchor", position, i); }
            }
            if (result.Item1 != "") return result;
            var boss = Guardians.Find(g => g != null && g.Boss && g.Alive);
            if (boss != null) return ("boss", boss.transform.position, 3);
            return ("portal", Ground(Portal), -1);
        }
    }
}
