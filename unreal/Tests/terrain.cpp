#include "NexoTerrainField.h"
#include <cassert>
#include <fstream>
#include <iostream>
#include <iterator>
// Portable heightfield checks: verify.py decompresses every region's Content/Data/terrain/<region>.bin.gz
// and lists terrain.json's reference probes. Every client must sample the same heights (within 1 mm).
int main(int Argc, char** Argv)
{
    assert(Argc == 2);
    std::ifstream List(Argv[1]);
    int Regions = 0;
    List >> Regions;
    // verify.py also checks the exact set of IDs in the two catalogs.
    assert(Regions == 24);
    for (int R = 0; R < Regions; ++R)
    {
        std::string Name, Path, Kind;
        double Level = 0;
        int Probes = 0;
        NexoTerrain::FField Field;
        List >> Name >> Path >> Field.Min >> Field.Max >> Kind >> Level >> Probes;
        assert(List && Probes > 0);
        Field.WaterKind = Kind;
        Field.WaterLevel = Kind == "none" ? NAN : Level;
        std::ifstream Raw(Path, std::ios::binary);
        Field.Bytes.assign(std::istreambuf_iterator<char>(Raw), std::istreambuf_iterator<char>());
        assert(Field.Valid());
        for (int P = 0; P < Probes; ++P)
        {
            double X = 0, Z = 0, H = 0;
            List >> X >> Z >> H;
            assert(List && std::isfinite(Field.Height(X, Z)));
            if (std::abs(Field.Height(X, Z) - H) > 1e-3)
            {
                std::cerr << Name << " probe " << X << "," << Z << " " << Field.Height(X, Z) << " != " << H << "\n";
                return 1;
            }
        }
        // The clearing stays above any water or lava and the masks read within range.
        assert(!Field.Deep(-6, 0, .6) && !Field.InLava(-6, 0));
        double Flow = 0, Sediment = 0;
        Field.Masks(300, -200, Flow, Sediment);
        assert(Flow >= 0 && Flow <= 1 && Sediment >= 0 && Sediment <= 1);
        // Continuous across the inner/outer seam and finite to the horizon.
        assert(std::abs(Field.Height(1179.999, 10) - Field.Height(1180.001, 10)) < .05);
        assert(std::isfinite(Field.Height(9000, -9000)));
    }
    std::cout << "PASS portable terrain: " << Regions << " regions sample the shared heightfields\n";
    return 0;
}
