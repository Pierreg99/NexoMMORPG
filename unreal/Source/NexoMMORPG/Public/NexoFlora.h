#pragma once
// Engine-independent Worldscale flora: procedural geometry kinds and the clearing-aware scatter.
// Y-up metres like the shared catalog and the Godot client; the Unreal adapter converts to Z-up cm.
// Also compiled by the standalone tests (unreal/Tests/flora.cpp).
#include "NexoRules.h"
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <functional>
#include <string>
#include <vector>

namespace NexoFlora
{
    constexpr double Tau = 6.283185307179586;

    struct Vec3
    {
        double X = 0, Y = 0, Z = 0;
        Vec3 operator+(const Vec3& O) const { return {X + O.X, Y + O.Y, Z + O.Z}; }
        Vec3 operator-(const Vec3& O) const { return {X - O.X, Y - O.Y, Z - O.Z}; }
        Vec3 operator*(double S) const { return {X * S, Y * S, Z * S}; }
        Vec3 operator*(const Vec3& O) const { return {X * O.X, Y * O.Y, Z * O.Z}; }
        double Dot(const Vec3& O) const { return X * O.X + Y * O.Y + Z * O.Z; }
        Vec3 Cross(const Vec3& O) const { return {Y * O.Z - Z * O.Y, Z * O.X - X * O.Z, X * O.Y - Y * O.X}; }
        double Length() const { return std::sqrt(Dot(*this)); }
        Vec3 Normalized() const { const double L = Length(); return L > 1e-12 ? *this * (1. / L) : Vec3{0, 1, 0}; }
        bool Finite() const { return std::isfinite(X) && std::isfinite(Y) && std::isfinite(Z); }
    };
    struct Color
    {
        double R = 1, G = 1, B = 1;
        Color Shade(double A) const { return {R * A, G * A, B * A}; }
        Color Lerp(const Color& O, double T) const { return {R + (O.R - R) * T, G + (O.G - G) * T, B + (O.B - B) * T}; }
        Color Lightened(double A) const { return {R + (1 - R) * A, G + (1 - G) * A, B + (1 - B) * A}; }
    };
    inline Color Hex(const std::string& Text)
    {
        if (Text.size() != 7 || Text[0] != '#') return {};
        const auto Byte = [&](int I) { return std::stoi(Text.substr(I, 2), nullptr, 16) / 255.; };
        return {Byte(1), Byte(3), Byte(5)};
    }
    struct Vertex { Vec3 P, N; Color C; double U = 0, V = 0; };
    // Triangle list: every three vertices form one triangle whose winding follows its normal.
    struct Mesh
    {
        std::vector<Vertex> Vertices;
        std::size_t Triangles() const { return Vertices.size() / 3; }
    };
    // Primary surface (bark/stone/foliage) plus an optional canopy surface.
    struct Model { Mesh Primary, Canopy; std::size_t Triangles() const { return Primary.Triangles() + Canopy.Triangles(); } };

    // PCG32: small, fast and identical on every compiler.
    class Random
    {
    public:
        explicit Random(std::uint64_t Seed) { Next(); State += Seed; Next(); }
        std::uint32_t Next()
        {
            const std::uint64_t Old = State;
            State = Old * 6364136223846793005ULL + 1442695040888963407ULL;
            const std::uint32_t Xor = static_cast<std::uint32_t>(((Old >> 18u) ^ Old) >> 27u);
            const std::uint32_t Rot = static_cast<std::uint32_t>(Old >> 59u);
            return (Xor >> Rot) | (Xor << ((32u - Rot) & 31u));
        }
        double Unit() { return Next() / 4294967296.; }
        double Range(double A, double B) { return A + (B - A) * Unit(); }
        int Int(int A, int B) { return A + static_cast<int>(Next() % static_cast<std::uint32_t>(B - A + 1)); }
    private:
        std::uint64_t State = 0;
    };

    inline double Noise3(const Vec3& P, std::uint32_t Seed)
    {
        // Smooth value noise in [-1, 1] for canopy and stone deformation.
        const auto H = [Seed](double X, double Y, double Z)
        {
            const double N = std::sin(X * 127.1 + Y * 311.7 + Z * 74.7 + Seed * .013) * 43758.5453;
            return (N - std::floor(N)) * 2 - 1;
        };
        const double X = std::floor(P.X), Y = std::floor(P.Y), Z = std::floor(P.Z);
        const auto S = [](double T) { return T * T * (3 - 2 * T); };
        const double U = S(P.X - X), V = S(P.Y - Y), W = S(P.Z - Z);
        const auto L = [](double A, double B, double T) { return A + (B - A) * T; };
        return L(L(L(H(X, Y, Z), H(X + 1, Y, Z), U), L(H(X, Y + 1, Z), H(X + 1, Y + 1, Z), U), V),
                 L(L(H(X, Y, Z + 1), H(X + 1, Y, Z + 1), U), L(H(X, Y + 1, Z + 1), H(X + 1, Y + 1, Z + 1), U), V), W);
    }

    inline void Emit(Mesh& M, const Vertex& A, const Vertex& B, const Vertex& C)
    {
        // Wind so that cross(B-A, C-A) agrees with the authored normals.
        const Vec3 Facing = (B.P - A.P).Cross(C.P - A.P);
        const bool Flip = Facing.Dot(A.N + B.N + C.N) < 0;
        M.Vertices.push_back(A);
        M.Vertices.push_back(Flip ? C : B);
        M.Vertices.push_back(Flip ? B : C);
    }
    inline Vertex V(const Vec3& P, const Vec3& N, const Color& C, double U = 0, double W = 0) { return {P, N.Normalized(), C, U, W}; }
    inline void Flat(Mesh& M, Vec3 A, Vec3 B, Vec3 C, Color CA, Color CB, Color CC, const Vec3* Interior = nullptr)
    {
        Vec3 N = (B - A).Cross(C - A).Normalized();
        if (Interior && N.Dot((A + B + C) * (1. / 3) - *Interior) < 0) N = N * -1.;
        Emit(M, V(A, N, CA), V(B, N, CB), V(C, N, CC));
    }

    inline void Tube(Mesh& M, const std::vector<Vec3>& Points, const std::vector<double>& Radii, int Sides, Color Bottom, Color Top, double Rib = 1, double VScale = .5)
    {
        // Tapered tube with parallel-transported frames, so branches never twist.
        const std::size_t Count = Points.size();
        Vec3 T = (Points[1] - Points[0]).Normalized();
        Vec3 U = T.Cross(std::abs(T.Y) > .9 ? Vec3{1, 0, 0} : Vec3{0, 1, 0}).Normalized();
        std::vector<std::vector<std::pair<Vec3, Vec3>>> Rings;
        std::vector<double> Lengths;
        double Length = 0;
        for (std::size_t I = 0; I < Count; ++I)
        {
            if (I) Length += (Points[I] - Points[I - 1]).Length();
            Lengths.push_back(Length);
            const Vec3 Tan = (Points[std::min(I + 1, Count - 1)] - Points[I ? I - 1 : 0]).Normalized();
            U = (U - Tan * U.Dot(Tan)).Normalized();
            const Vec3 W = Tan.Cross(U);
            std::vector<std::pair<Vec3, Vec3>> Ring;
            for (int S = 0; S <= Sides; ++S)
            {
                const double A = Tau * S / Sides;
                const Vec3 Dir = U * std::cos(A) + W * std::sin(A);
                Ring.push_back({Points[I] + Dir * (Radii[I] * (S % 2 ? Rib : 1.)), Dir});
            }
            Rings.push_back(Ring);
        }
        for (std::size_t I = 0; I + 1 < Count; ++I)
        {
            const Color C0 = Bottom.Lerp(Top, double(I) / (Count - 1)), C1 = Bottom.Lerp(Top, double(I + 1) / (Count - 1));
            for (int S = 0; S < Sides; ++S)
            {
                const auto& A0 = Rings[I][S]; const auto& A1 = Rings[I][S + 1];
                const auto& B0 = Rings[I + 1][S]; const auto& B1 = Rings[I + 1][S + 1];
                const double U0 = double(S) / Sides, U1 = double(S + 1) / Sides;
                Emit(M, V(A0.first, A0.second, C0, U0, Lengths[I] * VScale), V(B0.first, B0.second, C1, U0, Lengths[I + 1] * VScale), V(A1.first, A1.second, C0, U1, Lengths[I] * VScale));
                Emit(M, V(A1.first, A1.second, C0, U1, Lengths[I] * VScale), V(B0.first, B0.second, C1, U0, Lengths[I + 1] * VScale), V(B1.first, B1.second, C1, U1, Lengths[I + 1] * VScale));
            }
        }
    }
    inline std::vector<Vec3> Branch(Random& R, Vec3 Start, Vec3 Direction, double Length, int Segments, double Curl)
    {
        std::vector<Vec3> Points{Start};
        Vec3 Dir = Direction.Normalized(), At = Start;
        for (int I = 0; I < Segments; ++I)
        {
            Dir = (Dir + Vec3{R.Range(-Curl, Curl), R.Range(-Curl * .3, Curl * .5), R.Range(-Curl, Curl)}).Normalized();
            At = At + Dir * (Length / Segments);
            Points.push_back(At);
        }
        return Points;
    }
    inline std::vector<double> Taper(std::size_t Count, double Base, double Top)
    {
        std::vector<double> Radii;
        for (std::size_t I = 0; I < Count; ++I) Radii.push_back(Base + (Top - Base) * std::pow(double(I) / (Count - 1), .85));
        return Radii;
    }
    inline void Blob(Mesh& M, Vec3 Center, Vec3 Size, std::uint32_t Seed, Color Base, int Cards = 0, double CardSize = .4)
    {
        // Noise-deformed canopy lump with occlusion toward its underside, plus optional leaf cards.
        constexpr int Rings = 6, Radial = 10;
        std::array<std::array<Vertex, Radial + 1>, Rings + 1> Grid{};
        for (int Ri = 0; Ri <= Rings; ++Ri) for (int S = 0; S <= Radial; ++S)
        {
            const double Phi = 3.141592653589793 * Ri / Rings, Theta = Tau * S / Radial;
            const Vec3 N{std::sin(Phi) * std::cos(Theta), std::cos(Phi), std::sin(Phi) * std::sin(Theta)};
            Vec3 P = N * (1 + Noise3(N * 1.7 + Vec3{3.1, 1.7, 5.3}, Seed) * .35);
            P.Y = std::max(P.Y, -.55);
            Grid[Ri][S] = V(Center + P * Size, N, Base.Shade(.5 + .62 * (N.Y + 1) * .5));
        }
        for (int Ri = 0; Ri < Rings; ++Ri) for (int S = 0; S < Radial; ++S)
        {
            Emit(M, Grid[Ri][S], Grid[Ri + 1][S], Grid[Ri][S + 1]);
            Emit(M, Grid[Ri][S + 1], Grid[Ri + 1][S], Grid[Ri + 1][S + 1]);
        }
        Random R(Seed);
        for (int I = 0; I < Cards; ++I)
        {
            const Vec3 N = Vec3{R.Range(-1, 1), R.Range(-.35, 1), R.Range(-1, 1)}.Normalized();
            const Vec3 At = Center + N * Size * R.Range(.88, 1.12);
            const Vec3 Side = N.Cross(std::abs(N.Y) < .95 ? Vec3{0, 1, 0} : Vec3{1, 0, 0}).Normalized() * CardSize;
            const Vec3 Up = N.Cross(Side).Normalized() * CardSize;
            const Color Shade = Base.Shade((.62 + .6 * (N.Y + 1) * .5) * R.Range(.85, 1.1));
            const Vec3 NN = (N + Vec3{0, .6, 0}).Normalized();
            Emit(M, V(At - Side - Up * .3, NN, Shade), V(At + Side - Up * .3, NN, Shade), V(At + Up * 1.1, NN, Shade.Lightened(.08)));
        }
    }
    inline void Blade(Mesh& M, Vec3 Base, double DX, double DZ, double Height, double Width, double Bend, Color Bottom, Color Top, int Segments = 3)
    {
        const Vec3 Side = Vec3{-DZ, 0, DX} * Width;
        Vec3 PL = Base - Side, PR = Base + Side;
        const Vec3 N = (Vec3{DX, 0, DZ} * -.4 + Vec3{0, 1, 0}).Normalized();
        for (int I = 1; I <= Segments; ++I)
        {
            const double T = double(I) / Segments;
            const Vec3 Center = Base + Vec3{DX * Bend * T * T, Height * T, DZ * Bend * T * T};
            const double W = 1 - T * (I == Segments ? .92 : .55);
            const Vec3 L = Center - Side * W, Rt = Center + Side * W;
            const Color C0 = Bottom.Lerp(Top, double(I - 1) / Segments), C1 = Bottom.Lerp(Top, T);
            Emit(M, V(PL, N, C0), V(PR, N, C0), V(Rt, N, C1));
            Emit(M, V(PL, N, C0), V(Rt, N, C1), V(L, N, C1));
            PL = L; PR = Rt;
        }
    }
    inline void Prism(Mesh& M, Vec3 Base, Vec3 Axis, double Radius, double Height, double Tip, int Sides, Color Bottom, Color Top)
    {
        // Faceted prism with an optional point; flat normals keep crystal and basalt facets crisp.
        Axis = Axis.Normalized();
        const Vec3 U = Axis.Cross(std::abs(Axis.Y) < .9 ? Vec3{1, 0, 0} : Vec3{0, 0, -1}).Normalized();
        const Vec3 W = Axis.Cross(U);
        std::vector<Vec3> Low, High;
        for (int S = 0; S < Sides; ++S)
        {
            const double A = Tau * S / Sides;
            const Vec3 D = U * std::cos(A) + W * std::sin(A);
            Low.push_back(Base + D * Radius);
            High.push_back(Base + D * (Radius * .92) + Axis * Height);
        }
        const Vec3 Apex = Base + Axis * (Height + Tip), Core = Base + Axis * (Height * .5), Cap = Base + Axis * Height;
        const Color Mid = Bottom.Lerp(Top, .7);
        for (int S = 0; S < Sides; ++S)
        {
            const int N = (S + 1) % Sides;
            Flat(M, Low[S], High[S], Low[N], Bottom, Mid, Bottom, &Core);
            Flat(M, Low[N], High[S], High[N], Bottom, Mid, Mid, &Core);
            if (Tip > .001) Flat(M, High[S], Apex, High[N], Mid, Top, Mid, &Core);
            else Flat(M, High[S], Cap, High[N], Top, Top, Top, &Core);
        }
    }

    // ------------------------------------------------------------------ kinds

    inline Model Grass(std::uint32_t Seed, Color Bottom, Color Top, int Blades = 11, double Height = .55, double Width = .035, double Spread = .28, double Bend = .22)
    {
        Model Out; Random R(Seed);
        for (int I = 0; I < Blades; ++I)
        {
            // Draw every random value in its own statement: argument evaluation order is unspecified in C++.
            const double A = R.Unit() * Tau, DX = std::cos(A), DZ = std::sin(A), Dist = R.Unit() * Spread;
            const double H = Height * R.Range(.6, 1.15), W = Width * R.Range(.8, 1.2), B = Bend * R.Range(.5, 1.4);
            const Color C0 = Bottom.Shade(R.Range(.85, 1.1)), C1 = Top.Shade(R.Range(.85, 1.12));
            Blade(Out.Primary, {DX * Dist, 0, DZ * Dist}, DX, DZ, H, W, B, C0, C1);
        }
        return Out;
    }
    inline Model Flower(std::uint32_t Seed, Color Petal, Color CenterColor, Color Stem)
    {
        Model Out; Random R(Seed); Mesh& M = Out.Primary;
        const int Count = R.Int(3, 5);
        for (int F = 0; F < Count; ++F)
        {
            const Vec3 Base{R.Range(-.18, .18), 0, R.Range(-.18, .18)};
            const double H = R.Range(.25, .48);
            const Vec3 Lean{R.Range(-.06, .06), 0, R.Range(-.06, .06)};
            Tube(M, {Base, Base + Lean * .5 + Vec3{0, H * .5, 0}, Base + Lean + Vec3{0, H, 0}}, {.012, .01, .008}, 4, Stem.Shade(.6), Stem);
            const Vec3 Head = Base + Lean + Vec3{0, H, 0}, Below = Head - Vec3{0, 1, 0};
            const int Petals = 5 + R.Int(0, 2);
            const Color Tint = Petal.Shade(R.Range(.88, 1.1));
            for (int P = 0; P < Petals; ++P)
            {
                const double A = Tau * P / Petals + R.Unit() * .2;
                const Vec3 Out1 = Vec3{std::cos(A), .28, std::sin(A)} * .075, Side = Vec3{-std::sin(A), 0, std::cos(A)} * .03;
                Flat(M, Head, Head + Out1 + Side, Head + Out1 * 1.35, Tint.Shade(.85), Tint, Tint.Lightened(.1), &Below);
                Flat(M, Head, Head + Out1 * 1.35, Head + Out1 - Side, Tint.Shade(.85), Tint.Lightened(.1), Tint, &Below);
            }
            Prism(M, Head - Vec3{0, .01, 0}, {0, 1, 0}, .022, .02, .012, 5, CenterColor, CenterColor.Lightened(.2));
            for (int Leaf = 0; Leaf < 2; ++Leaf)
            {
                const double A = R.Unit() * Tau;
                Blade(M, Base + Vec3{0, .02, 0}, std::cos(A), std::sin(A), .14, .02, .08, Stem.Shade(.7), Stem, 2);
            }
        }
        return Out;
    }
    inline Model Shrub(std::uint32_t Seed, Color Leaf, int Lumps = 4)
    {
        Model Out; Random R(Seed);
        for (int I = 0; I < Lumps; ++I)
        {
            const double A = Tau * I / Lumps + R.Unit() * .6, Dist = R.Range(.15, .4), Size = R.Range(.38, .58);
            Blob(Out.Primary, {std::cos(A) * Dist, Size * .72, std::sin(A) * Dist}, {Size, Size * .8, Size}, Seed + I * 31, Leaf.Shade(R.Range(.88, 1.1)), 16, .16);
        }
        return Out;
    }
    inline Model Broadleaf(std::uint32_t Seed, Color Bark, Color Leaf, double Height = 6.5)
    {
        Model Out; Random R(Seed);
        auto Trunk = Branch(R, {0, 0, 0}, {0, 1, 0}, Height * .62, 5, .08);
        Trunk[0] = {0, -.25, 0};
        auto Radii = Taper(Trunk.size(), .42, .17); Radii[0] = .55;
        Tube(Out.Primary, Trunk, Radii, 9, Bark.Shade(.55), Bark);
        std::vector<Vec3> Ends{Trunk.back() + Vec3{0, .6, 0}};
        for (int B = 0; B < 4; ++B)
        {
            const double A = Tau * B / 4 + R.Unit() * .7;
            const auto Limb = Branch(R, Trunk[3 + B % 2], {std::cos(A), .9, std::sin(A)}, Height * R.Range(.26, .36), 3, .14);
            Tube(Out.Primary, Limb, Taper(Limb.size(), .16, .05), 6, Bark.Shade(.7), Bark);
            Ends.push_back(Limb.back());
        }
        for (std::size_t I = 0; I < Ends.size(); ++I)
        {
            const double Size = Height * R.Range(.2, .26) * (I == 0 ? 1.2 : 1.);
            Blob(Out.Canopy, Ends[I], {Size, Size * .78, Size}, Seed + static_cast<std::uint32_t>(I) * 17, Leaf.Shade(R.Range(.86, 1.08)), 44, .34);
        }
        return Out;
    }
    inline Model Conifer(std::uint32_t Seed, Color Bark, Color Needles, bool Snow = false, double Height = 9)
    {
        Model Out; Random R(Seed);
        Tube(Out.Primary, {{0, -.3, 0}, {0, Height * .3, 0}, {0, Height * .95, 0}}, {.36, .24, .05}, 8, Bark.Shade(.55), Bark);
        constexpr int Tiers = 6, Segments = 12;
        for (int T = 0; T < Tiers; ++T)
        {
            const double K = double(T) / Tiers;
            const double Top = Height * (.42 + .62 * K) + .6, Bottom = Height * (.18 + .6 * K);
            const double Radius = Height * (.3 - .23 * K) * R.Range(.92, 1.08);
            const Vec3 Apex{R.Range(-.05, .05), Top, R.Range(-.05, .05)};
            std::vector<Vec3> Rim;
            for (int S = 0; S < Segments; ++S)
            {
                const double A = Tau * S / Segments + T * .4, Rr = Radius * (S % 2 ? .74 : 1.) * R.Range(.9, 1.1);
                Rim.push_back({std::cos(A) * Rr, Bottom - (S % 2 ? 0. : .35) * Radius * .5, std::sin(A) * Rr});
            }
            const Vec3 Inner{0, Bottom + (Top - Bottom) * .25, 0}, Below{0, Bottom - Radius, 0}, Above = Inner + Vec3{0, Radius, 0};
            for (int S = 0; S < Segments; ++S)
            {
                const int N = (S + 1) % Segments;
                const Color CTop = Snow ? Hex("#e9f1f4") : Needles.Shade(1.12);
                const Color CRim = Snow && S % 2 ? Hex("#cfdde2") : Needles.Shade(.9);
                Flat(Out.Canopy, Apex, Rim[N], Rim[S], CTop, CRim, CRim, &Below);
                Flat(Out.Canopy, Inner, Rim[S], Rim[N], Needles.Shade(.38), Needles.Shade(.55), Needles.Shade(.55), &Above);
            }
        }
        return Out;
    }
    inline Model DeadTree(std::uint32_t Seed, Color Bark, double Height = 5.5)
    {
        Model Out; Random R(Seed);
        const auto Trunk = Branch(R, {0, -.25, 0}, {R.Range(-.15, .15), 1, R.Range(-.15, .15)}, Height, 6, .12);
        Tube(Out.Primary, Trunk, Taper(Trunk.size(), .34, .04), 8, Bark.Shade(.5), Bark);
        for (int B = 0; B < 5; ++B)
        {
            const double A = R.Unit() * Tau, Rise = R.Range(.3, 1), Reach = Height * R.Range(.25, .4);
            const auto Limb = Branch(R, Trunk[2 + B % 4], {std::cos(A), Rise, std::sin(A)}, Reach, 4, .25);
            Tube(Out.Primary, Limb, Taper(Limb.size(), .11, .015), 5, Bark.Shade(.7), Bark);
            const auto Twig = Branch(R, Limb[2], {-std::sin(A), .8, std::cos(A)}, Height * .14, 2, .3);
            Tube(Out.Primary, Twig, Taper(Twig.size(), .04, .01), 4, Bark, Bark);
        }
        return Out;
    }
    inline Model Palm(std::uint32_t Seed, Color Bark, Color Frond, double Height = 7)
    {
        Model Out; Random R(Seed);
        const double LA = R.Range(-1, 1), LB = R.Range(-1, 1), LL = std::max(1e-6, std::hypot(LA, LB));
        const double LeanX = LA / LL * Height * .22, LeanZ = LB / LL * Height * .22;
        std::vector<Vec3> Trunk; std::vector<double> Radii;
        for (int I = 0; I < 13; ++I)
        {
            const double T = I / 12.;
            Trunk.push_back({LeanX * T * T, T * Height - .25, LeanZ * T * T});
            // Alternating ring bulges read as the stacked leaf scars of a palm trunk.
            Radii.push_back((.28 + (.17 - .28) * T) * (I % 2 ? .94 : 1.08));
        }
        Tube(Out.Primary, Trunk, Radii, 8, Bark.Shade(.6), Bark);
        const Vec3 Crown = Trunk.back();
        for (int F = 0; F < 9; ++F)
        {
            const double A = Tau * F / 9 + R.Unit() * .3;
            const Vec3 Dir{std::cos(A), 0, std::sin(A)};
            const double Length = Height * R.Range(.38, .5);
            const Vec3 Side = Dir.Cross({0, 1, 0}).Normalized(), N = (Vec3{0, 1, 0} + Dir * .2).Normalized();
            Vec3 Previous = Crown;
            for (int S = 1; S < 9; ++S)
            {
                const double T = S / 8.;
                const Vec3 At = Crown + Dir * (Length * T) + Vec3{0, Length * (.45 * T - .9 * T * T), 0};
                const double W = std::sin(T * 3.141592653589793) * .42 + .04;
                const double W0 = std::sin((T - .125) * 3.141592653589793) * .42 + .04;
                const Vec3 Droop{0, -W * .35, 0};
                const Color C0 = Frond.Shade(.7 + .35 * (S - 1) / 8.), C1 = Frond.Shade(.7 + .35 * T);
                for (int Sign = -1; Sign <= 1; Sign += 2)
                {
                    const Vec3 O0 = Previous + Side * (Sign * W0) + Droop, O1 = At + Side * (Sign * W) + Droop;
                    Emit(Out.Canopy, V(Previous, N, C0), V(At, N, C1), V(O1, N, C1.Shade(.92)));
                    Emit(Out.Canopy, V(Previous, N, C0), V(O1, N, C1.Shade(.92)), V(O0, N, C0.Shade(.92)));
                }
                Previous = At;
            }
        }
        for (int C = 0; C < 3; ++C)
            Blob(Out.Primary, Crown + Vec3{std::cos(C * 2.1) * .2, -.25, std::sin(C * 2.1) * .2}, {.14, .14, .14}, Seed + C, Hex("#5a4026"));
        return Out;
    }
    inline Model Cactus(std::uint32_t Seed, Color Skin, double Height = 3.2)
    {
        Model Out; Random R(Seed);
        std::vector<Vec3> Body; std::vector<double> Radii;
        for (int I = 0; I < 9; ++I)
        {
            const double T = I / 8.;
            Body.push_back({0, T * Height - .2, 0});
            Radii.push_back(.34 * (T < .86 ? 1. : std::sqrt(std::max(.05, 1 - std::pow((T - .86) / .15, 2)))));
        }
        Tube(Out.Primary, Body, Radii, 14, Skin.Shade(.6), Skin, .84);
        const int Arms = R.Int(1, 3);
        for (int Arm = 0; Arm < Arms; ++Arm)
        {
            const double A = Tau * Arm / 3 + R.Unit() * .8;
            const Vec3 Dir{std::cos(A), 0, std::sin(A)};
            const double Y = Height * R.Range(.35, .55), Reach = R.Range(.55, .8), Rise = Height * R.Range(.22, .34);
            Tube(Out.Primary, {{0, Y, 0}, Dir * (Reach * .6) + Vec3{0, Y + .05, 0}, Dir * Reach + Vec3{0, Y + .3, 0}, Dir * Reach + Vec3{0, Y + Rise, 0}, Dir * Reach + Vec3{0, Y + Rise + .2, 0}},
                {.2, .2, .19, .17, .04}, 10, Skin.Shade(.7), Skin, .84);
        }
        return Out;
    }
    inline Model Reeds(std::uint32_t Seed, Color Stalk, Color Head)
    {
        Model Out; Random R(Seed);
        for (int I = 0; I < 14; ++I)
        {
            const double A = R.Unit() * Tau, DX = std::cos(A), DZ = std::sin(A), Dist = R.Unit() * .35, H = R.Range(.9, 1.6);
            const Vec3 Base{DX * Dist, 0, DZ * Dist};
            Blade(Out.Primary, Base, DX, DZ, H, .022, .18, Stalk.Shade(.55), Stalk, 4);
            if (I % 3 == 0)
            {
                const Vec3 Top = Base + Vec3{DX * .18, H * .97, DZ * .18};
                Tube(Out.Primary, {Top, Top + Vec3{0, .2, 0}}, {.03, .025}, 6, Head, Head.Lightened(.08));
            }
        }
        return Out;
    }
    inline Model Mushrooms(std::uint32_t Seed, Color Cap, Color Stem)
    {
        Model Out; Random R(Seed); Mesh& M = Out.Primary;
        const int Count = R.Int(3, 6);
        for (int I = 0; I < Count; ++I)
        {
            const Vec3 Base{R.Range(-.3, .3), 0, R.Range(-.3, .3)};
            const double H = R.Range(.14, .42), Rad = H * R.Range(.55, .8);
            const Vec3 Top = Base + Vec3{R.Range(-.04, .04), H, R.Range(-.04, .04)};
            Tube(M, {Base, Base + (Top - Base) * .5, Top}, {Rad * .24, Rad * .2, Rad * .22}, 6, Stem.Shade(.7), Stem);
            const Color C = Cap.Shade(R.Range(.88, 1.1));
            const Vec3 Inside = Top - Vec3{0, Rad, 0}, Under = Top + Vec3{0, Rad, 0}, CrownP = Top + Vec3{0, Rad * .5, 0};
            for (int S = 0; S < 10; ++S)
            {
                const double A0 = Tau * S / 10, A1 = Tau * (S + 1) / 10;
                const Vec3 E0 = Top + Vec3{std::cos(A0) * Rad, -Rad * .18, std::sin(A0) * Rad}, E1 = Top + Vec3{std::cos(A1) * Rad, -Rad * .18, std::sin(A1) * Rad};
                const Vec3 M0 = Top + Vec3{std::cos(A0) * Rad * .7, Rad * .32, std::sin(A0) * Rad * .7}, M1 = Top + Vec3{std::cos(A1) * Rad * .7, Rad * .32, std::sin(A1) * Rad * .7};
                Flat(M, E0, M1, E1, C.Shade(.9), C, C.Shade(.9), &Inside);
                Flat(M, E0, M0, M1, C.Shade(.9), C, C, &Inside);
                Flat(M, M0, CrownP, M1, C, C.Lightened(.12), C, &Inside);
                Flat(M, E1, Top, E0, Stem.Shade(.55), Stem.Shade(.4), Stem.Shade(.55), &Under);
            }
        }
        return Out;
    }
    inline Model Crystals(std::uint32_t Seed, Color Base, int Count = 6, double Height = 1.6, double Spread = .45, double Tip = .35)
    {
        Model Out; Random R(Seed);
        for (int I = 0; I < Count; ++I)
        {
            const double A = R.Unit() * Tau;
            const Vec3 Lean = Vec3{std::cos(A), 0, std::sin(A)} * R.Range(0, Spread);
            const double H = Height * R.Range(.45, 1.) * (I == 0 ? 1.25 : 1.);
            const Vec3 Axis = (Vec3{0, 1, 0} + Lean * (I == 0 ? 0. : 1.)).Normalized();
            Prism(Out.Primary, Lean * .25 - Vec3{0, .1, 0}, Axis, H * .16, H, H * Tip, 6, Base.Shade(.45), Base.Lightened(.25));
        }
        return Out;
    }
    inline Model Columns(std::uint32_t Seed, Color Base, double Height = 3.6)
    {
        Model Out; Random R(Seed);
        std::vector<std::pair<double, double>> Cells{{0, 0}};
        for (int I = 0; I < 6; ++I) Cells.push_back({std::cos(I * 3.141592653589793 / 3) * .86, std::sin(I * 3.141592653589793 / 3) * .86});
        for (int I = 0; I < 3; ++I) Cells.push_back({std::cos(I * 2.1 + .5) * 1.6, std::sin(I * 2.1 + .5) * 1.6});
        for (const auto& Cell : Cells)
        {
            const bool Center = std::hypot(Cell.first, Cell.second) < .1;
            const double H = Height * R.Range(.35, 1.) * (Center ? 1. : .8);
            Prism(Out.Primary, {Cell.first, -.3, Cell.second}, {R.Range(-.04, .04), 1, R.Range(-.04, .04)}, .48, H, 0, 6, Base.Shade(.62), Base.Shade(1.05));
        }
        return Out;
    }
    inline Model FallenLog(std::uint32_t Seed, Color Bark, Color Moss)
    {
        Model Out; Random R(Seed);
        const double Length = R.Range(3., 4.6);
        const auto Path = Branch(R, {-Length * .5, .2, 0}, {1, 0, 0}, Length, 5, .05);
        Tube(Out.Primary, Path, Taper(Path.size(), .32, .24), 9, Bark.Shade(.65), Bark);
        for (int I = 0; I < 3; ++I) Blob(Out.Primary, Path[1 + I] + Vec3{0, .24, 0}, {.42, .12, .3}, Seed + I, Moss, 6, .12);
        const auto Stub = Branch(R, Path[3], {0, 1, .4}, .7, 2, .2);
        Tube(Out.Primary, Stub, {.1, .07, .03}, 5, Bark, Bark);
        return Out;
    }
    inline Model Coral(std::uint32_t Seed, Color Base)
    {
        Model Out; Random R(Seed);
        for (int B = 0; B < 7; ++B)
        {
            const double A = R.Unit() * Tau;
            const auto Arm = Branch(R, {0, -.1, 0}, {std::cos(A) * .5, 1, std::sin(A) * .5}, R.Range(.5, .95), 4, .35);
            Tube(Out.Primary, Arm, Taper(Arm.size(), .07, .025), 6, Base.Shade(.6), Base.Lightened(.15));
            const auto Fork = Branch(R, Arm[2], {-std::sin(A), 1, std::cos(A)}, .3, 2, .3);
            Tube(Out.Primary, Fork, Taper(Fork.size(), .04, .02), 5, Base, Base.Lightened(.2));
        }
        return Out;
    }
    inline Model Stone(std::uint32_t Seed, bool Boulder)
    {
        // Ground pebbles stay at 120 triangles; boulders get extra lumps for broken silhouettes.
        Model Out;
        Blob(Out.Primary, {0, 0, 0}, {.5, .38, .44}, Seed, {1, 1, 1});
        if (Boulder) Blob(Out.Primary, {.12, .08, -.06}, {.36, .3, .34}, Seed + 7, {1, 1, 1});
        return Out;
    }

    // ------------------------------------------------------------------ catalog entries and scatter

    struct Entry
    {
        std::string Kind;
        int Count = 0;
        std::vector<Color> Colors;
        double Patch = -1, MinRadius = 0, Height = 1;
        bool Snow = false, Solid = false, SmallCrystal = false, Moss = false, HasGlow = false;
        Color Glow;
        std::string Water = "land";
    };
    inline const std::vector<std::string>& SolidKinds() { static const std::vector<std::string> K{"broadleaf", "conifer", "dead", "palm", "cactus", "columns", "boulder", "spike"}; return K; }
    inline const std::vector<std::string>& SmallKinds() { static const std::vector<std::string> K{"grass", "fern", "flower", "pebble", "mushroom", "coral", "reeds"}; return K; }
    inline bool Contains(const std::vector<std::string>& List, const std::string& Value) { return std::find(List.begin(), List.end(), Value) != List.end(); }
    inline bool IsSolid(const Entry& E) { return E.Solid || Contains(SolidKinds(), E.Kind); }
    inline bool IsSmall(const Entry& E) { return Contains(SmallKinds(), E.Kind); }
    inline int VariantCount(const std::string& Kind)
    {
        static const std::vector<std::string> Three{"broadleaf", "conifer", "dead", "palm", "cactus", "crystal", "columns", "spike", "shrub", "coral"};
        return Contains(Three, Kind) ? 3 : 2;
    }
    inline Color Pick(const Entry& E, std::size_t Index) { return Index < E.Colors.size() ? E.Colors[Index] : Color{}; }
    // Builds one geometry variant of a catalog entry, mirroring godot/scripts/biome_flora.gd.
    inline Model Build(const Entry& E, std::uint32_t Seed, int Variant)
    {
        const std::uint32_t S = Seed + static_cast<std::uint32_t>(Variant) * 7919u;
        const std::string& K = E.Kind;
        if (K == "grass") return Grass(S, Pick(E, 0), Pick(E, 1), 11, .55 * E.Height);
        if (K == "fern") return Grass(S, Pick(E, 0), Pick(E, 1), 8, .5, .085, .08, .55);
        if (K == "flower") return Flower(S, Pick(E, 0), Pick(E, 1), Pick(E, 2));
        if (K == "shrub") return Shrub(S, Pick(E, 0), 3 + Variant);
        if (K == "broadleaf") return Broadleaf(S, Pick(E, 0), Pick(E, 1), 6.5 + Variant * .8);
        if (K == "conifer") return Conifer(S, Pick(E, 0), Pick(E, 1), E.Snow, (8. + Variant * 1.4) * E.Height);
        if (K == "dead") return DeadTree(S, Pick(E, 0), 5. + Variant * .9);
        if (K == "palm") return Palm(S, Pick(E, 0), Pick(E, 1), 6.4 + Variant * .9);
        if (K == "cactus") return Cactus(S, Pick(E, 0), 2.6 + Variant * .6);
        if (K == "reeds") return Reeds(S, Pick(E, 0), Pick(E, 1));
        if (K == "mushroom") return Mushrooms(S, Pick(E, 0), Pick(E, 1));
        if (K == "crystal") return E.SmallCrystal ? Crystals(S, Pick(E, 0), 4, .6, .5, .4) : Crystals(S, Pick(E, 0), 7 + Variant, 2.2 + Variant * .5, .4, .32);
        if (K == "spike") return Crystals(S, Pick(E, 0), 5 + Variant, 2.4 + Variant * .5, .3, .8);
        if (K == "columns") return Columns(S, Pick(E, 0), 3.2 + Variant * .8);
        if (K == "log") return FallenLog(S, Pick(E, 0), Pick(E, 1));
        if (K == "coral") return Coral(S, Pick(E, 0));
        if (K == "pebble") return Stone(S, false);
        if (K == "boulder") return Stone(S, true);
        return {};
    }

    struct Clearing { double X = 0, Z = 0, Large = 0, Small = 0; };
    struct Trail { double AX = 0, AZ = 0, BX = 0, BZ = 0, Large = 0, Small = 0; };
    struct Box { double X = 0, Z = 0, W = 0, D = 0; bool Has(double PX, double PZ) const { return PX >= X && PX < X + W && PZ >= Z && PZ < Z + D; } };
    struct Water { bool Present = false; double Level = 0; bool LavaBox = false; Box Lava; };
    struct Layout
    {
        double Span = 78;
        std::vector<Clearing> Clearings;
        std::vector<Trail> Trails;
        std::vector<Box> Landmarks;
        Water Liquid;
    };
    inline bool Clear(double X, double Z, const Layout& L, bool Small)
    {
        for (const Clearing& C : L.Clearings)
            if (std::hypot(X - C.X, Z - C.Z) < (Small ? C.Small : C.Large)) return false;
        for (const Trail& T : L.Trails)
        {
            const double DX = T.BX - T.AX, DZ = T.BZ - T.AZ, Len = DX * DX + DZ * DZ;
            const double K = Len > 0 ? std::clamp(((X - T.AX) * DX + (Z - T.AZ) * DZ) / Len, 0., 1.) : 0.;
            if (std::hypot(X - (T.AX + DX * K), Z - (T.AZ + DZ * K)) < (Small ? T.Small : T.Large)) return false;
        }
        return true;
    }
    struct Instance { double X = 0, Y = 0, Z = 0, Yaw = 0, TiltAxisX = 1, TiltAxisZ = 0, Tilt = 0, Scale = 1; int Variant = 0; double Jitter = 0; };
    // Rejection sampling over the region disc, honouring clearings, trails, landmark districts and water lines.
    inline std::vector<Instance> Scatter(const Entry& E, const Layout& L, const std::function<double(double, double)>& Ground, Random& R, int Variants)
    {
        std::vector<Instance> Placed;
        const bool Small = IsSmall(E), Solid = IsSolid(E);
        const double Min = E.MinRadius;
        long Attempts = 0;
        while (static_cast<int>(Placed.size()) < E.Count && Attempts < static_cast<long>(E.Count) * 14)
        {
            ++Attempts;
            const double Rad = std::sqrt(R.Range(Min * Min, L.Span * L.Span)), A = R.Unit() * Tau;
            const double X = std::cos(A) * Rad, Z = std::sin(A) * Rad;
            if (!Clear(X, Z, L, Small)) continue;
            bool Blocked = false;
            for (const Box& B : L.Landmarks) Blocked = Blocked || B.Has(X, Z);
            if (Blocked) continue;
            const double Y = Ground(X, Z);
            if (L.Liquid.Present)
            {
                const bool Wet = !L.Liquid.LavaBox || L.Liquid.Lava.Has(X, Z);
                const double Level = L.Liquid.Level;
                if (Wet)
                {
                    if (E.Water == "land" && Y < Level + .2) continue;
                    if (E.Water == "shore" && (Y < Level - .35 || Y > Level + .95)) continue;
                    if (E.Water == "under" && (Y > Level - .25 || Y < Level - 2.6)) continue;
                }
            }
            else if (E.Water != "land") continue;
            if (E.Patch >= 0)
            {
                const double Mask = NexoRules::Noise(X * .045 + 31, Z * .045 + 7);
                if (Mask < E.Patch * R.Unit()) continue;
            }
            Instance I;
            I.X = X; I.Z = Z; I.Yaw = R.Unit() * Tau;
            I.Scale = E.Kind == "boulder" ? R.Range(1.2, 2.6) : E.Kind == "pebble" ? R.Range(.18, .55) : R.Range(.75, 1.3);
            I.Y = Y - (E.Kind == "boulder" ? .12 : .04);
            if (E.Kind == "pebble" || E.Kind == "boulder" || E.Kind == "log")
            {
                const double TX = R.Range(-1, 1), TZ = R.Range(-1, 1), TL = std::max(1e-6, std::hypot(TX, TZ));
                I.TiltAxisX = TX / TL; I.TiltAxisZ = TZ / TL; I.Tilt = R.Range(-.25, .25);
            }
            else if (!Solid) I.Tilt = R.Range(-.08, .08);
            I.Variant = static_cast<int>(R.Next() % static_cast<std::uint32_t>(std::max(1, Variants)));
            I.Jitter = R.Unit();
            Placed.push_back(I);
        }
        return Placed;
    }
    inline int VisibleCount(int Total, bool Solid, double Density)
    {
        // Collidable kinds stay identical in every profile so nothing invisible blocks the player.
        return Solid ? Total : std::max(0, static_cast<int>(std::ceil(Total * Density)));
    }
}
