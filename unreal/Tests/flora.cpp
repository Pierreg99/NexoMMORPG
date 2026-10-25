#include "NexoFlora.h"
#include <cassert>
#include <iostream>
#include <map>
// Portable Worldscale checks: geometry for every kind, winding, determinism, budgets and scatter rules.
int main()
{
    using namespace NexoFlora;
    const Color Green = Hex("#4a6e2d"), Bark = Hex("#6a5039"), Accent = Hex("#58f4ec");
    assert(std::abs(Hex("#ff8000").R - 1.) < 1e-9 && std::abs(Hex("#ff8000").G - 128 / 255.) < 1e-9 && Hex("bad").R == 1.);
    const std::vector<std::string> Kinds{"grass", "fern", "flower", "shrub", "broadleaf", "conifer", "dead", "palm", "cactus",
        "reeds", "mushroom", "crystal", "spike", "columns", "log", "coral", "pebble", "boulder"};
    // Upper triangle budgets per kind, matching the Godot meshes' order of magnitude.
    const std::map<std::string, std::size_t> Budget{{"grass", 80}, {"fern", 60}, {"flower", 400}, {"shrub", 1000}, {"broadleaf", 1500},
        {"conifer", 400}, {"dead", 800}, {"palm", 900}, {"cactus", 1000}, {"reeds", 200}, {"mushroom", 600}, {"crystal", 300},
        {"spike", 200}, {"columns", 250}, {"log", 600}, {"coral", 500}, {"pebble", 130}, {"boulder", 260}};
    std::size_t Total = 0;
    for (const std::string& Kind : Kinds)
    {
        Entry E; E.Kind = Kind; E.Count = 1; E.Colors = {Bark, Green, Accent};
        for (int Variant = 0; Variant < VariantCount(Kind); ++Variant)
        {
            const Model A = Build(E, 1234, Variant), B = Build(E, 1234, Variant);
            assert(A.Triangles() > 0);
            assert(A.Triangles() <= Budget.at(Kind));
            assert(A.Primary.Vertices.size() % 3 == 0 && A.Canopy.Vertices.size() % 3 == 0);
            assert(A.Primary.Vertices.size() == B.Primary.Vertices.size() && A.Canopy.Vertices.size() == B.Canopy.Vertices.size());
            for (const Mesh* M : {&A.Primary, &A.Canopy})
            {
                double Top = -1e9, Bottom = 1e9;
                for (std::size_t I = 0; I < M->Vertices.size(); I += 3)
                {
                    const Vertex& P = M->Vertices[I]; const Vertex& Q = M->Vertices[I + 1]; const Vertex& R = M->Vertices[I + 2];
                    for (const Vertex* X : {&P, &Q, &R})
                    {
                        assert(X->P.Finite() && X->N.Finite() && std::abs(X->N.Length() - 1) < 1e-6);
                        assert(X->C.R >= 0 && X->C.G >= 0 && X->C.B >= 0 && X->C.R <= 1.3);
                        Top = std::max(Top, X->P.Y); Bottom = std::min(Bottom, X->P.Y);
                    }
                    // Every triangle is wound to agree with its authored normals (no inverted lighting).
                    const Vec3 Facing = (Q.P - P.P).Cross(R.P - P.P);
                    if (Facing.Length() > 1e-10) assert(Facing.Dot(P.N + Q.N + R.N) >= 0);
                }
                if (!M->Vertices.empty()) assert(Bottom > -.7 && Top < 16.);
            }
            for (std::size_t I = 0; I < A.Primary.Vertices.size(); ++I) assert(A.Primary.Vertices[I].P.X == B.Primary.Vertices[I].P.X);
            Total += A.Triangles();
        }
    }
    // Two-surface trees keep bark and canopy apart for separate materials.
    Entry Tree; Tree.Kind = "broadleaf"; Tree.Colors = {Bark, Green};
    assert(Build(Tree, 9, 0).Canopy.Triangles() > Build(Tree, 9, 0).Primary.Triangles());
    Entry Snow; Snow.Kind = "conifer"; Snow.Snow = true; Snow.Colors = {Bark, Green};
    bool White = false;
    for (const Vertex& X : Build(Snow, 3, 0).Canopy.Vertices) White = White || (X.C.R > .85 && X.C.G > .85);
    assert(White);
    // Scatter: clearings, trails, landmark boxes and shore bands are honoured by construction.
    Layout L;
    L.Clearings = {{-4.5, 2, 7.5, 4}, {16, 0, 5, 3}, {6, 5, 3.6, 2}, {14, -7, 3.6, 2}, {-9, -10, 3.6, 2}};
    for (const auto& Target : std::vector<std::pair<double, double>>{{6, 5}, {14, -7}, {-9, -10}, {16, 0}}) L.Trails.push_back({-6, 0, Target.first, Target.second, 2.6, .8});
    L.Landmarks = {{25, -22, 22, 44}};
    const auto Ground = [](double X, double Z) { return NexoRules::Height(NexoRules::Biome::Forest, X, Z); };
    Random R(50021);
    for (const std::string& Kind : {std::string("grass"), std::string("broadleaf"), std::string("pebble")})
    {
        Entry E; E.Kind = Kind; E.Count = Kind == "grass" ? 4000 : 200; E.Patch = Kind == "grass" ? .45 : -1; E.MinRadius = Kind == "broadleaf" ? 13 : 0;
        const auto Placed = Scatter(E, L, Ground, R, VariantCount(Kind));
        assert(static_cast<int>(Placed.size()) > E.Count * 3 / 4);
        for (const Instance& I : Placed)
        {
            assert(Clear(I.X, I.Z, L, IsSmall(E)));
            assert(!L.Landmarks[0].Has(I.X, I.Z));
            assert(std::hypot(I.X, I.Z) >= E.MinRadius - 1e-9 && std::hypot(I.X, I.Z) <= L.Span + 1e-9);
            assert(std::abs(I.Y - Ground(I.X, I.Z)) < .2 && I.Variant >= 0 && I.Variant < VariantCount(Kind));
        }
    }
    Layout Coast; Coast.Liquid.Present = true; Coast.Liquid.Level = -.7;
    const auto Beach = [](double X, double Z) { return NexoRules::Height(NexoRules::Biome::Coast, X, Z); };
    Entry CoralEntry; CoralEntry.Kind = "coral"; CoralEntry.Count = 150; CoralEntry.Water = "under";
    for (const Instance& I : Scatter(CoralEntry, Coast, Beach, R, 3)) assert(Beach(I.X, I.Z) < -.7 - .25);
    Entry Palms; Palms.Kind = "palm"; Palms.Count = 40;
    for (const Instance& I : Scatter(Palms, Coast, Beach, R, 3)) assert(Beach(I.X, I.Z) >= -.7 + .2);
    Entry Dry = CoralEntry; Layout Inland;
    assert(Scatter(Dry, Inland, Ground, R, 3).empty());
    assert(!Clear(-6, 0, L, true) && !Clear(16, 0, L, false) && Clear(-40, 40, L, false));
    // Profile density: solid kinds never thin out; small kinds follow Performance < Balanced < Cinematic.
    assert(VisibleCount(100, true, .25) == 100 && VisibleCount(100, false, .25) == 25 && VisibleCount(101, false, .6) == 61);
    std::cout << "PASS native Worldscale flora: " << Kinds.size() << " kinds, " << Total << " triangles across variants, winding, determinism, budgets, clearings, trails, water bands and profile density\n";
}
