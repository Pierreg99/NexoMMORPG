#pragma once
// Engine-independent building blocks for the procedural bosses (NexoDreadDragon.h, NexoWarden.h):
// vectors and quaternions with Godot's conventions, a skinned triangle surface with smooth normals,
// and the loft helpers of godot/scripts/dread_dragon.gd and hypergod_mesh.gd. Y-up metres like the
// Godot client; the Unreal adapter converts to Z-up centimetres. Also compiled by unreal/Tests/bosses.cpp.
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <functional>
#include <map>
#include <string>
#include <tuple>
#include <vector>

namespace NexoProcedural
{
    constexpr double Pi = 3.14159265358979323846;
    constexpr double Tau = 2. * Pi;

    struct V3
    {
        double X = 0, Y = 0, Z = 0;
        V3 operator+(const V3& O) const { return {X + O.X, Y + O.Y, Z + O.Z}; }
        V3 operator-(const V3& O) const { return {X - O.X, Y - O.Y, Z - O.Z}; }
        V3 operator-() const { return {-X, -Y, -Z}; }
        V3 operator*(double S) const { return {X * S, Y * S, Z * S}; }
        V3& operator+=(const V3& O) { X += O.X; Y += O.Y; Z += O.Z; return *this; }
        double Dot(const V3& O) const { return X * O.X + Y * O.Y + Z * O.Z; }
        V3 Cross(const V3& O) const { return {Y * O.Z - Z * O.Y, Z * O.X - X * O.Z, X * O.Y - Y * O.X}; }
        double Length() const { return std::sqrt(Dot(*this)); }
        V3 Normalized() const { const double L = Length(); return L > 1e-12 ? *this * (1. / L) : V3{0, 1, 0}; }
        V3 Lerp(const V3& O, double T) const { return *this + (O - *this) * T; }
        bool Finite() const { return std::isfinite(X) && std::isfinite(Y) && std::isfinite(Z); }
    };
    inline V3 operator*(double S, const V3& V) { return V * S; }

    struct Quat
    {
        double X = 0, Y = 0, Z = 0, W = 1;
        Quat operator*(const Quat& B) const
        {
            return {W * B.X + X * B.W + Y * B.Z - Z * B.Y, W * B.Y - X * B.Z + Y * B.W + Z * B.X,
                W * B.Z + X * B.Y - Y * B.X + Z * B.W, W * B.W - X * B.X - Y * B.Y - Z * B.Z};
        }
        Quat Inverse() const { return {-X, -Y, -Z, W}; }
        V3 Rotate(const V3& V) const
        {
            const V3 Q{X, Y, Z};
            const V3 T = Q.Cross(V) * 2.;
            return V + T * W + Q.Cross(T);
        }
        static Quat Axis(const V3& A, double Angle)
        {
            const V3 N = A.Normalized();
            const double S = std::sin(Angle * .5);
            return {N.X * S, N.Y * S, N.Z * S, std::cos(Angle * .5)};
        }
        // Godot's Quaternion.from_euler: YXZ order, i.e. Y * X * Z.
        static Quat Euler(double Pitch, double Yaw = 0, double Roll = 0)
        {
            return Axis({0, 1, 0}, Yaw) * Axis({1, 0, 0}, Pitch) * Axis({0, 0, 1}, Roll);
        }
        // Shortest arc from one unit direction to another.
        static Quat Arc(const V3& From, const V3& To)
        {
            const V3 A = From.Normalized(), B = To.Normalized();
            const double D = A.Dot(B);
            if (D > .999999) return {};
            if (D < -.999999) return Axis(std::abs(A.X) < .9 ? A.Cross({1, 0, 0}) : A.Cross({0, 1, 0}), Pi);
            const V3 C = A.Cross(B);
            const double S = std::sqrt((1. + D) * 2.);
            return {C.X / S, C.Y / S, C.Z / S, S * .5};
        }
    };

    inline double Clamp(double V, double Lo, double Hi) { return std::max(Lo, std::min(Hi, V)); }
    inline double Lerp(double A, double B, double T) { return A + (B - A) * T; }
    // Godot's smoothstep (also for From > To).
    inline double Smooth(double From, double To, double X)
    {
        if (std::abs(To - From) < 1e-12) return X < From ? 0. : 1.;
        const double T = Clamp((X - From) / (To - From), 0., 1.);
        return T * T * (3. - 2. * T);
    }
    // Godot's ease(x, curve).
    inline double Ease(double X, double Curve)
    {
        X = Clamp(X, 0., 1.);
        if (Curve > 0) return Curve < 1 ? 1 - std::pow(1 - X, 1 / Curve) : std::pow(X, Curve);
        if (Curve < 0) return X < .5 ? std::pow(X * 2, -Curve) * .5 : (1 - std::pow(1 - (X - .5) * 2, -Curve)) * .5 + .5;
        return 0;
    }
    inline double Gauss(double X, double Width) { return std::exp(-X * X / (Width * Width)); }
    inline double SignOf(double V) { return V > 0 ? 1. : (V < 0 ? -1. : 0.); }

    struct Rgba { double R = 1, G = 1, B = 1, A = 1; };

    // Up to four bone influences per vertex, strongest first, normalised.
    using Weights = std::map<int, double>;

    struct Vertex
    {
        V3 P, N;
        double U = 0, V = 0;
        Rgba C;
        std::array<int, 4> Bones{{0, 0, 0, 0}};
        std::array<double, 4> W{{1, 0, 0, 0}};
    };

    // Indexed triangle surface. Winding follows Godot: a triangle (A, B, C) faces (A - C) x (A - B).
    struct Surface
    {
        std::vector<Vertex> Vertices;
        std::vector<int> Indices;
        // Applied to positions as they are added: P' = Origin + P * Scale (the dragon head grows this way).
        V3 Origin;
        double Scale = 1.;

        int Add(const V3& P, double U, double V, const Rgba& C, const Weights& W)
        {
            Vertex Out;
            Out.P = Origin + P * Scale;
            Out.U = U; Out.V = V; Out.C = C;
            std::vector<std::pair<int, double>> Sorted(W.begin(), W.end());
            std::stable_sort(Sorted.begin(), Sorted.end(), [](const auto& A, const auto& B) { return A.second > B.second; });
            double Total = 0;
            for (std::size_t K = 0; K < Sorted.size() && K < 4; ++K) Total += std::max(0., Sorted[K].second);
            for (int K = 0; K < 4; ++K)
            {
                const bool Has = K < int(Sorted.size()) && Total > 0;
                Out.Bones[K] = Has ? Sorted[K].first : 0;
                Out.W[K] = Has ? std::max(0., Sorted[K].second) / Total : 0.;
            }
            if (Total <= 0) { Out.Bones[0] = W.empty() ? 0 : W.begin()->first; Out.W[0] = 1; }
            Vertices.push_back(Out);
            return int(Vertices.size()) - 1;
        }
        void Tri(int A, int B, int C) { Indices.push_back(A); Indices.push_back(B); Indices.push_back(C); }
        std::size_t Triangles() const { return Indices.size() / 3; }
        // Smooth normals averaged over coincident positions, so UV seams and caps shade without cracks.
        void ComputeNormals()
        {
            std::map<std::tuple<long long, long long, long long>, V3> Sum;
            const auto Key = [](const V3& P) { return std::make_tuple(std::llround(P.X * 1e5), std::llround(P.Y * 1e5), std::llround(P.Z * 1e5)); };
            for (std::size_t I = 0; I + 2 < Indices.size(); I += 3)
            {
                const V3& A = Vertices[Indices[I]].P; const V3& B = Vertices[Indices[I + 1]].P; const V3& C = Vertices[Indices[I + 2]].P;
                const V3 Face = (A - C).Cross(A - B);
                for (int K = 0; K < 3; ++K) Sum[Key(Vertices[Indices[I + K]].P)] += Face;
            }
            for (Vertex& V : Vertices)
            {
                const auto It = Sum.find(Key(V.P));
                V.N = It != Sum.end() && It->second.Length() > 1e-12 ? It->second.Normalized() : V3{0, 1, 0};
            }
        }
    };

    using Ring = std::vector<int>;

    inline void Stitch(Surface& S, const Ring& A, const Ring& B)
    {
        for (std::size_t J = 0; J + 1 < A.size(); ++J) { S.Tri(A[J], A[J + 1], B[J]); S.Tri(A[J + 1], B[J + 1], B[J]); }
    }
    inline void Cap(Surface& S, const Ring& R, const V3& Center, const Rgba& C, const Weights& W, bool AtStart)
    {
        const int Middle = S.Add(Center, .5, .5, C, W);
        for (std::size_t J = 0; J + 1 < R.size(); ++J)
        {
            if (AtStart) S.Tri(Middle, R[J + 1], R[J]);
            else S.Tri(Middle, R[J], R[J + 1]);
        }
    }

    // Tube through Points with half extents (across, up), parallel-transported frames (dread_dragon.gd _tube).
    inline std::vector<Ring> Tube(Surface& S, const std::vector<V3>& Points, const std::vector<std::pair<double, double>>& Sizes,
        const std::vector<Weights>& W, const std::vector<Rgba>& Colors, int Sides, const V3& Ref, double UvScale = 1.)
    {
        std::vector<Ring> Rings;
        V3 Right;
        double V = 0;
        const std::size_t Count = Points.size();
        for (std::size_t I = 0; I < Count; ++I)
        {
            const V3& P = Points[I];
            const V3 Tangent = (Points[std::min(I + 1, Count - 1)] - Points[I > 0 ? I - 1 : 0]).Normalized();
            if (I == 0)
            {
                Right = Ref.Cross(Tangent);
                if (Right.Length() < .01) Right = V3{1, 0, 0}.Cross(Tangent);
            }
            Right = (Right - Tangent * Right.Dot(Tangent)).Normalized();
            const V3 Up = Tangent.Cross(Right);
            const double SX = Sizes[I].first, SY = Sizes[I].second;
            if (I > 0) V += (P - Points[I - 1]).Length() / std::max(.02, Tau * (SX + SY) * .5) * UvScale;
            Ring R;
            for (int J = 0; J <= Sides; ++J)
            {
                const double A = double(J) / Sides * Tau;
                R.push_back(S.Add(P + Right * (std::sin(A) * SX) + Up * (std::cos(A) * SY), double(J) / Sides * UvScale, V, Colors[I], W[I]));
            }
            Rings.push_back(R);
        }
        for (std::size_t I = 0; I + 1 < Rings.size(); ++I) Stitch(S, Rings[I], Rings[I + 1]);
        return Rings;
    }

    // Tapered spike along a quadratic Bezier, base to tip (horns, teeth, claws, fins).
    inline void Horn(Surface& S, const V3& A, const V3& B, const V3& C, double Radius, const Weights& W, const Rgba& Base, const Rgba& Tip,
        int Sides = 7, int Steps = 6, double FlatX = 1, double FlatY = 1, const V3& Ref = {0, 1, 0})
    {
        std::vector<V3> P; std::vector<std::pair<double, double>> Sz; std::vector<Weights> Ws; std::vector<Rgba> Cs;
        for (int K = 0; K <= Steps; ++K)
        {
            const double F = double(K) / Steps;
            P.push_back(A.Lerp(B, F).Lerp(B.Lerp(C, F), F));
            const double R = Radius * std::pow(1. - F, .85);
            Sz.push_back({R * FlatX, R * FlatY});
            Ws.push_back(W);
            const double G = std::pow(F, .7);
            Cs.push_back({Lerp(Base.R, Tip.R, G), Lerp(Base.G, Tip.G, G), Lerp(Base.B, Tip.B, G), 1});
        }
        Tube(S, P, Sz, Ws, Cs, Sides, Ref);
    }

    // Orthonormal basis as three axes.
    struct Basis
    {
        V3 X{1, 0, 0}, Y{0, 1, 0}, Z{0, 0, 1};
        // Godot's Basis.looking_at(target, up): -Z looks at target.
        static Basis LookingAt(const V3& Target, const V3& Up)
        {
            Basis B;
            B.Z = (-Target).Normalized();
            B.X = Up.Cross(B.Z).Normalized();
            B.Y = B.Z.Cross(B.X);
            return B;
        }
        // Godot's Basis.rotated(axis, angle): every axis turned by the rotation.
        Basis Rotated(const V3& Axis, double Angle) const
        {
            const Quat Q = Quat::Axis(Axis, Angle);
            Basis B;
            B.X = Q.Rotate(X); B.Y = Q.Rotate(Y); B.Z = Q.Rotate(Z);
            return B;
        }
    };

    inline void Ellipsoid(Surface& S, const V3& Center, const V3& Radii, const Basis& B, const Weights& W, const Rgba& C, int Rings = 6, int Sides = 10)
    {
        std::vector<V3> P; std::vector<std::pair<double, double>> Sz; std::vector<Weights> Ws; std::vector<Rgba> Cs;
        for (int K = 0; K <= Rings; ++K)
        {
            const double Phi = double(K) / Rings * Pi;
            P.push_back(Center - B.Z * (std::cos(Phi) * Radii.Z));
            const double F = std::max(std::sin(Phi), .001);
            Sz.push_back({Radii.X * F, Radii.Y * F});
            Ws.push_back(W); Cs.push_back(C);
        }
        Tube(S, P, Sz, Ws, Cs, Sides, B.Y);
    }

    inline V3 Catmull(const V3& P0, const V3& P1, const V3& P2, const V3& P3, double T)
    {
        const double T2 = T * T, T3 = T2 * T;
        return (P1 * 2. + (P2 - P0) * T + (P0 * 2. - P1 * 5. + P2 * 4. - P3) * T2 + (P1 * 3. - P0 - P2 * 3. + P3) * T3) * .5;
    }

    // Row lookup with smoothstep blending between rows keyed by column 0.
    template <std::size_t N, std::size_t M>
    inline double Table(const std::array<std::array<double, M>, N>& Rows, double Key, int Column)
    {
        if (Key <= Rows[0][0]) return Rows[0][Column];
        for (std::size_t I = 0; I + 1 < N; ++I)
            if (Key <= Rows[I + 1][0]) return Lerp(Rows[I][Column], Rows[I + 1][Column], Smooth(0, 1, (Key - Rows[I][0]) / (Rows[I + 1][0] - Rows[I][0])));
        return Rows[N - 1][Column];
    }

    inline std::vector<double> Steps(double From, double To, double Step)
    {
        std::vector<double> Out;
        for (double Y = From; Y < To - 1e-4; Y += Step) Out.push_back(Y);
        Out.push_back(To);
        return Out;
    }

    // Vertical loft (hypergod_mesh.gd _vloft): Shape(height, theta) with theta 0 facing +Z, turning toward -X.
    inline std::vector<Ring> VLoft(Surface& S, const std::vector<double>& Heights, const std::function<V3(double, double)>& Shape, int Sides,
        double UScale, double VScale, const Rgba& C = {}, const Weights& W = {{0, 1.}})
    {
        std::vector<Ring> Rings;
        for (double Y : Heights)
        {
            Ring R;
            for (int J = 0; J <= Sides; ++J)
            {
                const double A = double(J) / Sides * Tau;
                R.push_back(S.Add(Shape(Y, A), double(J) / Sides * UScale, Y * VScale, C, W));
            }
            Rings.push_back(R);
        }
        for (std::size_t I = 0; I + 1 < Rings.size(); ++I) Stitch(S, Rings[I], Rings[I + 1]);
        return Rings;
    }

    // Godot primitive stand-ins for the Warden: torus around Y, cylinder along Y, unit box, sphere.
    inline void Torus(Surface& S, double Inner, double Outer, int Rings = 32, int Segments = 8, const V3& Offset = {}, const V3& Scale = {1, 1, 1})
    {
        const double Major = (Inner + Outer) * .5, Minor = (Outer - Inner) * .5;
        std::vector<Ring> Loops;
        for (int I = 0; I <= Rings; ++I)
        {
            const double A = double(I) / Rings * Tau;
            Ring R;
            for (int J = 0; J <= Segments; ++J)
            {
                const double B = double(J) / Segments * Tau;
                const V3 P{std::cos(A) * (Major + Minor * std::cos(B)), Minor * std::sin(B), std::sin(A) * (Major + Minor * std::cos(B))};
                R.push_back(S.Add(Offset + V3{P.X * Scale.X, P.Y * Scale.Y, P.Z * Scale.Z}, double(I) / Rings, double(J) / Segments, {}, {{0, 1.}}));
            }
            Loops.push_back(R);
        }
        // Rings run around Y, segments around the tube; stitched this way round the faces point outward.
        for (std::size_t I = 0; I + 1 < Loops.size(); ++I) Stitch(S, Loops[I + 1], Loops[I]);
    }
    inline void Cylinder(Surface& S, double Top, double Bottom, double Height, int Sides = 16, const V3& Offset = {})
    {
        auto Rings = VLoft(S, {-Height * .5, Height * .5}, [&](double Y, double A) {
            const double R = Y < 0 ? Bottom : Top;
            return Offset + V3{-std::sin(A) * R, Y, std::cos(A) * R};
        }, Sides, 1, 1);
        Cap(S, Rings.front(), Offset + V3{0, -Height * .5, 0}, {}, {{0, 1.}}, true);
        Cap(S, Rings.back(), Offset + V3{0, Height * .5, 0}, {}, {{0, 1.}}, false);
    }
    inline void Sphere(Surface& S, double Radius, const V3& Offset = {}, const V3& Scale = {1, 1, 1}, int Sides = 16, int Rings = 8)
    {
        Ellipsoid(S, Offset, {Radius * Scale.X, Radius * Scale.Y, Radius * Scale.Z}, Basis::LookingAt({0, -1, 0}, {0, 0, 1}), {{0, 1.}}, {}, Rings, Sides);
    }
    inline void Box(Surface& S, const V3& Center, const V3& Size)
    {
        const V3 H = Size * .5;
        const V3 Faces[6][3] = {{{1, 0, 0}, {0, 1, 0}, {0, 0, 1}}, {{-1, 0, 0}, {0, 1, 0}, {0, 0, -1}}, {{0, 1, 0}, {0, 0, 1}, {1, 0, 0}},
            {{0, -1, 0}, {0, 0, 1}, {-1, 0, 0}}, {{0, 0, 1}, {0, 1, 0}, {-1, 0, 0}}, {{0, 0, -1}, {0, 1, 0}, {1, 0, 0}}};
        for (const auto& F : Faces)
        {
            const V3 N = F[0], U = F[1], R = F[2];
            const V3 C = Center + V3{N.X * H.X, N.Y * H.Y, N.Z * H.Z};
            const V3 DU{U.X * H.X, U.Y * H.Y, U.Z * H.Z}, DR{R.X * H.X, R.Y * H.Y, R.Z * H.Z};
            const int A = S.Add(C - DR - DU, 0, 0, {}, {{0, 1.}}), B = S.Add(C + DR - DU, 1, 0, {}, {{0, 1.}});
            const int D = S.Add(C + DR + DU, 1, 1, {}, {{0, 1.}}), E = S.Add(C - DR + DU, 0, 1, {}, {{0, 1.}});
            // Face outward: (A - C) x (A - B) along N.
            const V3 Probe = (S.Vertices[A].P - S.Vertices[D].P).Cross(S.Vertices[A].P - S.Vertices[B].P);
            if (Probe.Dot(N) > 0) { S.Tri(A, B, D); S.Tri(A, D, E); }
            else { S.Tri(A, D, B); S.Tri(A, E, D); }
        }
    }
}
