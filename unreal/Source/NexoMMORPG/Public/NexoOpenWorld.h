#pragma once
// Engine-independent open-world rules in metres on the catalog plane (x, z), mirroring
// godot/scripts/open_world_rules.gd: walkable ground, explorable radius, lava, deterministic points of
// interest, chest loot, merchant prices, patrol gold, armor, the bounty quest and region state.
// Also compiled by the standalone test unreal/Tests/open_world.cpp.
//
// Determinism: GodotRandom ports Godot 4's RandomNumberGenerator (core/math/random_pcg.h and
// thirdparty/misc/pcg.cpp): pcg32_srandom_r(seed, PCG_DEFAULT_INC_64), randi = pcg32, randi_range =
// pcg32_boundedrand_r, randf = float ldexp of (rand | 0x80000001) by -32 - clz32(rand), randf_range in
// float. Positions use 32-bit floats like Godot's Vector2. The port is written to be bit-identical with
// Godot's x86-64 desktop builds; it has NOT been compared against a Godot run yet, and platforms that fuse
// multiply-adds (some ARM builds) or use another libm for sinf/cosf may differ in the last bit.
#include "NexoCombatTuning.h"
#include "NexoRules.h"
#include <array>
#include <cmath>
#include <cstdint>
#include <optional>
#include <string>
#include <utility>
#include <vector>

namespace NexoOpenWorld
{
    constexpr double Tau = 6.2831853071795864769252867666;

    class GodotRandom
    {
    public:
        static constexpr std::uint64_t DefaultInc = 1442695040888963407ULL;
        explicit GodotRandom(std::uint64_t Seed) { SetSeed(Seed); }
        void SetSeed(std::uint64_t Seed)
        {
            State = 0u; Inc = (DefaultInc << 1u) | 1u;
            Next(); State += Seed; Next();
        }
        std::uint32_t Next()
        {
            const std::uint64_t Old = State;
            State = Old * 6364136223846793005ULL + (Inc | 1u);
            const std::uint32_t Xor = static_cast<std::uint32_t>(((Old >> 18u) ^ Old) >> 27u);
            const std::uint32_t Rot = static_cast<std::uint32_t>(Old >> 59u);
            return (Xor >> Rot) | (Xor << ((0u - Rot) & 31u));
        }
        std::uint32_t Randi() { return Next(); }
        std::uint32_t Bounded(std::uint32_t Bound)
        {
            const std::uint32_t Threshold = (0u - Bound) % Bound;
            for (;;) { const std::uint32_t R = Next(); if (R >= Threshold) return R % Bound; }
        }
        float Randf()
        {
            const std::uint32_t Proto = Next();
            if (Proto == 0u) return 0.f;
            return std::ldexp(static_cast<float>(Next() | 0x80000001u), -32 - Clz32(Proto));
        }
        float RandfRange(float From, float To)
        {
            // Separate statements keep the multiply and add unfused, as in Godot's x86-64 builds.
            const float Scaled = Randf() * (To - From);
            return Scaled + From;
        }
        int RandiRange(int From, int To)
        {
            if (From == To) return From;
            return static_cast<int>(Bounded(static_cast<std::uint32_t>(std::abs(From - To)) + 1u)) + std::min(From, To);
        }
    private:
        static int Clz32(std::uint32_t V) { int N = 0; while (!(V & 0x80000000u)) { V <<= 1u; ++N; } return N; }
        std::uint64_t State = 0, Inc = 0;
    };

    // Godot Vector2 (single precision): positions, lengths and distances keep float rounding.
    struct Vec2
    {
        float X = 0, Z = 0;
        Vec2 operator+(const Vec2& O) const { return {X + O.X, Z + O.Z}; }
        float Length() const { return std::sqrt(X * X + Z * Z); }
        float DistanceTo(const Vec2& O) const { const float DX = X - O.X, DZ = Z - O.Z; return std::sqrt(DX * DX + DZ * DZ); }
        Vec2 Rotated(float By) const { const float S = std::sin(By), C = std::cos(By); return {X * C - Z * S, X * S + Z * C}; }
    };
    // Rect2(x, z, w, d).has_point
    struct Rect
    {
        float X = 0, Z = 0, W = 0, D = 0;
        bool Has(const Vec2& P) const { return !(P.X < X || P.Z < Z || P.X >= X + W || P.Z >= Z + D); }
    };

    constexpr double CoreRadius = 24, MaxRadius = 72;
    const Vec2 MerchantAt{-8.5f, 4.5f}, QuestGiverAt{-8.5f, -2.5f}, CampAt{-6.f, 0.f}, PortalAt{16.f, 0.f};
    const std::array<Vec2, 3> Anchors{{{6.f, 5.f}, {14.f, -7.f}, {-9.f, -10.f}}};
    constexpr double InteractReach = 2.8, LabelDistance = 14, ShrineExperience = 30;
    constexpr double LavaDamagePerSecond = 22, LavaFeetBelow = 1.3;
    constexpr double CampClearingLarge = 7, CampClearingSmall = 4, PoiClearingLarge = 3.5, PoiClearingSmall = 1.4;

    inline double GodotLength(double X, double Z) { const float FX = static_cast<float>(X), FZ = static_cast<float>(Z); return std::sqrt(FX * FX + FZ * FZ); }
    // world_rules.gd height(): double math with Godot's float Vector2(x, y).length() as radius.
    inline double Height(int Biome, double X, double Z) { return NexoRules::HeightAt(static_cast<NexoRules::Biome>(Biome), X, Z, GodotLength(X, Z)); }

    inline bool Walkable(int Biome, double X, double Z)
    {
        const double DX = (Height(Biome, X + .1, Z) - Height(Biome, X - .1, Z)) / .2;
        const double DZ = (Height(Biome, X, Z + .1) - Height(Biome, X, Z - .1)) / .2;
        if (GodotLength(DX, DZ) > .95) return false;
        if ((Biome == 3 || Biome == 5) && Height(Biome, X, Z) < -1.3) return false;
        return true;
    }
    // Largest radius where at most 15 % of a 48-sample ring is too steep or too deep.
    inline double ComputeExplorableRadius(int Biome)
    {
        for (int R = static_cast<int>(CoreRadius); R <= static_cast<int>(MaxRadius); ++R)
        {
            int Bad = 0;
            for (int K = 0; K < 48; ++K)
            {
                const double A = K * Tau / 48;
                if (!Walkable(Biome, std::cos(A) * R, std::sin(A) * R)) ++Bad;
            }
            if (Bad > 48 * .15) return std::max(CoreRadius, R - 2.0);
        }
        return MaxRadius;
    }
    inline double ExplorableRadius(int Biome)
    {
        static const std::array<double, 11> Table = [] { std::array<double, 11> T{}; for (int B = 0; B < 11; ++B) T[static_cast<std::size_t>(B)] = ComputeExplorableRadius(B); return T; }();
        return Biome >= 0 && Biome < 11 ? Table[static_cast<std::size_t>(Biome)] : ComputeExplorableRadius(Biome);
    }
    inline bool InLava(int Biome, double X, double Z) { return (Biome == 2 || Biome == 9) && X >= 26 && std::abs(Z) <= 70 && Height(Biome, X, Z) < .9; }

    // ---------------------------------------------------------------- points of interest
    enum class PoiKind { Merchant, Quest, Camp, Chest, Shrine };
    struct Poi { PoiKind Kind = PoiKind::Merchant; int Id = 0; Vec2 At; int Camp = -1; }; // Camp >= 0: camp chest of that camp
    inline const char* PoiName(PoiKind K) { switch (K) { case PoiKind::Merchant: return "merchant"; case PoiKind::Quest: return "quest"; case PoiKind::Camp: return "camp"; case PoiKind::Chest: return "chest"; default: return "shrine"; } }
    inline const char* PoiTitle(const Poi& P)
    {
        switch (P.Kind)
        {
        case PoiKind::Merchant: return "Händlerin Lyra";
        case PoiKind::Quest: return "Späherin Ilka";
        case PoiKind::Camp: return "Feindlager";
        case PoiKind::Chest: return P.Camp >= 0 ? "Lagertruhe" : "Truhe";
        default: return "Erinnerungsstein";
        }
    }

    // Merchant and bounty giver at the camp; 1 (regions 0-3) or 2 enemy camps with a camp chest each, three free
    // chests and two memory stones. PatrolHomes are worldscale.json patrol.homes[0..countByRegion); Boxes the
    // region's landmarkBoxes entry (x, z, w, d).
    inline std::vector<Poi> Layout(int Biome, int WorldIndex, const std::vector<Vec2>& PatrolHomes, const std::vector<Rect>& Boxes)
    {
        const double Radius = ExplorableRadius(Biome);
        std::vector<Poi> Pois{{PoiKind::Merchant, 0, MerchantAt, -1}, {PoiKind::Quest, 0, QuestGiverAt, -1}};
        GodotRandom Random(static_cast<std::uint64_t>(9001 + WorldIndex * 97));
        std::vector<Vec2> Taken{CampAt, PortalAt};
        Taken.insert(Taken.end(), Anchors.begin(), Anchors.end());
        Taken.insert(Taken.end(), PatrolHomes.begin(), PatrolHomes.end());
        const auto Place = [&](double MinR, double Spacing) -> std::optional<Vec2>
        {
            for (int Attempt = 0; Attempt < 400; ++Attempt)
            {
                const double Outer = std::max(MinR + 1, Radius - 3);
                const double R = std::sqrt(static_cast<double>(Random.RandfRange(static_cast<float>(MinR * MinR), static_cast<float>(std::pow(Outer, 2.)))));
                const double A = static_cast<double>(Random.Randf()) * Tau;
                const Vec2 P{static_cast<float>(std::cos(A) * R), static_cast<float>(std::sin(A) * R)};
                if (!Walkable(Biome, P.X, P.Z) || InLava(Biome, P.X, P.Z) || ((Biome == 2 || Biome == 9) && P.X > 22)) continue;
                bool Blocked = false;
                for (const Rect& Box : Boxes) if (Box.Has(P)) Blocked = true;
                for (const Vec2& Other : Taken) if (P.DistanceTo(Other) < Spacing) Blocked = true;
                if (P.DistanceTo(CampAt) < 13.5) Blocked = true;
                if (Blocked) continue;
                Taken.push_back(P);
                return P;
            }
            return std::nullopt;
        };
        const int Camps = WorldIndex < 4 ? 1 : 2;
        for (int I = 0; I < Camps; ++I)
        {
            // Guards stand up to 2.2 m from the fire; 13.5 m keeps them 11 m from the camp and anchors.
            const std::optional<Vec2> At = Place(Radius < 40 ? 18. : 30., 13.5);
            if (!At) continue;
            Pois.push_back({PoiKind::Camp, I, *At, -1});
            Vec2 Chest = *At + Vec2{2.4f, 0.f};
            for (int K = 0; K < 8; ++K)
            {
                const Vec2 Side = *At + Vec2{2.4f, 0.f}.Rotated(static_cast<float>(K * Tau / 8));
                if (Walkable(Biome, Side.X, Side.Z) && Side.Length() <= Radius - 2.5) { Chest = Side; break; }
            }
            Pois.push_back({PoiKind::Chest, 10 + I, Chest, I});
        }
        for (int I = 0; I < 3; ++I) if (const std::optional<Vec2> At = Place(18., 8.)) Pois.push_back({PoiKind::Chest, I, *At, -1});
        for (int I = 0; I < 2; ++I) if (const std::optional<Vec2> At = Place(18., 8.)) Pois.push_back({PoiKind::Shrine, I, *At, -1});
        return Pois;
    }
    // Camp crew: 2 guards (regions 0-3) or 3, plus the leader; guards ring the fire at 2.2 m, the leader stands 1.5 m behind it.
    inline int CampGuards(int WorldIndex) { return WorldIndex < 4 ? 2 : 3; }
    inline Vec2 CampMemberOffset(int Index, int Guards)
    {
        const bool Leader = Index == Guards;
        const double A = Tau * Index / (Guards + 1), R = Leader ? 0. : 2.2;
        return {static_cast<float>(std::cos(A) * R), static_cast<float>(std::sin(A) * R + (Leader ? -1.5 : 0.))};
    }
    inline int CampMemberLevel(int WorldIndex, bool bLeader) { return 1 + WorldIndex * 2 + (bLeader ? 2 : 0); }

    // ---------------------------------------------------------------- loot, prices, rewards
    struct Loot { int Gold = 0; std::vector<std::pair<std::string, int>> Items; }; // insertion order as in Godot
    inline void AddItem(Loot& L, const std::string& Id, int Count)
    {
        for (auto& Entry : L.Items) if (Entry.first == Id) { Entry.second += Count; return; }
        L.Items.emplace_back(Id, Count);
    }
    // Owned(id) returns the carried count; free chests may hold the first weapon not yet owned.
    template <class OwnedFn>
    Loot ChestLoot(int WorldIndex, int ChestId, OwnedFn&& Owned)
    {
        GodotRandom Random(static_cast<std::uint64_t>(4111 + WorldIndex * 131 + ChestId * 17));
        const bool CampChest = ChestId >= 10;
        Loot Out;
        Out.Gold = Random.RandiRange(20, 55) + WorldIndex * 6 + (CampChest ? 60 : 0);
        static const char* const Consumables[] = {"item-potion", "item-food", "item-scroll"};
        const int Rolls = Random.RandiRange(1, 2);
        for (int I = 0; I < Rolls; ++I) AddItem(Out, Consumables[Random.Randi() % 3u], 1);
        if (CampChest)
        {
            static const char* const Treasure[] = {"item-amulet", "item-artifact", "item-shield"};
            AddItem(Out, Treasure[Random.Randi() % 3u], 1);
        }
        else if (static_cast<double>(Random.Randf()) < .3)
        {
            for (const char* Weapon : {"item-riftblade", "item-hellglaive"})
                if (Owned(std::string(Weapon)) == 0) { AddItem(Out, Weapon, 1); break; }
        }
        return Out;
    }
    struct Ware { const char* Id; int Price; };
    // Merchant stock in Godot's listing order; selling returns about 40 %.
    inline const std::array<Ware, 11>& Shop()
    {
        static const std::array<Ware, 11> Stock{{{"item-potion", 25}, {"item-food", 12}, {"item-scroll", 40}, {"item-shield", 120}, {"item-helmet", 90},
            {"item-chestplate", 140}, {"item-gauntlets", 80}, {"item-boots", 70}, {"item-amulet", 260}, {"item-riftblade", 180}, {"item-hellglaive", 320}}};
        return Stock;
    }
    inline const std::array<Ware, 2>& SellOnly() { static const std::array<Ware, 2> Goods{{{"item-crystal", 15}, {"item-artifact", 60}}}; return Goods; }
    inline int BuyPrice(const std::string& Id) { for (const Ware& W : Shop()) if (Id == W.Id) return W.Price; return 0; }
    inline int SellPrice(const std::string& Id)
    {
        for (const Ware& W : SellOnly()) if (Id == W.Id) return W.Price;
        return static_cast<int>(std::round(BuyPrice(Id) * .4));
    }
    inline int PatrolGold(int WorldIndex, bool bElite) { return bElite ? 30 + WorldIndex * 5 : 5 + WorldIndex * 2; }
    inline const std::array<const char*, 4>& ArmorPieces() { static const std::array<const char*, 4> A{{"item-helmet", "item-chestplate", "item-gauntlets", "item-boots"}}; return A; }
    // Damage reduction from carried armor pieces, 4 % each (NexoCombatTuning::ArmorPerPiece).
    template <class OwnedFn>
    double ArmorReduction(OwnedFn&& Owned)
    {
        int Pieces = 0;
        for (const char* Id : ArmorPieces()) if (Owned(std::string(Id)) > 0) ++Pieces;
        return NexoCombatTuning::ArmorReduction(Pieces);
    }
    // Bounty quest: 0 not offered, 1 accepted, 2 target camp cleared, 3 rewarded.
    struct Reward { int Gold = 0, Experience = 0; };
    inline Reward QuestReward(int WorldIndex) { return {60 + 25 * WorldIndex, 80 + 20 * WorldIndex}; }
    inline int QuestAdvance(int State, bool bCampCleared, bool bTalking)
    {
        if (bTalking && State == 0) return bCampCleared ? 2 : 1;
        if (State == 1 && bCampCleared) return 2;
        if (bTalking && State == 2) return 3;
        return State;
    }
    // Saved per region (game.gd world_state): chest bits (16), cleared camps (2), read stones (2), quest 0-3.
    struct RegionState { int Chests = 0, Camps = 0, Lore = 0, Quest = 0; };
    // Godot's large regions save up to 5 camps and 6 memory stones; the masks keep them across clients.
    inline RegionState Sanitize(RegionState S) { return {S.Chests & 0xFFFF, S.Camps & 63, S.Lore & 63, std::clamp(S.Quest, 0, 3)}; }
    inline bool Bit(int Mask, int Index) { return Index >= 0 && Index < 31 && (Mask & (1 << Index)) != 0; }
    // Godot settings block with the same clamps as its loader.
    struct Settings { double Look = 1, Stick = 1, Distance = 5.4; bool InvertY = false, SprintToggle = false; };
    inline Settings Sanitize(Settings S) { return {std::clamp(S.Look, .3, 2.5), std::clamp(S.Stick, .3, 2.5), std::clamp(S.Distance, 2.5, 9.), S.InvertY, S.SprintToggle}; }
    constexpr int MaxGold = 9999999;

    // Memory-stone lore, UTF-8, two lines per region.
    inline const char* LoreLine(const std::string& WorldId, int Index)
    {
        struct Entry { const char* Id; const char* Lines[2]; };
        static const Entry Table[] = {
            {"auralis", {"Neralyth hütet das Becken, seit der erste Nexus hier aufbrach.", "Die Anker summen in drei Tönen; zusammen öffnen sie das Portal."}},
            {"frostspire", {"Cryovar schläft im Eis, das niemals schmilzt.", "Die Granitrücken tragen die Spuren einer alten Grenzmauer."}},
            {"emberforge", {"Pyrax schmiedete hier die ersten Rissklingen aus Lavaglas.", "Wer die Glut berührt, verliert mehr als nur Leben."}},
            {"tideglass", {"Die Korallen leuchten, wenn ein Sturm naht.", "Die Inseln waren einst ein einziges Kliffreich."}},
            {"verdant", {"Sylvara singt den Nadelwald in den Schlaf.", "Unter den Wurzeln liegen die ältesten Pfade des Kontinents."}},
            {"umbral", {"Nocthyr sieht durch den Nebel, der dich blendet.", "Die toten Stämme waren ein Wald, bevor das Moor kam."}},
            {"sunscar", {"Voltaryn ruft den Sturm über die Dünen.", "Die Sandsteinsäulen zählen die Jahrhunderte."}},
            {"celestial", {"Astraeon kartierte die Sterne vom Rand dieses Plateaus.", "Der Quarz hier speichert das Licht vergangener Nächte."}},
            {"hyper-dimension", {"Die Würfelrahmen falten den Raum, in dem du stehst.", "Hier ist jede Richtung zugleich nah und fern."}},
            {"quantum-realms", {"Die Forschungsterrassen schweben, seit niemand sie mehr betritt.", "Jeder Puls des Kerns verändert die Wege ein wenig."}},
            {"devil-haze-sky", {"Der Dunst trägt Stimmen aus der Tiefe.", "Die Inseln brennen, aber sie fallen nicht."}},
            {"endworld", {"Am Ende der Welten wartet der letzte Wächter.", "Alle Anker führen hierher zurück."}}};
        for (const Entry& E : Table) if (WorldId == E.Id) return E.Lines[(Index % 2 + 2) % 2];
        return "…";
    }
}
