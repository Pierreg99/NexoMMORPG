#pragma once
// Engine-independent port of godot/scripts/nexus_warden.gd: the Nexus Warden, a knight in full plate
// that stands in for the anchor guardians, the Nexus-Waechter boss and the rift guards. The armor
// pieces are rigid parts on a joint hierarchy (plate does not stretch). Build() bakes each joint's
// parts into one surface per material role in joint space; Evaluate() gives the joint rotations of
// the procedural clips. Y-up metres facing +Z, feet at y = 0, about 2.7 m tall. Also compiled by
// unreal/Tests/bosses.cpp.
#include "NexoProcedural.h"

namespace NexoWarden
{
    using namespace NexoProcedural;

    enum class Role { Armor, Plain, Gold, Visor, Cape, Blade, Count };
    inline const char* RoleName(Role R)
    {
        static const char* Names[] = {"armor", "plain", "gold", "visor", "cape", "blade"};
        return Names[int(R)];
    }

    struct Joint { std::string Name; int Parent = -1; V3 At; V3 Fixed; };
    inline const std::vector<Joint>& Joints()
    {
        static const std::vector<Joint> List = [] {
            std::vector<Joint> J;
            const auto Add = [&J](const std::string& Name, int Parent, const V3& At, const V3& Fixed = {}) { J.push_back({Name, Parent, At, Fixed}); return int(J.size()) - 1; };
            const int Hips = Add("hips", -1, {0, 1.25, 0});
            const int SpineJ = Add("spine", Hips, {0, .14, 0});
            Add("neck", SpineJ, {0, .93, 0});
            for (const auto& [N, S] : {std::pair<std::string, double>{"l", -1.}, {"r", 1.}})
            {
                const int Shoulder = Add("shoulder_" + N, SpineJ, {S * .47, .64, 0});
                const int Elbow = Add("elbow_" + N, Shoulder, {0, -.4, 0});
                const int Wrist = Add("wrist_" + N, Elbow, {0, -.38, 0});
                // The greatsword sits in the right fist, blade forward.
                if (S > 0) Add("weapon", Wrist, {0, -.17, .07}, {Pi / 2, 0, 0});
                const int Hip = Add("hip_" + N, Hips, {S * .15, -.04, 0});
                const int Knee = Add("knee_" + N, Hip, {0, -.58, 0});
                Add("ankle_" + N, Knee, {0, -.55, 0});
            }
            return J;
        }();
        return List;
    }
    inline int JointIndex(const std::string& Name)
    {
        const auto& J = Joints();
        for (std::size_t I = 0; I < J.size(); ++I) if (J[I].Name == Name) return int(I);
        return -1;
    }

    // ------------------------------------------------------------------ part meshes (hypergod_mesh.gd helpers)

    inline const Weights One{{0, 1.}};
    inline const Rgba White{};

    inline std::vector<Ring> PartTube(Surface& M, const std::vector<V3>& Points, const std::vector<std::pair<double, double>>& Sizes, int Sides, const V3& Ref)
    {
        return Tube(M, Points, Sizes, std::vector<Weights>(Points.size(), One), std::vector<Rgba>(Points.size(), White), Sides, Ref, 2.);
    }
    inline void Spike(Surface& M, const V3& A, const V3& B, const V3& C, double Radius, int Sides = 6, double FlatX = 1, double FlatY = 1)
    {
        std::vector<V3> P; std::vector<std::pair<double, double>> Sz;
        for (int K = 0; K < 6; ++K)
        {
            const double F = K / 5.;
            P.push_back(A.Lerp(B, F).Lerp(B.Lerp(C, F), F));
            const double R = Radius * std::pow(1. - F, .8);
            Sz.push_back({FlatX * R, FlatY * R});
        }
        PartTube(M, P, Sz, Sides, {0, 1, 0});
    }

    inline Surface Shell(double Radius, double Depth, double PolarMax, int Sides)
    {
        Surface M;
        VLoft(M, Steps(0, 1, .125), [=](double F, double A) {
            const double Polar = Lerp(PolarMax, .02, F);
            return V3{-std::sin(A) * Radius * std::sin(Polar), Radius * Depth * std::cos(Polar), std::cos(A) * Radius * std::sin(Polar)};
        }, Sides, 2, 2);
        return M;
    }

    inline Surface Limb(double Length, std::pair<double, double> Top, std::pair<double, double> Bottom, double Ridge, int Sides)
    {
        Surface M;
        auto Rings = VLoft(M, Steps(-Length, 0, Length / 8.), [=](double Y, double A) {
            const double F = -Y / Length;
            const double RX = Lerp(Top.first, Bottom.first, F), RY = Lerp(Top.second, Bottom.second, F);
            const double Front = std::max(std::cos(A), 0.);
            // A raised keel down the front of the plate and a slight flare at both ends.
            const double Keel = Ridge * std::pow(Front, 12.);
            const double Flare = 1. + .08 * (std::pow(1. - F, 8.) + std::pow(F, 8.));
            return V3{-std::sin(A) * RX * Flare, Y, std::cos(A) * (RY * Flare + Keel)};
        }, Sides, 2, 3);
        Cap(M, Rings.front(), {0, -Length, 0}, White, One, true);
        Cap(M, Rings.back(), {}, White, One, false);
        return M;
    }

    inline Surface Torso()
    {
        static const std::array<std::array<double, 3>, 7> T{{{{0, .3, .22}}, {{.15, .33, .24}}, {{.35, .4, .28}}, {{.55, .47, .31}}, {{.7, .46, .27}}, {{.8, .3, .2}}, {{.86, .14, .12}}}};
        Surface M;
        auto Rings = VLoft(M, Steps(0, .86, .04), [](double Y, double A) {
            const double W = Table(T, Y, 1), D = Table(T, Y, 2);
            const double X = -std::sin(A) * W;
            const double Front = std::max(std::cos(A), 0.);
            double Z = std::cos(A) * D;
            // A keel ridge down the breastplate, pectoral plates and a channel along the back.
            const double Keel = .035 * Gauss(X, .05) * Smooth(.25, .45, Y);
            const double Pec = .03 * Gauss(std::abs(X) - .2, .1) * Gauss(Y - .56, .12);
            Z += (Keel + Pec) * std::pow(Front, 1.5);
            Z -= .02 * Gauss(X, .05) * std::max(-std::cos(A), 0.);
            return V3{X, Y, Z};
        }, 32, 3, 2.5);
        Cap(M, Rings.front(), {}, White, One, true);
        Cap(M, Rings.back(), {0, .86, 0}, White, One, false);
        return M;
    }

    inline Surface Helm(bool Boss)
    {
        static const std::array<std::array<double, 3>, 7> T{{{{0, .12, .13}}, {{.08, .15, .17}}, {{.2, .16, .19}}, {{.3, .155, .18}}, {{.38, .12, .14}}, {{.42, .05, .06}}, {{.435, .005, .005}}}};
        Surface M;
        auto Rings = VLoft(M, Steps(0, .435, .02), [Boss](double Y, double A) {
            const double W = Table(T, Y, 1), D = Table(T, Y, 2);
            const double Front = std::max(std::cos(A), 0.);
            const double X = -std::sin(A) * W;
            // A flat face plate with a ridge down the middle and a crest along the top.
            const double Z = std::cos(A) * D * (1. - .18 * std::pow(Front, 3.)) + .03 * Gauss(X, .03) * std::pow(Front, 4.) * Smooth(.04, .12, Y);
            const double Crest = (Boss ? .02 : .05) * Gauss(X, .02) * Smooth(.3, .42, Y);
            return V3{X, Y + Crest, Z};
        }, 32, 2, 3);
        Cap(M, Rings.front(), {}, White, One, true);
        if (Boss)
        {
            // Ram horns curling back from the temples.
            for (double S : {-1., 1.})
            {
                std::vector<V3> P; std::vector<std::pair<double, double>> Sz;
                for (int K = 0; K < 14; ++K)
                {
                    const double F = K / 13.;
                    const double A = F * 4.2;
                    P.push_back({S * (.15 + F * .12 + std::sin(A) * .1), .3 + std::cos(A) * .12 + F * .05, -.02 - std::sin(A * .5) * .14 + F * .05});
                    Sz.push_back({.055 * (1. - F * .85), .055 * (1. - F * .85)});
                }
                PartTube(M, P, Sz, 8, {0, 0, -1});
            }
        }
        else
            // A tall crest fin from brow to nape.
            Spike(M, {0, .42, .1}, {0, .58, -.02}, {0, .5, -.2}, .1, 4, .12, 1.);
        return M;
    }

    inline Surface Gauntlet(double S)
    {
        Surface M;
        PartTube(M, {{0, 0, 0}, {0, -.08, .01}, {0, -.15, .02}}, {{.06, .045}, {.075, .045}, {.07, .04}}, 10, {0, 0, -1});
        // Fingers curled into a fist around the grip, and the thumb over them.
        for (int F = 0; F < 4; ++F)
        {
            const double X = Lerp(-.045, .045, F / 3.) * S;
            PartTube(M, {{X, -.15, .03}, {X, -.2, .06}, {X, -.19, .1}, {X, -.14, .1}}, {{.02, .02}, {.019, .019}, {.017, .017}, {.014, .014}}, 6, {1, 0, 0});
        }
        PartTube(M, {{.06 * S, -.06, .03}, {.06 * S, -.13, .08}, {.03 * S, -.16, .1}}, {{.024, .024}, {.02, .02}, {.016, .016}}, 6, {0, 0, -1});
        return M;
    }

    struct Sword { Surface Blade, Hilt, Pommel, Rune; };
    inline Sword MakeSword(bool Boss)
    {
        const double Length = Boss ? 1.55 : 1.35, Width = Boss ? .11 : .085;
        Sword Out;
        // A diamond-section blade with a fuller, tapering to the point (built along +Y).
        std::vector<Ring> Rings;
        for (int K = 0; K < 13; ++K)
        {
            const double F = K / 12.;
            const double Y = .17 + F * Length;
            const double Half = Width * (1. - std::pow(F, 2.2) * .92);
            const double Thick = .016 * (1. - F * .6);
            const double Profile[9][2] = {{0, Thick}, {-Half * .55, Thick * .55}, {-Half, 0}, {-Half * .55, -Thick * .55}, {0, -Thick},
                {Half * .55, -Thick * .55}, {Half, 0}, {Half * .55, Thick * .55}, {0, Thick}};
            Ring Loop;
            for (int J = 0; J < 9; ++J)
            {
                const double PX = Profile[J][0];
                double PY = Profile[J][1];
                // The fuller: a shallow groove along the middle of each face.
                if (J == 0 || J == 4 || J == 8) PY *= .45;
                Loop.push_back(Out.Blade.Add({PX, Y, PY}, J / 8., F * 6., White, One));
            }
            Rings.push_back(Loop);
        }
        for (std::size_t K = 0; K + 1 < Rings.size(); ++K) Stitch(Out.Blade, Rings[K], Rings[K + 1]);
        const int Tip = Out.Blade.Add({0, .17 + Length + .08, 0}, .5, 6., White, One);
        for (int J = 0; J < 8; ++J) Out.Blade.Tri(Rings.back()[J], Tip, Rings.back()[J + 1]);
        const double Guard = Boss ? .21 : .18;
        PartTube(Out.Hilt, {{-Guard, .15, 0}, {0, .17, 0}, {Guard, .15, 0}}, {{.025, .02}, {.03, .025}, {.025, .02}}, 8, {0, 0, -1});
        PartTube(Out.Hilt, {{0, -.16, 0}, {0, .15, 0}}, {{.022, .022}, {.024, .024}}, 8, {0, 0, -1});
        Sphere(Out.Pommel, .04, {}, {1, 1, 1}, 12, 6);
        PartTube(Out.Rune, {{0, .25, 0}, {0, .17 + Length * .8, 0}}, {{.008, .018}, {.004, .01}}, 4, {0, 0, -1});
        return Out;
    }

    inline Surface Cape()
    {
        Surface M;
        const int Rows = 12, Cols = 10;
        std::vector<Ring> Grid;
        for (int I = 0; I <= Rows; ++I)
        {
            const double V = double(I) / Rows;
            Ring Line;
            for (int J = 0; J <= Cols; ++J)
            {
                const double U = double(J) / Cols;
                const double Half = Lerp(.38, .62, std::pow(V, .8));
                const double Z = -.24 - .25 * std::pow(V, 1.3) - .06 * (1. - std::pow(2. * U - 1., 2.)) * V + .04 * std::sin(U * Tau * 2.5 + V * 2.) * V;
                Line.push_back(M.Add({Lerp(-Half, Half, U), Lerp(.8, -1.15, V), Z}, U, V, White, One));
            }
            Grid.push_back(Line);
        }
        for (int I = 0; I < Rows; ++I)
            for (int J = 0; J < Cols; ++J)
            {
                M.Tri(Grid[I][J], Grid[I][J + 1], Grid[I + 1][J]);
                M.Tri(Grid[I][J + 1], Grid[I + 1][J + 1], Grid[I + 1][J]);
            }
        return M;
    }

    inline Surface Sabaton(int Sides)
    {
        Surface M;
        auto Rings = VLoft(M, Steps(-.08, .26, .03), [](double Z, double A) {
            const double F = (Z + .08) / .34;
            const double W = Lerp(.07, .045, F) * (1. - std::pow(F, 6.) * .8);
            const double H = Lerp(.1, .035, F);
            // Theta runs from the top toward +X here so the shell faces outward along +Z.
            return V3{std::sin(A) * W, std::max(std::cos(A), -.2) * H + .03, Z};
        }, Sides, 2, 3);
        Cap(M, Rings.front(), {0, .04, -.08}, White, One, true);
        return M;
    }

    // ------------------------------------------------------------------ assembly

    // One joint's armor: a surface per material role, in joint space.
    struct JointParts { std::array<Surface, int(Role::Count)> Sections; };
    struct Model { std::vector<JointParts> Parts; bool Boss = false; };

    // Appends Source to Into with a part transform (Godot Node3D: position, Euler YXZ rotation, scale).
    inline void Place(Surface& Into, const Surface& Source, const V3& At = {}, const V3& Rotation = {}, const V3& Scale = {1, 1, 1})
    {
        const Quat Q = Quat::Euler(Rotation.X, Rotation.Y, Rotation.Z);
        const int Base = int(Into.Vertices.size());
        for (Vertex V : Source.Vertices)
        {
            V.P = At + Q.Rotate({V.P.X * Scale.X, V.P.Y * Scale.Y, V.P.Z * Scale.Z});
            V.Bones = {{0, 0, 0, 0}};
            V.W = {{1, 0, 0, 0}};
            Into.Vertices.push_back(V);
        }
        // A mirroring scale flips the winding.
        const bool Flip = Scale.X * Scale.Y * Scale.Z < 0;
        for (std::size_t I = 0; I + 2 < Source.Indices.size(); I += 3)
        {
            if (Flip) Into.Tri(Base + Source.Indices[I], Base + Source.Indices[I + 2], Base + Source.Indices[I + 1]);
            else Into.Tri(Base + Source.Indices[I], Base + Source.Indices[I + 1], Base + Source.Indices[I + 2]);
        }
    }

    inline Surface TorusPart(double Inner, double Outer) { Surface S; Torus(S, Inner, Outer, 32, 8); return S; }
    inline Surface BoxPart() { Surface S; Box(S, {}, {1, 1, 1}); return S; }

    // Tier 0: far/mobile detail, tier 1: close detail.
    inline Model Build(bool Boss, int Tier)
    {
        const int Sides = Tier > 0 ? 20 : 12;
        Model Out;
        Out.Boss = Boss;
        Out.Parts.resize(Joints().size());
        const auto At = [&Out](const std::string& Name, Role R) -> Surface& { return Out.Parts[JointIndex(Name)].Sections[int(R)]; };
        const Surface Pelvis = Limb(.22, {.34, .26}, {.31, .23}, 0, Sides);
        const Surface Rerebrace = Limb(.38, {.11, .1}, {.09, .085}, .015, Sides);
        const Surface Vambrace = Limb(.36, {.09, .085}, {.075, .07}, .015, Sides);
        const Surface Cuisse = Limb(.56, {.15, .15}, {.115, .11}, .025, Sides);
        const Surface Greave = Limb(.53, {.105, .11}, {.075, .08}, .03, Sides);
        const Surface Pauldron = Shell(.24, .75, 1.25, Sides), Cop = Shell(.1, .9, 1.4, Sides), Tasset = Shell(.24, .25, .95, Sides);
        const Surface Foot = Sabaton(Sides);
        Place(At("hips", Role::Plain), Pelvis, {0, .1, 0});
        for (int K = 0; K < 2; ++K)
            Place(At("hips", K == 1 ? Role::Gold : Role::Armor), TorusPart(.3 + K * .015, .35 + K * .015), {0, .08 + K * .08, 0}, {}, {1, .7, .74});
        Place(At("spine", Role::Armor), Torso());
        for (int K = 0; K < 2; ++K) Place(At("spine", Role::Plain), TorusPart(.29, .345), {0, .03 + K * .09, 0}, {}, {1, .6, .76});
        {
            Surface Gorget;
            Cylinder(Gorget, .13, .2, .16, Sides);
            Place(At("spine", Role::Armor), Gorget, {0, .88, 0});
        }
        Place(At("neck", Role::Armor), Helm(Boss));
        // T-visor: a horizontal eye slit and a vertical breath slit, glowing from within.
        Place(At("neck", Role::Visor), BoxPart(), {0, .22, .175}, {}, {.2, .022, .02});
        Place(At("neck", Role::Visor), BoxPart(), {0, .15, .182}, {}, {.02, .12, .02});
        Place(At("spine", Role::Cape), Cape());
        for (double S : {-1., 1.})
        {
            const std::string N = S > 0 ? "r" : "l";
            // Pauldron: four lames stepping down the shoulder, with spikes on the boss.
            for (int K = 0; K < 4; ++K)
            {
                const V3 LameAt{S * (.42 + K * .035), .74 - K * .085, 0};
                const V3 LameTurn{0, 0, -S * (.35 + K * .2)};
                Place(At("spine", K == 0 ? Role::Armor : Role::Plain), Pauldron, LameAt, LameTurn, V3{1, 1, 1} * (1. - K * .1));
                if (K == 0)
                    Place(At("spine", Role::Gold), TorusPart(.21, .24), LameAt + Quat::Euler(0, 0, LameTurn.Z).Rotate({0, .02, 0}), LameTurn, {1, .4, 1});
            }
            if (Boss)
            {
                Surface Spikes;
                for (int K = 0; K < 3; ++K)
                {
                    const V3 Base{S * (.36 + K * .08), .9 - K * .04, -.06 + K * .03};
                    Spike(Spikes, Base, Base + V3{S * .04, .14, -.03}, Base + V3{S * .08, .26, -.08}, .045, 6);
                }
                Place(At("spine", Role::Gold), Spikes);
            }
            Place(At("shoulder_" + N, Role::Plain), Rerebrace);
            Place(At("elbow_" + N, Role::Armor), Cop, {0, 0, -.03}, {-1.5, 0, 0});
            Place(At("elbow_" + N, Role::Armor), Vambrace);
            Place(At("wrist_" + N, Role::Plain), Gauntlet(S));
            Place(At("wrist_" + N, Role::Gold), TorusPart(.075, .1), {0, .01, 0});
            if (S > 0)
            {
                const Sword Blade = MakeSword(Boss);
                Place(At("weapon", Role::Blade), Blade.Blade);
                Place(At("weapon", Role::Gold), Blade.Hilt);
                Place(At("weapon", Role::Gold), Blade.Pommel, {0, -.18, 0});
                Place(At("weapon", Role::Visor), Blade.Rune);
            }
            Place(At("hip_" + N, Role::Plain), Cuisse);
            // Tassets hang from the waist over the thigh and swing with it.
            Place(At("hip_" + N, Role::Armor), Tasset, {S * .05, .1, .1}, {-.25, 0, S * .1}, {.8, 1.6, .7});
            Place(At("knee_" + N, Role::Armor), Cop, {0, 0, .05}, {1.5, 0, 0});
            Place(At("knee_" + N, Role::Armor), Greave);
            Place(At("ankle_" + N, Role::Plain), Foot, {0, -.07, 0});
        }
        for (JointParts& J : Out.Parts)
            for (Surface& S : J.Sections) S.ComputeNormals();
        return Out;
    }

    inline const Model& Shared(bool Boss, int Tier)
    {
        static std::map<std::pair<bool, int>, Model> Cache;
        const auto Key = std::make_pair(Boss, Tier > 0 ? 1 : 0);
        auto It = Cache.find(Key);
        if (It == Cache.end()) It = Cache.emplace(Key, Build(Boss, Key.second)).first;
        return It->second;
    }

    // ------------------------------------------------------------------ poses

    enum class Clip { Idle, Walk, Run, Attack, Death };
    inline Clip ClipFromName(const std::string& Name)
    {
        if (Name == "Walk") return Clip::Walk;
        if (Name == "Run") return Clip::Run;
        if (Name == "Attack_A") return Clip::Attack;
        if (Name == "Death") return Clip::Death;
        return Clip::Idle;
    }

    struct State
    {
        Clip Current = Clip::Idle;
        double ClipTime = 0, Time = 0;
        double LookYaw = 0, LookPitch = 0;
        double HitAge = 10;
        double Glow = 3.;   // visor energy: 3 calm, 5 enraged
    };
    struct Pose
    {
        std::vector<V3> Euler;    // Godot rotation per joint (pitch, yaw, roll)
        std::vector<Quat> Local;
        double HipsY = 1.25, VisorGlow = 3.;
    };

    // Look-at target in node space (Y-up metres) -> (yaw, pitch); the caller limits the range to 25 m.
    inline std::pair<double, double> LookWant(const V3& Target)
    {
        const V3 To = Target - V3{0, 2.5, 0};
        const double Yaw = std::atan2(To.X, To.Z);
        if (std::abs(Yaw) < 1.7) return {Clamp(Yaw, -.9, .9), Clamp(std::atan2(To.Y, std::sqrt(To.X * To.X + To.Z * To.Z)), -.4, .4)};
        return {0, 0};
    }

    // Seconds into Attack_A when the overhead slam lands (matches the guardian telegraph).
    constexpr double StrikeAt = .46;

    inline Pose Evaluate(const State& S)
    {
        const auto& J = Joints();
        std::map<std::string, V3> P;
        const double T = S.Time, CT = S.ClipTime;
        double HipsY = 1.25;
        double Visor = S.Glow;
        const double Breath = std::sin(T * 1.6);
        // Idle stance, then each clip overrides what it moves.
        P["spine"] = {.02 * Breath, .04 * std::sin(T * .5), 0};
        P["neck"] = {-.05, 0, 0};
        // The greatsword rests point-down before the warden.
        P["shoulder_r"] = {-.3, 0, .1}; P["elbow_r"] = {-.7, 0, 0}; P["wrist_r"] = {1.35, 0, 0};
        P["shoulder_l"] = {.05, 0, -.14}; P["elbow_l"] = {-.3, 0, 0}; P["wrist_l"] = {};
        P["hip_l"] = {-.04, 0, -.06}; P["hip_r"] = {-.04, 0, .06};
        P["knee_l"] = {.1, 0, 0}; P["knee_r"] = {.1, 0, 0};
        P["ankle_l"] = {-.06, 0, .06}; P["ankle_r"] = {-.06, 0, -.06};
        P["hips"] = {0, 0, .015 * std::sin(T * .8)};
        HipsY += .008 * Breath - .015;
        switch (S.Current)
        {
        case Clip::Walk:
        case Clip::Run:
        {
            const bool Run = S.Current == Clip::Run;
            const double Phase = CT * Tau / (Run ? .72 : 1.15);
            const double Amp = Run ? 1.35 : 1.;
            const double Swing = std::sin(Phase);
            P["hip_l"] = {-.42 * Amp * Swing, 0, -.05};
            P["hip_r"] = {.42 * Amp * Swing, 0, .05};
            P["knee_l"] = {.15 + .75 * Amp * std::max(0., std::cos(Phase)), 0, 0};
            P["knee_r"] = {.15 + .75 * Amp * std::max(0., -std::cos(Phase)), 0, 0};
            P["ankle_l"] = {-(P["hip_l"].X + P["knee_l"].X) * .6, 0, 0};
            P["ankle_r"] = {-(P["hip_r"].X + P["knee_r"].X) * .6, 0, 0};
            P["hips"] = {0, .07 * Swing, 0};
            P["spine"] = {Run ? .16 : .05, -.1 * Swing, 0};
            P["shoulder_l"] = {.32 * Amp * Swing, 0, -.12};
            P["shoulder_r"] = {-.35 - .12 * Swing, 0, .1};
            HipsY = 1.25 - .045 * Amp * (1. - std::abs(Swing)) - (Run ? .06 : 0.);
            break;
        }
        case Clip::Attack:
        {
            const double Wind = Ease(Clamp(CT / .32, 0, 1), -1.8);
            const double Strike = Ease(Clamp((CT - .32) / .14, 0, 1), -1.6);
            const double Recover = Ease(Clamp((CT - .55) / .45, 0, 1), -1.5);
            const double Up = Wind * (1. - Strike), Down = Strike * (1. - Recover);
            for (const char* Side : {"l", "r"})
            {
                const std::string N = Side;
                const double Inward = N == "l" ? .32 : -.12;
                const V3 Shoulder = P["shoulder_" + N];
                P["shoulder_" + N] = {Lerp(Shoulder.X, -2.6, Up) + Down * -.55, 0, Lerp(Shoulder.Z, Inward, std::max(Up, Down))};
                P["elbow_" + N] = {Lerp(P["elbow_" + N].X, -.55, std::max(Up, Down * .4)), 0, 0};
            }
            P["wrist_r"] = {Lerp(1.35, -.4, std::max(Up, Down)) + Down * .3, 0, 0};
            P["spine"] = {-.2 * Up + .38 * Down, .15 * Up, 0};
            P["neck"] = {-.05 - .1 * Up + .1 * Down, 0, 0};
            P["hip_l"] = {-.04 - .4 * Down, 0, -.08};
            P["hip_r"] = {-.04 + .2 * Down, 0, .08};
            P["knee_l"] = {.1 + .55 * Down, 0, 0};
            P["knee_r"] = {.1 + .35 * Down, 0, 0};
            HipsY -= .14 * Down;
            break;
        }
        case Clip::Death:
        {
            const double Kneel = Ease(Clamp(CT / .7, 0, 1), -1.6);
            const double Slump = Ease(Clamp((CT - .6) / .8, 0, 1), -1.6);
            P["hip_l"] = {-1.45 * Kneel, 0, -.1}; P["hip_r"] = {-.3 * Kneel, 0, .1};
            P["knee_l"] = {1.5 * Kneel, 0, 0}; P["knee_r"] = {1.75 * Kneel, 0, 0};
            P["ankle_l"] = {-.1 * Kneel, 0, 0}; P["ankle_r"] = {.5 * Kneel, 0, 0};
            P["spine"] = {.3 * Kneel + .55 * Slump, 0, .08 * Slump};
            P["neck"] = {.25 * Kneel + .35 * Slump, 0, 0};
            P["shoulder_r"] = {Lerp(-.35, .25, Kneel), 0, .15};
            P["elbow_r"] = {Lerp(-.95, -.2, Kneel), 0, 0};
            P["shoulder_l"] = {.2 * Kneel, 0, -.12};
            HipsY = 1.25 - .62 * Kneel;
            Visor = Lerp(S.Glow, 0., Slump);
            break;
        }
        default: break;
        }
        // The helm turns toward the traveler.
        P["neck"] += V3{-S.LookPitch, S.LookYaw * .8, 0};
        P["spine"] += V3{0, S.LookYaw * .2, 0};
        // A hit rocks the warden back.
        const double Hit = Clamp(1. - S.HitAge / .35, 0, 1);
        if (Hit > 0 && S.Current != Clip::Death)
        {
            P["spine"] += V3{-.28 * Hit, 0, 0};
            P["neck"] += V3{-.3 * Hit, 0, 0};
        }
        Pose Out;
        Out.Euler.resize(J.size());
        Out.Local.resize(J.size());
        for (std::size_t I = 0; I < J.size(); ++I)
        {
            const auto It = P.find(J[I].Name);
            Out.Euler[I] = It != P.end() ? It->second : J[I].Fixed;
            Out.Local[I] = Quat::Euler(Out.Euler[I].X, Out.Euler[I].Y, Out.Euler[I].Z);
        }
        Out.HipsY = HipsY;
        Out.VisorGlow = Visor;
        return Out;
    }

    // Joint transforms in node space (for tests and attachments): rotation and position per joint.
    inline void Globals(const Pose& P, std::vector<Quat>& Rotations, std::vector<V3>& Positions)
    {
        const auto& J = Joints();
        Rotations.assign(J.size(), Quat{});
        Positions.assign(J.size(), V3{});
        for (std::size_t I = 0; I < J.size(); ++I)
        {
            const V3 At = I == 0 ? V3{J[I].At.X, P.HipsY, J[I].At.Z} : J[I].At;
            if (J[I].Parent < 0) { Rotations[I] = P.Local[I]; Positions[I] = At; continue; }
            Rotations[I] = Rotations[J[I].Parent] * P.Local[I];
            Positions[I] = Positions[J[I].Parent] + Rotations[J[I].Parent].Rotate(At);
        }
    }
}
