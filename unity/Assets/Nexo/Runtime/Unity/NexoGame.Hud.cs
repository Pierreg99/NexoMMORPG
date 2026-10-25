using System.Linq;
using Nexo.Core;
using UnityEngine;

namespace Nexo.Unity
{
    public sealed partial class NexoGame
    {
        Vector2 menuScroll;
        GUIStyle box, label, small;

        void Styles()
        {
            if (box != null) return;
            box = new GUIStyle(GUI.skin.box) { alignment = TextAnchor.UpperLeft, fontSize = 15, wordWrap = true, padding = new RectOffset(12, 12, 10, 10) };
            label = new GUIStyle(GUI.skin.label) { fontSize = 15, wordWrap = true };
            small = new GUIStyle(GUI.skin.label) { fontSize = 12, alignment = TextAnchor.MiddleCenter };
            small.normal.textColor = new Color(1, .88f, .75f);
        }

        void OnGUI()
        {
            Styles();
            // A 1280 x 720 reference layout scaled to the screen height.
            float scale = Screen.height / 720f;
            GUI.matrix = Matrix4x4.Scale(new Vector3(scale, scale, 1));
            float width = Screen.width / scale;
            if (Error != null) { GUI.Box(new Rect(20, 20, width - 40, 90), "NEXO Unity\n" + Error, box); return; }
            if (loading || Catalog == null) { GUI.Box(new Rect(20, 20, 360, 50), "NEXO · Region wird geladen …", box); return; }
            if (Event.current.type == EventType.Layout) NexoInput.TouchMove = Vector2.zero;
            var state = Campaign.For(World.Id);
            int anchors = (state.Anchors & 1) + ((state.Anchors >> 1) & 1) + ((state.Anchors >> 2) & 1);
            var skill = Catalog.Abilities[SelectedSkill];
            float left = Cooldown(SelectedSkill);
            int level = Campaign.Level;
            string experience = level >= NexoRules.MaxLevel ? "max." : $"{Campaign.Xp} / {NexoRules.XpForLevel(level + 1)} EP";
            string hud = $"{World.Name}\n{(state.Claimed ? "Abgeschlossen" : $"Anker {anchors} / 3")} · Leben {Mathf.RoundToInt(Player.Health)} / {Campaign.MaxHealth:0} · Essenz {Campaign.Essence}\n" +
                $"Stufe {level} · {experience}\n{skill.Name} · {(left > 0 ? left.ToString("0.0") + " s" : "bereit")}\n\n{ObjectiveHint()}\n{Notice}";
            GUI.Box(new Rect(16, 16, 420, 190), hud, box);
            if (GUI.Button(new Rect(width - 136, 16, 120, 44), MenuOpen ? "Schließen" : "Menü")) { MenuOpen = !MenuOpen; NexoInput.Clear(); }
            var camera = Player.View;
            foreach (var creature in Guardians.Concat(Patrols))
            {
                if (creature == null || !creature.Alive || MenuOpen) continue;
                Vector3 head = creature.transform.position + Vector3.up * (creature.Boss ? 3 : 2);
                if (Vector3.Distance(head, camera.transform.position) > 28) continue;
                Vector3 screen = camera.WorldToScreenPoint(head);
                if (screen.z <= 0) continue;
                string text = creature.Patrol ? $"{creature.Label} · Stufe {creature.Level} · {Mathf.CeilToInt(creature.Health)}" : $"{creature.Label} · {Mathf.CeilToInt(creature.Health)}";
                GUI.Label(new Rect(screen.x / scale - 110, (Screen.height - screen.y) / scale - 12, 220, 24), text, small);
            }
            if (MenuOpen) Menu(width);
            else if (Application.isMobilePlatform) Touch(width);
        }

        string ObjectiveHint()
        {
            var objective = Objective();
            if (objective.Kind == "complete") return "Kampagne abgeschlossen · alle zwölf Regionen gesichert!";
            if (objective.Kind == "travel") return "Weiter nach " + Catalog.Worlds[Campaign.NextCampaignWorld()].Name + " · Kampagnenjournal im Menü";
            float distance = Vector3.Distance(Player.transform.position, objective.Position);
            string action = objective.Kind == "boss" ? "Nexus-Wächter besiegen · Q" : objective.Kind == "portal" ? "Portal abschließen · E"
                : objective.Kind == "anchor" ? $"Anker {objective.Index + 1} aktivieren · E" : $"Wächter {objective.Index + 1} besiegen · Q";
            return $"{action} · {distance:0} m";
        }

        void Menu(float width)
        {
            var area = new Rect(width - 476, 70, 460, 620);
            GUI.Box(area, "");
            GUILayout.BeginArea(new Rect(area.x + 12, area.y + 10, area.width - 24, area.height - 20));
            menuScroll = GUILayout.BeginScrollView(menuScroll);
            int completed = Catalog.Worlds.Count(w => Campaign.Progress.TryGetValue(w.Id, out var p) && p.Claimed);
            GUILayout.Label($"KAMPAGNE · {completed} / {Catalog.Worlds.Count} REGIONEN\n{World.Objective}", label);
            for (int i = 0; i < Catalog.Worlds.Count; i++)
            {
                var w = Catalog.Worlds[i];
                var p = Campaign.For(w.Id);
                int count = (p.Anchors & 1) + ((p.Anchors >> 1) & 1) + ((p.Anchors >> 2) & 1);
                bool locked = !Campaign.CanEnter(i);
                string status = p.Claimed ? "abgeschlossen" : locked ? "gesperrt · drei Dimensionen abschließen" : $"{count} / 3 Anker";
                GUI.enabled = !locked && i != Campaign.World;
                if (GUILayout.Button((i == Campaign.World ? "● " : "") + (p.Claimed ? "✓ " : "") + w.Name + " · " + status)) { SwitchWorld(i); MenuOpen = false; }
                GUI.enabled = true;
            }
            int next = Campaign.NextCampaignWorld();
            GUI.enabled = next >= 0 && next != Campaign.World;
            if (GUILayout.Button(next < 0 ? "Alle Regionen abgeschlossen" : "Nächstes Ziel: " + Catalog.Worlds[next].Name)) { SwitchWorld(next); MenuOpen = false; }
            GUI.enabled = true;
            GUILayout.Space(8);
            var avatars = Catalog.Models.Where(m => m.Category == "avatar").ToList();
            int avatar = avatars.FindIndex(a => a.Id == Campaign.Avatar);
            if (GUILayout.Button("Reisender: " + Campaign.Avatar + " ▸"))
            {
                Campaign.Avatar = avatars[(avatar + 1) % avatars.Count].Id;
                _ = ApplyAvatar();
                Save();
            }
            GUILayout.BeginHorizontal();
            GUILayout.Label("Farbe: " + (Campaign.Palette < 0 ? "Original" : Catalog.Palettes[Campaign.Palette]), label);
            if (GUILayout.Button("◂", GUILayout.Width(44))) { Campaign.Palette = Mathf.Max(-1, Campaign.Palette - 1); _ = ApplyAvatar(); Save(); }
            if (GUILayout.Button("▸", GUILayout.Width(44))) { Campaign.Palette = Mathf.Min(Catalog.Palettes.Count - 1, Campaign.Palette + 1); _ = ApplyAvatar(); Save(); }
            GUILayout.EndHorizontal();
            if (GUILayout.Button("Fähigkeit (Q): " + Catalog.Abilities[SelectedSkill].Name + " ▸")) SelectedSkill = (SelectedSkill + 1) % Catalog.Abilities.Count;
            GUILayout.BeginHorizontal();
            string[] profiles = { "Performance", "Balanced", "Cinematic" };
            for (int q = 0; q < 3; q++)
                if (GUILayout.Toggle(Campaign.Quality == q, profiles[q], "Button") && Campaign.Quality != q) { Campaign.Quality = q; ApplyQuality(); }
            GUILayout.EndHorizontal();
            bool still = GUILayout.Toggle(Campaign.ReducedMotion, "Weniger Umgebungsbewegung");
            if (still != Campaign.ReducedMotion) { Campaign.ReducedMotion = still; ApplyQuality(); }
            GUILayout.Space(8);
            GUILayout.Label("INVENTAR", label);
            foreach (var item in Catalog.Models.Where(m => m.Category == "item"))
            {
                Campaign.Inventory.TryGetValue(item.Id, out int count);
                if (count < 1) continue;
                GUILayout.BeginHorizontal();
                GUILayout.Label($"{ItemLabel(item.Id)} · {count}", label);
                if ((item.Id == "item-potion" || item.Id == "item-food") && GUILayout.Button("Benutzen", GUILayout.Width(110))) UseItem(item.Id);
                GUILayout.EndHorizontal();
            }
            GUILayout.Label($"Flora: {(flora != null ? flora.VisibleInstances() : 0)} sichtbare Objekte · {(flora != null ? flora.Blockers : 0)} Hindernisse", label);
            GUILayout.EndScrollView();
            GUILayout.EndArea();
        }

        void Touch(float width)
        {
            // IMGUI repeat buttons act as held directions; single-touch only (see unity/README.md).
            float y = 720 - 230;
            if (GUI.RepeatButton(new Rect(90, y, 80, 70), "▲")) NexoInput.TouchMove.y = 1;
            if (GUI.RepeatButton(new Rect(90, y + 150, 80, 70), "▼")) NexoInput.TouchMove.y = -1;
            if (GUI.RepeatButton(new Rect(10, y + 75, 80, 70), "◀")) NexoInput.TouchMove.x = -1;
            if (GUI.RepeatButton(new Rect(170, y + 75, 80, 70), "▶")) NexoInput.TouchMove.x = 1;
            NexoInput.TouchSprint = GUI.Toggle(new Rect(260, y + 160, 90, 60), NexoInput.TouchSprint, "Sprint", "Button");
            string[] actions = { "jump", "interact", "cast", "dash", "shield" };
            string[] labels = { "Sprung", "E", "Q", "1", "2" };
            for (int i = 0; i < actions.Length; i++)
                if (GUI.Button(new Rect(width - 100 - (i % 3) * 96, 720 - 90 - (i / 3) * 86, 86, 76), labels[i])) NexoInput.Press(actions[i]);
        }
    }
}
