#pragma once
// Shared region heightfields (scripts/generate-terrain.py; Content/Data/terrain.json and
// Content/Data/terrain/<region>.bin.gz), sampled exactly like godot/scripts/terrain_field.gd.
// - Inner field: 1025 x 1025 samples over 2560 m around the Nexus clearing.
// - Outer field: 257 x 257 samples over 10240 m for the horizon. The inner fades into it over its last
//   100 m.
// - Masks: flow and sediment, 513 x 513.
// The payload is the decompressed file: inner high bytes, inner low bytes, outer high, outer low, flow,
// sediment. Coordinates are Godot metres (x, z) with Y up; the engine side converts as everywhere
// (Godot (x, y, z) -> Unreal (z, -x, y) * 100). Portable: the gzip step happens in the loader
// (FCompression in the engine, Python in verify.py).
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <string>
#include <vector>

namespace NexoTerrain
{
struct FField
{
    int InnerN = 1025;
    double InnerSpan = 2560.0;
    int OuterN = 257;
    double OuterSpan = 10240.0;
    int MaskN = 513;
    double Fade = 100.0;
    double Min = 0.0;
    double Max = 1.0;
    double Radius = 1000.0;
    double WaterLevel = NAN;
    std::string WaterKind = "none";
    std::vector<std::uint8_t> Bytes;

    bool Valid() const
    {
        const size_t Inner = size_t(InnerN) * InnerN, Outer = size_t(OuterN) * OuterN, Mask = size_t(MaskN) * MaskN;
        return Bytes.size() == Inner * 2 + Outer * 2 + Mask * 2;
    }

    double Raw(size_t High, size_t Low, size_t K) const { return double((unsigned(Bytes[High + K]) << 8) | Bytes[Low + K]); }

    double Bilinear(double X, double Z, double Half, double Cell, int N, size_t High, size_t Low) const
    {
        const double Fx = std::clamp((X + Half) / Cell, 0.0, N - 1.001);
        const double Fz = std::clamp((Z + Half) / Cell, 0.0, N - 1.001);
        const int I = int(Fx), J = int(Fz);
        const double U = Fx - I, V = Fz - J;
        const size_t K = size_t(J) * N + I;
        const double A = Raw(High, Low, K), B = Raw(High, Low, K + 1), C = Raw(High, Low, K + N), D = Raw(High, Low, K + N + 1);
        return Min + (Max - Min) / 65535.0 * ((A + (B - A) * U) * (1 - V) + (C + (D - C) * U) * V);
    }

    double Inner(double X, double Z) const
    {
        return Bilinear(X, Z, InnerSpan * .5, InnerSpan / (InnerN - 1), InnerN, 0, size_t(InnerN) * InnerN);
    }

    double Outer(double X, double Z) const
    {
        const size_t Base = size_t(InnerN) * InnerN * 2;
        return Bilinear(X, Z, OuterSpan * .5, OuterSpan / (OuterN - 1), OuterN, Base, Base + size_t(OuterN) * OuterN);
    }

    /** Ground height in metres at Godot (x, z). */
    double Height(double X, double Z) const
    {
        const double Half = InnerSpan * .5, Edge = std::max(std::abs(X), std::abs(Z));
        if (Edge <= Half - Fade) return Inner(X, Z);
        const double Far = Outer(X, Z);
        if (Edge >= Half) return Far;
        const double T = (Edge - Half + Fade) / Fade;
        return Inner(X, Z) + (Far - Inner(X, Z)) * T * T * (3 - 2 * T);
    }

    /** Flow (gullies, river beds) and sediment, 0..1, nearest 5 m sample. */
    void Masks(double X, double Z, double& Flow, double& Sediment) const
    {
        const double Cell = InnerSpan / (MaskN - 1);
        const double Fx = (X + InnerSpan * .5) / Cell, Fz = (Z + InnerSpan * .5) / Cell;
        Flow = Sediment = 0;
        if (Fx < 0 || Fz < 0 || Fx > MaskN - 1 || Fz > MaskN - 1) return;
        const size_t K = size_t(Fz + .5) * MaskN + size_t(Fx + .5);
        const size_t Base = size_t(InnerN) * InnerN * 2 + size_t(OuterN) * OuterN * 2;
        Flow = Bytes[Base + K] / 255.0;
        Sediment = Bytes[Base + size_t(MaskN) * MaskN + K] / 255.0;
    }

    bool HasWater() const { return WaterKind != "none" && std::isfinite(WaterLevel); }
    bool InLava(double X, double Z) const { return WaterKind == "lava" && Height(X, Z) < WaterLevel + .25; }
    bool Deep(double X, double Z, double Depth) const { return WaterKind == "water" && Height(X, Z) < WaterLevel - Depth; }
};
}
