#include "NexoOpenWorld.h"
#include <cassert>
#include <iostream>
#include <map>
// Portable open-world checks against godot/scripts/open_world_rules.gd and the Godot open-world report
// (docs/qa/hyperfuture-2026-10-25/open-world-test.json): radii, POI counts, determinism, loot, prices, quest.
int main()
{
    using namespace NexoOpenWorld;
    // Godot RandomNumberGenerator stream properties.
    {
        GodotRandom A(9001), B(9001), C(9002);
        for (int I = 0; I < 64; ++I) { assert(A.Randi() == B.Randi()); }
        bool Differs = false;
        for (int I = 0; I < 8; ++I) Differs = Differs || A.Randi() != C.Randi();
        assert(Differs);
        GodotRandom R(4111);
        for (int I = 0; I < 2000; ++I)
        {
            const float F = R.Randf(); assert(F >= 0.f && F <= 1.f);
            const int N = R.RandiRange(20, 55); assert(N >= 20 && N <= 55);
            const float G = R.RandfRange(324.f, 4761.f); assert(G >= 324.f && G <= 4761.f);
        }
        assert(R.RandiRange(7, 7) == 7);
    }
    // Explorable radius per biome from the Godot report: Frostspire 35, Tideglass 36, Celestial 28, others 72.
    const std::map<int, double> Radius{{0, 72}, {1, 35}, {2, 72}, {3, 36}, {4, 72}, {5, 72}, {6, 28}, {7, 72}, {8, 72}, {9, 72}, {10, 72}};
    for (const auto& [Biome, Expected] : Radius)
    {
        const double R = ExplorableRadius(Biome);
        assert(R >= CoreRadius && R <= MaxRadius);
        assert(R == ComputeExplorableRadius(Biome));
        if (R != Expected) std::cerr << "biome " << Biome << " radius " << R << " (Godot " << Expected << ")\n";
        assert(R == Expected);
    }
    // Layouts: worldscale.json patrol.homes and landmarkBoxes, worlds.json biomes.
    const std::vector<Vec2> Homes{{-14, 14}, {4, 18}, {-20, -4}, {18, 14}, {0, -20}};
    const int Biomes[12] = {0, 1, 2, 3, 0, 5, 4, 6, 7, 8, 9, 10};
    const std::vector<int> Counts{3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5};
    const std::map<int, Rect> Boxes{{2, {25, -22, 22, 44}}, {6, {25, -22, 22, 44}}, {7, {25, -22, 22, 44}}, {9, {25, -22, 22, 44}}, {10, {25, -22, 22, 44}}, {8, {23, -21, 24, 42}}};
    for (int World = 0; World < 12; ++World)
    {
        const int Biome = Biomes[World];
        const std::vector<Vec2> Used(Homes.begin(), Homes.begin() + Counts[static_cast<std::size_t>(World)]);
        std::vector<Rect> Box;
        if (Boxes.count(Biome)) Box.push_back(Boxes.at(Biome));
        const std::vector<Poi> A = Layout(Biome, World, Used, Box), B = Layout(Biome, World, Used, Box);
        assert(A.size() == B.size());
        std::map<PoiKind, int> Kinds;
        for (std::size_t I = 0; I < A.size(); ++I)
        {
            assert(A[I].Kind == B[I].Kind && A[I].Id == B[I].Id && A[I].At.X == B[I].At.X && A[I].At.Z == B[I].At.Z);
            ++Kinds[A[I].Kind];
            const Poi& P = A[I];
            assert(P.At.Length() <= ExplorableRadius(Biome) - 2.5 + 1e-4 && Walkable(Biome, P.At.X, P.At.Z) && !InLava(Biome, P.At.X, P.At.Z));
            if (P.Kind == PoiKind::Camp) assert(P.At.DistanceTo(CampAt) >= 13.5f);
        }
        // Counts from the Godot report: one camp (regions 0-3) or two, a camp chest each, three free chests, two stones.
        const int CampsExpected = World < 4 ? 1 : 2;
        assert(Kinds[PoiKind::Merchant] == 1 && Kinds[PoiKind::Quest] == 1);
        assert(Kinds[PoiKind::Camp] == CampsExpected && Kinds[PoiKind::Chest] == CampsExpected + 3 && Kinds[PoiKind::Shrine] == 2);
    }
    assert(CampGuards(0) == 2 && CampGuards(4) == 3 && CampMemberOffset(2, 2).Length() < 1.6f && CampMemberOffset(0, 2).Length() > 2.1f);
    // Loot, prices, gold, armor and the bounty quest.
    const auto None = [](const std::string&) { return 0; };
    const auto Owned = [](const std::string&) { return 1; };
    {
        const Loot A = ChestLoot(3, 1, None), B = ChestLoot(3, 1, None);
        assert(A.Gold == B.Gold && A.Items == B.Items);
        const Loot CampLoot = ChestLoot(2, 10, None);
        assert(CampLoot.Gold > 60 && CampLoot.Items.size() >= 1);
        for (int World = 0; World < 12; ++World) for (int Id = 0; Id < 12; ++Id)
        {
            const Loot L = ChestLoot(World, Id, Owned);
            assert(L.Gold >= 20 + World * 6 && L.Gold <= 55 + World * 6 + (Id >= 10 ? 60 : 0));
            int Total = 0; for (const auto& Item : L.Items) { Total += Item.second; assert(Item.first != "item-riftblade" && Item.first != "item-hellglaive"); }
            assert(Total >= 1 && Total <= (Id >= 10 ? 3 : 2));
        }
    }
    assert(SellPrice("item-potion") == 10 && SellPrice("item-food") == 5 && SellPrice("item-crystal") == 15 && BuyPrice("item-crystal") == 0 && BuyPrice("item-hellglaive") == 320);
    assert(PatrolGold(0, false) == 5 && PatrolGold(11, true) == 85);
    assert(std::abs(ArmorReduction([](const std::string& Id) { return Id == "item-helmet" || Id == "item-boots" ? 1 : 0; }) - .08) < 1e-12 && ArmorReduction(None) == 0.);
    assert(QuestAdvance(0, false, true) == 1 && QuestAdvance(1, true, false) == 2 && QuestAdvance(2, true, true) == 3 && QuestAdvance(3, true, true) == 3);
    assert(QuestAdvance(0, true, true) == 2 && QuestAdvance(1, false, true) == 1);
    assert(QuestReward(0).Gold == 60 && QuestReward(11).Experience == 300);
    // Lava only in the infernal basin.
    bool Lava = false;
    for (int X = 26; X < 72 && !Lava; X += 2) for (int Z = -40; Z <= 40; Z += 4) Lava = Lava || InLava(2, X, Z);
    assert(Lava && !InLava(0, 40, 0) && !InLava(2, -6, 0));
    // Six bits for camps and memory stones (Godot's large regions), sixteen for chests.
    const RegionState S = Sanitize(RegionState{0x1FFFF, 0x47, 0x45, 9});
    assert(S.Chests == 0xFFFF && S.Camps == 7 && S.Lore == 5 && S.Quest == 3);
    const Settings Clamped = Sanitize(Settings{9, .1, 1, true, false});
    assert(Clamped.Look == 2.5 && Clamped.Stick == .3 && Clamped.Distance == 2.5 && Clamped.InvertY);
    assert(std::string(LoreLine("auralis", 3)).find("Anker") != std::string::npos && std::string(LoreLine("unknown", 0)) == "…");
    std::cout << "PASS open world: Godot RNG stream, explorable radii, deterministic POI layouts for 12 regions, loot, prices, armor, bounty quest, lava and save clamps\n";
}
