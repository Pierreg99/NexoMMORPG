// Reference values from the native Unreal headers for the Unity C# parity test.
// g++ -std=c++17 -I unreal/Source/NexoMMORPG/Public unity/Tests/parity_dump.cpp -o parity_dump && ./parity_dump > parity.txt
#include "NexoFlora.h"
#include <cstdio>
int main()
{
    using namespace NexoFlora;
    for (int Biome = 0; Biome <= 10; ++Biome)
        for (int X = -60; X <= 60; X += 7)
            for (int Z = -60; Z <= 60; Z += 9)
                std::printf("H %d %d %d %.17g\n", Biome, X, Z, NexoRules::Height(static_cast<NexoRules::Biome>(Biome), X * 1.3, Z * 1.1));
    for (int Level = 0; Level <= 32; ++Level)
        std::printf("X %d %d %.17g %.17g\n", Level, NexoRules::XpForLevel(Level), NexoRules::MaxHealth(Level), NexoRules::DamageScale(Level));
    const char* Kinds[] = {"grass", "fern", "flower", "shrub", "broadleaf", "conifer", "dead", "palm", "cactus", "reeds", "mushroom", "crystal", "spike", "columns", "log", "coral", "pebble", "boulder"};
    for (const char* Kind : Kinds)
        for (std::uint32_t Seed : {1u, 977u, 50021u})
        {
            Entry E; E.Kind = Kind; E.Colors = {Hex("#6a5039"), Hex("#4a6e2d"), Hex("#58f4ec")}; E.Snow = Seed == 977u;
            for (int Variant = 0; Variant < VariantCount(Kind); ++Variant)
            {
                const Model M = Build(E, Seed, Variant);
                std::printf("M %s %u %d %zu %zu\n", Kind, Seed, Variant, M.Primary.Vertices.size(), M.Canopy.Vertices.size());
                for (const Mesh* Surface : {&M.Primary, &M.Canopy})
                    for (const Vertex& V : Surface->Vertices)
                        std::printf("V %.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g\n", V.P.X, V.P.Y, V.P.Z, V.N.X, V.N.Y, V.N.Z, V.C.R, V.C.G, V.C.B);
            }
        }
    Layout L;
    L.Clearings = {{-4.5, 2, 7.5, 4}, {16, 0, 5, 3}, {6, 5, 3.6, 2}, {14, -7, 3.6, 2}, {-9, -10, 3.6, 2}};
    L.Trails = {{-6, 0, 6, 5, 2.6, .8}, {-6, 0, 16, 0, 2.6, .8}};
    L.Landmarks = {{25, -22, 22, 44}};
    const auto Ground = [](double X, double Z) { return NexoRules::Height(NexoRules::Biome::Forest, X, Z); };
    for (const char* Kind : {"grass", "broadleaf", "pebble"})
    {
        Entry E; E.Kind = Kind; E.Count = 300; E.Patch = std::string(Kind) == "grass" ? .45 : -1; E.MinRadius = std::string(Kind) == "broadleaf" ? 13 : 0;
        Random R(4242);
        const auto Placed = Scatter(E, L, Ground, R, VariantCount(Kind));
        std::printf("S %s %zu\n", Kind, Placed.size());
        for (const Instance& I : Placed)
            std::printf("I %.17g %.17g %.17g %.17g %.17g %.17g %d\n", I.X, I.Y, I.Z, I.Yaw, I.Scale, I.Tilt, I.Variant);
    }
}
