#pragma once
// Engine-independent port of godot/scripts/dread_dragon.gd: the 47-bone rig, the skinned body, head,
// legs and wings, the procedural clips (Idle stalk, Walk/Run, Fly, Attack_A, Death, Hit flinch),
// the neck-spread look-at and CPU skinning. Y-up metres facing +Z with the feet at y = 0, before the
// node scale SIZE; ANexoDreadDragon converts to Unreal space. Also compiled by unreal/Tests/bosses.cpp.
#include "NexoProcedural.h"

namespace NexoDreadDragon
{
    using namespace NexoProcedural;

    constexpr double Size = .72;
    constexpr double HeadScale = 1.3;
    inline const V3 TailTip{0, .5, -4.65};
    inline const V3 HeadAt{0, 3.06, 2.3};

    inline const char* const Spine[16] = {"tail7", "tail6", "tail5", "tail4", "tail3", "tail2", "tail1", "root", "spine1", "spine2",
        "neck0", "neck1", "neck2", "neck3", "neck4", "head"};
    // Per spine point (tail tip first): half width, half height, belly drop, dorsal crest, seam glow.
    inline const std::array<std::array<double, 5>, 17> Stations{{
        {{.025, .03, 0, 0, 0}}, {{.07, .08, 0, .03, 0}}, {{.11, .12, 0, .04, 0}}, {{.15, .17, 0, .05, 0}},
        {{.2, .22, 0, .06, 0}}, {{.26, .28, 0, .07, .05}}, {{.33, .36, .02, .08, .1}}, {{.41, .45, .05, .08, .2}},
        {{.52, .56, .1, .08, .3}}, {{.62, .68, .2, .07, .5}}, {{.6, .66, .14, .1, .7}}, {{.48, .52, .06, .09, .8}},
        {{.4, .44, .02, .08, .9}}, {{.35, .39, 0, .07, .9}}, {{.32, .36, 0, .06, .8}}, {{.3, .34, 0, .06, .7}},
        {{.29, .32, 0, .05, .6}}}};
    // Skull: z, half width, height above the mouth line, palate depth, mouth line y.
    inline const std::array<std::array<double, 5>, 9> Skull{{{{2.16, .23, .25, .12, 3.0}}, {{2.32, .3, .3, .08, 2.99}}, {{2.52, .29, .31, .05, 2.97}},
        {{2.72, .22, .22, .045, 2.955}}, {{2.92, .175, .17, .04, 2.94}}, {{3.08, .145, .14, .04, 2.928}}, {{3.2, .105, .1, .035, 2.918}},
        {{3.25, .065, .065, .02, 2.914}}, {{3.28, .008, .01, .004, 2.912}}}};
    // Lower jaw: z, half width, depth, top line y.
    inline const std::array<std::array<double, 4>, 8> Jaw{{{{2.28, .2, .12, 2.984}}, {{2.5, .21, .15, 2.964}}, {{2.75, .18, .13, 2.949}},
        {{2.96, .15, .11, 2.936}}, {{3.1, .115, .085, 2.924}}, {{3.2, .075, .06, 2.914}}, {{3.24, .04, .035, 2.911}}, {{3.26, .006, .006, 2.91}}}};
    // Right wing finger tips at rest (spread); the left side mirrors X.
    inline const V3 FingerTips[4] = {{5.4, 2.95, -.3}, {5.0, 2.55, -1.55}, {4.15, 2.2, -2.45}, {2.95, 1.95, -2.85}};
    using WingPose = std::array<V3, 6>;
    // Wing poses for the right side as directions: humerus, forearm, four fingers.
    inline const WingPose WingSpread{{{1.17, .45, -.45}, {1.3, .3, .4}, {2.55, .2, -.85}, {2.15, -.2, -2.1}, {1.3, -.55, -3.0}, {.1, -.8, -3.4}}};
    inline const WingPose WingFolded{{{.3, .8, -.55}, {.12, .3, .95}, {.2, -.22, -1.0}, {.24, -.36, -1.0}, {.26, -.48, -.92}, {.25, -.6, -.82}}};
    inline const WingPose WingMantle{{{.7, .7, -.25}, {.75, .55, .35}, {.85, .45, -.3}, {.7, .15, -.7}, {.5, -.15, -.85}, {.28, -.5, -.85}}};
    inline const WingPose WingUp{{{.6, .78, -.15}, {.8, .55, .15}, {.85, .5, -.2}, {.75, .38, -.55}, {.55, .2, -.8}, {.2, -.05, -1.0}}};
    inline const WingPose WingDown{{{.82, -.5, -.12}, {.8, -.55, .22}, {.82, -.55, -.1}, {.78, -.5, -.4}, {.6, -.45, -.66}, {.25, -.4, -.88}}};

    inline const Rgba HornBase{.11, .09, .08, 1}, HornTip{.86, .8, .68, 1}, SpikeTip{.36, .31, .27, 1};
    inline const Rgba Claw{.05, .045, .045, 1}, ClawTip{.3, .27, .24, 1}, Ivory{.62, .55, .42, 1}, IvoryTip{.86, .82, .72, 1};

    inline V3 Mirror(const V3& V, double S) { return {V.X * S, V.Y, V.Z}; }

    // ------------------------------------------------------------------ rig

    struct Bone { std::string Name; int Parent = -1; V3 Pos; };
    struct Rig
    {
        std::vector<Bone> Bones;
        std::map<std::string, int> Index;
        std::map<int, V3> Aim;
        int operator[](const std::string& Name) const { return Index.at(Name); }
        const V3& Pos(const std::string& Name) const { return Bones[Index.at(Name)].Pos; }
    };

    inline const Rig& GetRig()
    {
        static const Rig Built = [] {
            Rig R;
            std::vector<std::tuple<std::string, std::string, V3>> Rows = {
                {"root", "", {0, 1.45, -.55}},
                {"tail1", "root", {0, 1.4, -1.15}}, {"tail2", "tail1", {0, 1.28, -1.75}}, {"tail3", "tail2", {0, 1.12, -2.35}},
                {"tail4", "tail3", {0, .95, -2.9}}, {"tail5", "tail4", {0, .8, -3.4}}, {"tail6", "tail5", {0, .68, -3.85}},
                {"tail7", "tail6", {0, .58, -4.25}},
                {"spine1", "root", {0, 1.55, .05}}, {"spine2", "spine1", {0, 1.62, .65}},
                {"neck0", "spine2", {0, 1.8, 1.12}}, {"neck1", "neck0", {0, 2.1, 1.45}}, {"neck2", "neck1", {0, 2.45, 1.7}},
                {"neck3", "neck2", {0, 2.76, 1.9}}, {"neck4", "neck3", {0, 2.98, 2.1}},
                {"head", "neck4", HeadAt}, {"jaw", "head", HeadAt + (V3{0, 2.97, 2.36} - HeadAt) * HeadScale}};
            for (const auto& [N, S] : {std::pair<std::string, double>{"r", 1.}, {"l", -1.}})
            {
                const std::vector<std::tuple<std::string, std::string, V3>> Side = {
                    {"hip_" + N, "root", {.42 * S, 1.35, -.55}}, {"knee_" + N, "hip_" + N, {.56 * S, .8, -.12}},
                    {"ankle_" + N, "knee_" + N, {.56 * S, .38, -.62}}, {"foot_" + N, "ankle_" + N, {.56 * S, .07, -.42}},
                    {"shoulder_" + N, "spine2", {.44 * S, 1.42, .72}}, {"elbow_" + N, "shoulder_" + N, {.55 * S, .92, .45}},
                    {"wrist_" + N, "elbow_" + N, {.55 * S, .32, .78}}, {"hand_" + N, "wrist_" + N, {.55 * S, .07, .92}},
                    {"wing_" + N, "spine2", {.38 * S, 2.0, .6}}, {"wingelbow_" + N, "wing_" + N, {1.55 * S, 2.45, .15}},
                    {"wingwrist_" + N, "wingelbow_" + N, {2.85 * S, 2.75, .55}}};
                Rows.insert(Rows.end(), Side.begin(), Side.end());
                for (int K = 0; K < 4; ++K) Rows.push_back({"finger" + std::to_string(K) + "_" + N, "wingwrist_" + N, {2.85 * S, 2.75, .55}});
            }
            for (const auto& [Name, Parent, Pos] : Rows)
            {
                R.Index[Name] = int(R.Bones.size());
                R.Bones.push_back({Name, Parent.empty() ? -1 : R.Index.at(Parent), Pos});
            }
            for (const auto& [N, S] : {std::pair<std::string, double>{"r", 1.}, {"l", -1.}})
            {
                const auto Link = [&R](const std::string& From, const std::string& To) { R.Aim[R[From]] = R.Pos(To) - R.Pos(From); };
                Link("hip_" + N, "knee_" + N); Link("knee_" + N, "ankle_" + N); Link("ankle_" + N, "foot_" + N);
                Link("shoulder_" + N, "elbow_" + N); Link("elbow_" + N, "wrist_" + N);
                Link("wing_" + N, "wingelbow_" + N); Link("wingelbow_" + N, "wingwrist_" + N);
                for (int K = 0; K < 4; ++K) R.Aim[R["finger" + std::to_string(K) + "_" + N]] = Mirror(FingerTips[K], S) - R.Pos("wingwrist_" + N);
            }
            return R;
        }();
        return Built;
    }

    // ------------------------------------------------------------------ mesh

    struct Meshes { Surface Hide, Horn, Membrane, Eye; };

    inline Rgba Mix(const Rgba& A, const Rgba& B, double T) { return {Lerp(A.R, B.R, T), Lerp(A.G, B.G, T), Lerp(A.B, B.B, T), Lerp(A.A, B.A, T)}; }

    inline void Body(Meshes& M, const Rig& R, int Tier, bool Elder)
    {
        std::vector<V3> Points{TailTip};
        for (const char* N : Spine) Points.push_back(R.Pos(N));
        const int Count = int(Points.size());
        std::vector<V3> Ext{Points[0] * 2. - Points[1]};
        Ext.insert(Ext.end(), Points.begin(), Points.end());
        Ext.push_back(Points[Count - 1] * 2. - Points[Count - 2]);
        const int Sides = Tier > 0 ? 26 : 14;
        const double StepLength = Tier > 0 ? .085 : .16;
        std::vector<Ring> Rings;
        double V = 0, Arc = 0, SpikeArc = -1;
        V3 Last = TailTip;
        for (int I = 0; I < Count - 1; ++I)
        {
            const double Length = (Points[I + 1] - Points[I]).Length();
            const int Steps = std::max(2, int(std::ceil(Length / StepLength)));
            const int B0 = R[Spine[std::max(I - 1, 0)]], B1 = R[Spine[I]];
            const auto At = [&](double F) { return Catmull(Ext[I], Ext[I + 1], Ext[I + 2], Ext[I + 3], F); };
            for (int K = 0; K < Steps + (I == Count - 2 ? 1 : 0); ++K)
            {
                const double F = double(K) / Steps;
                const V3 P = At(F);
                const V3 Tangent = (At(std::min(F + .02, 1.)) - At(std::max(F - .02, 0.))).Normalized();
                const V3 Right = V3{0, 1, 0}.Cross(Tangent).Normalized();
                const V3 Up = Tangent.Cross(Right);
                const double E = Smooth(0, 1, F);
                double St[5];
                for (int C = 0; C < 5; ++C) St[C] = Lerp(Stations[I][C], Stations[I + 1][C], E);
                const double W = St[0], H = St[1], Drop = St[2], Crest = St[3];
                Arc += (P - Last).Length();
                V += (P - Last).Length() / std::max(.05, Tau * (W + H) * .5 / 1.6);
                Last = P;
                const Weights Wt = B0 != B1 ? Weights{{B0, 1. - F}, {B1, F}} : Weights{{B0, 1.}};
                const bool Torso = I >= 8 && I <= 10;
                // Station parameter: 8 is the pelvis, 10 the chest, 11 the base of the neck.
                const double Station = I + F;
                Ring Loop;
                for (int J = 0; J <= Sides; ++J)
                {
                    const double A = double(J) / Sides * Tau, SA = std::sin(A), CA = std::cos(A);
                    const double Polar = std::acos(Clamp(CA, -1, 1));
                    const double Rib = Torso && CA < .3 ? .028 * std::sin(Arc * 15.) * std::abs(SA) : 0.;
                    const double X = W * SignOf(SA) * std::pow(std::abs(SA), .85) * (1. + Rib);
                    const double Y = CA >= 0 ? H * std::pow(CA, .9) + Crest * std::pow(CA, 14.) : -H * .92 * std::pow(-CA, .75);
                    // Muscle and bone under the hide: shoulder blades, hip bones and the neck's side muscles.
                    double Bulge = .075 * Gauss(Station - 10.2, .45) * Gauss(Polar - .78, .32);
                    Bulge += .06 * Gauss(Station - 8.0, .5) * Gauss(Polar - .95, .3);
                    Bulge += .045 * Gauss(Station - 11.6, .8) * Gauss(Polar - 1.55, .4);
                    const V3 Outward = (Right * (SignOf(SA) * std::abs(SA)) + Up * CA).Normalized();
                    const double Belly = Smooth(-.25, -.75, CA);
                    const double Glow = St[4] * Smooth(.1, -.5, CA);
                    const double Dorsal = Smooth(.62, .9, CA);
                    Loop.push_back(M.Hide.Add(P + Right * X + Up * (Y - Drop) + Outward * Bulge, double(J) / Sides * 1.6, V, {Belly, Glow, 0, Dorsal}, Wt));
                }
                Rings.push_back(Loop);
                // Dorsal spikes from the neck down the tail, tallest over the shoulders and hips.
                const double Spacing = I < 7 ? .2 : .26;
                if (Crest > .02 && I < Count - 3 && Arc - SpikeArc >= Spacing)
                {
                    SpikeArc = Arc;
                    const double Tall = Clamp(W * .62, .05, .38) * (I >= 7 && I <= 10 ? 1.15 : 1.) * (Elder ? 1.35 : 1.);
                    const V3 Base = P + Up * (H + Crest - Drop - .03);
                    const V3 Lean = (Up * .75 - Tangent * .65).Normalized();
                    Horn(M.Horn, Base, Base + Lean * (Tall * .55), Base + Lean * Tall - Tangent * (Tall * .3), Tall * .34, Wt, HornBase, SpikeTip, Tier == 0 ? 5 : 6, 4, .4, 1.);
                }
            }
        }
        for (std::size_t I = 0; I + 1 < Rings.size(); ++I) Stitch(M.Hide, Rings[I], Rings[I + 1]);
        // Tail blade: a flat arrowhead with two side barbs.
        const Weights Tail{{R["tail7"], 1.}};
        const double Blade = Elder ? 1.4 : 1.;
        for (double S : {1., -1.})
            Horn(M.Horn, TailTip + V3{0, 0, .35}, TailTip + V3{.22 * S, .02, .05} * Blade, TailTip + V3{.34 * S, 0, -.3} * Blade, .07 * Blade, Tail, HornBase, HornTip, 6, 5, 1., .3, {0, 0, -1});
        Horn(M.Horn, TailTip + V3{0, .03, .4}, TailTip + V3{0, .25, .05} * Blade, TailTip + V3{0, .12, -.35} * Blade, .06 * Blade, Tail, HornBase, HornTip, 6, 5, .3, 1.);
    }

    inline void HeadParts(Meshes& M, const Rig& R, int Tier, bool Elder)
    {
        const Weights HeadW{{R["head"], 1.}};
        const Weights JawW{{R["jaw"], 1.}};
        const int Sides = Tier > 0 ? 24 : 12;
        const double DZ = Tier > 0 ? .022 : .05;
        const auto SkullAt = [](double Z, int C) { return Table(Skull, Z, C); };
        const auto JawAt = [](double Z, int C) { return Table(Jaw, Z, C); };
        // Upper skull with brow ridges, deep eye sockets, cheekbones, a snout keel and nostrils.
        std::vector<Ring> Rings;
        double Z = Skull[0][0], V = 0;
        while (Z <= Skull[8][0] + .0001)
        {
            const double W = SkullAt(Z, 1), Top = SkullAt(Z, 2), Palate = SkullAt(Z, 3), MouthY = SkullAt(Z, 4);
            const double Brow = std::exp(-std::pow((Z - 2.53) / .09, 2.));
            const double NostrilZ = std::exp(-std::pow((Z - 3.16) / .035, 2.));
            const double Roof = Smooth(2.38, 2.55, Z);
            Ring Loop;
            for (int J = 0; J <= Sides; ++J)
            {
                const double A = double(J) / Sides * Tau, SA = std::sin(A), CA = std::cos(A);
                const double Side = std::abs(SA);
                const double Polar = std::acos(Clamp(CA, -1, 1));
                // Flat-sided, angular skull planes rather than a round tube.
                double X = W * std::pow(Side, .55);
                // Behind the mouth the underside is the throat; in the mouth it vaults up into a palate.
                double Y = CA >= 0 ? MouthY + Top * std::pow(CA, .7) : MouthY + Lerp(Palate * CA, .05 * std::pow(-CA, 1.4), Roof);
                // A sagittal crest behind the brow.
                Y += .045 * std::pow(std::max(CA, 0.), 24.) * Smooth(2.18, 2.3, Z) * (1. - Smooth(2.45, 2.6, Z));
                if (CA > 0)
                {
                    Y += .11 * Brow * Smooth(.25, .75, Side);
                    X += .045 * Brow * Smooth(.3, .8, Side);
                }
                const double Socket = std::exp(-std::pow((Z - 2.63) / .06, 2.)) * std::exp(-std::pow((Polar - 1.15) / .28, 2.));
                X -= .045 * Socket;
                Y -= .012 * Socket;
                X += .03 * std::exp(-std::pow((Z - 2.45) / .12, 2.)) * std::exp(-std::pow((Polar - 1.75) / .3, 2.));
                Y += .016 * std::pow(std::max(CA, 0.), 20.) * Smooth(2.6, 2.9, Z);
                const double Nostril = NostrilZ * std::exp(-std::pow((Polar - .55) / .18, 2.));
                Y += .02 * Nostril;
                X += .012 * Nostril;
                const double Mouth = Smooth(-.3, -.65, CA);
                const double Lip = Smooth(-.15, -.35, CA) * (1. - Mouth) * .8;
                const double Plates = Smooth(.55, .85, CA) * Smooth(2.25, 2.4, Z) * (1. - Smooth(2.85, 3.0, Z));
                Loop.push_back(M.Hide.Add({SignOf(SA) * X, Y, Z}, double(J) / Sides * 3.2, V, {0, Lip, Mouth, Plates}, HeadW));
            }
            Rings.push_back(Loop);
            V += DZ / std::max(.05, Tau * (W + Top) * .5 / 3.2);
            Z += DZ;
        }
        for (std::size_t I = 0; I + 1 < Rings.size(); ++I) Stitch(M.Hide, Rings[I], Rings[I + 1]);
        Cap(M.Hide, Rings[0], {0, 3.02, Skull[0][0]}, {0, 0, 0, 0}, HeadW, true);
        // Lower jaw: flat mouth floor on top, rounded underside.
        Rings.clear();
        Z = Jaw[0][0];
        V = 0;
        while (Z <= Jaw[7][0] + .0001)
        {
            const double W = JawAt(Z, 1), Depth = JawAt(Z, 2), TopY = JawAt(Z, 3);
            Ring Loop;
            for (int J = 0; J <= Sides; ++J)
            {
                const double A = double(J) / Sides * Tau, SA = std::sin(A), CA = std::cos(A);
                const double Trough = Smooth(2.4, 2.55, Z);
                const double Y = CA >= 0 ? TopY + Lerp(.008 * CA, -.055 * std::pow(CA, 1.4), Trough) : TopY - Depth * std::pow(-CA, .8);
                const double Mouth = Smooth(.3, .6, CA);
                Loop.push_back(M.Hide.Add({SignOf(SA) * W * std::pow(std::abs(SA), .6), Y, Z}, double(J) / Sides * 3.2, V, {0, 0, Mouth, 0}, JawW));
            }
            Rings.push_back(Loop);
            V += DZ / std::max(.05, Tau * (W + Depth) * .5 / 3.2);
            Z += DZ;
        }
        for (std::size_t I = 0; I + 1 < Rings.size(); ++I) Stitch(M.Hide, Rings[I], Rings[I + 1]);
        Cap(M.Hide, Rings[0], {0, 2.93, Jaw[0][0]}, {0, 0, 0, 0}, JawW, true);
        // Tongue in the trough of the jaw, forked at the tip.
        {
            std::vector<V3> P; std::vector<std::pair<double, double>> Sz;
            for (int K = 0; K < 7; ++K)
            {
                const double TZ = 2.45 + K * .09;
                P.push_back({0, JawAt(TZ, 3) - .035 + std::sin(K * .9) * .006, TZ});
                Sz.push_back({.07 * (1. - K * .1), .02});
            }
            Tube(M.Hide, P, Sz, std::vector<Weights>(7, JawW), std::vector<Rgba>(7, Rgba{0, 0, 1, 0}), 8, {0, 1, 0});
        }
        // Teeth: rows along both lips with long fangs at the front and at the back of the mouth.
        const int ToothSides = Tier > 0 ? 7 : 4;
        for (double S : {1., -1.})
        {
            for (double TZ = 2.47; TZ <= 3.18; TZ += .055)
            {
                double Length = .055, Radius = .015;
                if (std::abs(TZ - 3.05) < .03) { Length = .21; Radius = .03; }
                else if (std::abs(TZ - 2.58) < .03) Length = .09;
                const V3 Base{S * SkullAt(TZ, 1) * .84, SkullAt(TZ, 4) + .012, TZ};
                Horn(M.Horn, Base, Base + V3{0, -Length * .55, 0}, Base + V3{0, -Length, -Length * .28}, Radius, HeadW, Ivory, IvoryTip, ToothSides, 3);
                const double LZ = TZ + .0275;
                const double LowLength = std::abs(LZ - 3.1) < .03 ? .12 : .045;
                const V3 Low{S * JawAt(LZ, 1) * .82, JawAt(LZ, 3) - .012, LZ};
                Horn(M.Horn, Low, Low + V3{0, LowLength * .55, 0}, Low + V3{0, LowLength, -LowLength * .22}, Radius * .9, JawW, Ivory, IvoryTip, ToothSides, 3);
            }
            // Lower fangs that jut up outside the upper lip even with the jaw closed.
            const V3 Tusk{S * SkullAt(2.98, 1) * .97, JawAt(2.98, 3) - .02, 2.98};
            Horn(M.Horn, Tusk, Tusk + V3{.01 * S, .08, 0}, Tusk + V3{.02 * S, .15, -.04}, .026, JawW, Ivory, IvoryTip, ToothSides, 4);
            // Nostrils: two dark slits on top of the snout.
            const Basis Nose = Basis::LookingAt(-V3{.3 * S, .7, .65}.Normalized(), {0, 1, 0});
            Ellipsoid(M.Horn, {.045 * S, SkullAt(3.17, 4) + SkullAt(3.17, 2) * .9, 3.17}, {.006, .014, .022}, Nose, HeadW, {.06, .02, .02, 1}, 3, 8);
            // Eyes: glowing orbs with a vertical slit pupil, deep under the brow.
            const V3 Center{.198 * S, 3.1, 2.64};
            const V3 Out = V3{.85 * S, .1, .5}.Normalized();
            const Basis EyeBasis = Basis::LookingAt(-Out, {0, 1, 0}).Rotated(Out, -.25 * S);
            Ellipsoid(M.Eye, Center, {.052, .022, .045}, EyeBasis, HeadW, {1, 1, 1, 1}, 6, 12);
            Ellipsoid(M.Horn, Center + Out * .041, {.006, .021, .005}, EyeBasis, HeadW, {.01, .01, .01, 1}, 3, 6);
            // Horns: a great swept pair, a lower pair, brow spikes, cheek and jaw frills.
            const double Grand = Elder ? 1.35 : 1.;
            const V3 RootAt{.15 * S, 3.2, 2.32};
            Horn(M.Horn, RootAt, RootAt + V3{.15 * S, .25, -.32} * Grand, RootAt + V3{.21 * S, .16, -.94} * Grand, .09 * Grand, HeadW, HornBase, HornTip, Tier > 0 ? 9 : 6, 9);
            Horn(M.Horn, {.22 * S, 3.08, 2.28}, {.42 * S, 3.08, 2.05}, {.52 * S, 2.92, 1.72}, .055, HeadW, HornBase, HornTip, 7, 7);
            for (int K = 0; K < 3; ++K)
            {
                const V3 BrowAt{(.19 + K * .015) * S, 3.2 - K * .01, 2.58 - K * .08};
                Horn(M.Horn, BrowAt, BrowAt + V3{.05 * S, .1, -.08}, BrowAt + V3{.09 * S, .12, -.2}, .03 - K * .005, HeadW, HornBase, HornTip, 5, 4);
            }
            if (Elder)
            {
                // Elders wear a crown: two more horns sweeping up and back from the crest.
                const V3 Crown{.07 * S, 3.3, 2.26};
                Horn(M.Horn, Crown, Crown + V3{.04 * S, .32, -.12}, Crown + V3{.1 * S, .5, -.5}, .06, HeadW, HornBase, HornTip, 7, 7);
            }
            for (int K = 0; K < 3; ++K)
            {
                const V3 Cheek{.25 * S, 3.0 - K * .06, 2.36 - K * .05};
                Horn(M.Horn, Cheek, Cheek + V3{.09 * S, -.02, -.08}, Cheek + V3{.14 * S, -.06, -.2 + K * .03}, .03 - K * .006, HeadW, HornBase, HornTip, 5, 4);
            }
            const V3 Frill{.15 * S, 2.86, 2.58};
            Horn(M.Horn, Frill, Frill + V3{.07 * S, -.06, -.06}, Frill + V3{.12 * S, -.1, -.18}, .028, JawW, HornBase, HornTip, 5, 4);
        }
        Horn(M.Horn, {0, 3.04, 3.08}, {0, 3.11, 3.12}, {0, 3.15, 3.07}, .034, HeadW, HornBase, HornTip, 6, 4);
        Horn(M.Horn, {0, 2.83, 3.0}, {0, 2.75, 2.94}, {0, 2.71, 2.85}, .03, JawW, HornBase, HornTip, 5, 4);
    }

    // The skull, jaw, horns and teeth are modelled small and scaled up around the head bone.
    inline void HeadGroup(Meshes& M, const Rig& R, int Tier, bool Elder)
    {
        for (Surface* S : {&M.Hide, &M.Horn, &M.Eye}) { S->Origin = HeadAt - HeadAt * HeadScale; S->Scale = HeadScale; }
        HeadParts(M, R, Tier, Elder);
        for (Surface* S : {&M.Hide, &M.Horn, &M.Eye}) { S->Origin = {}; S->Scale = 1.; }
    }

    // Weights along a limb: the segment's bone, blended half-way with its neighbours near the joints.
    inline Weights LimbWeights(const std::vector<int>& Bones, int Segment, double F)
    {
        if (F < .25 && Segment > 0)
        {
            const double K = .5 * (1. - F / .25);
            return {{Bones[Segment], 1. - K}, {Bones[Segment - 1], K}};
        }
        if (F > .75 && Segment < int(Bones.size()) - 1)
        {
            const double K = .5 * ((F - .75) / .25);
            return {{Bones[Segment], 1. - K}, {Bones[Segment + 1], K}};
        }
        return {{Bones[Segment], 1.}};
    }

    inline void Limb(Surface& Hide, const std::vector<V3>& Joints, const std::vector<std::pair<double, double>>& Radii, const std::vector<int>& Bones,
        double BulgeAmount, int Sides, int Samples)
    {
        std::vector<V3> P; std::vector<std::pair<double, double>> Sz; std::vector<Weights> Ws; std::vector<Rgba> Cs;
        const int Segments = int(Joints.size()) - 1;
        for (int Segment = 0; Segment < Segments; ++Segment)
            for (int K = 0; K < Samples + (Segment == Segments - 1 ? 1 : 0); ++K)
            {
                const double F = double(K) / Samples;
                P.push_back(Joints[Segment].Lerp(Joints[Segment + 1], F));
                double RX = Lerp(Radii[Segment].first, Radii[Segment + 1].first, F), RY = Lerp(Radii[Segment].second, Radii[Segment + 1].second, F);
                if (Segment == 0)
                {
                    const double Grow = 1. + BulgeAmount * std::sin(F * Pi) * (1. - F * .4);
                    RX *= Grow; RY *= Grow;
                }
                Sz.push_back({RX, RY});
                Ws.push_back(LimbWeights(Bones, Segment, F));
                Cs.push_back({.15, 0, 0, 0});
            }
        Tube(Hide, P, Sz, Ws, Cs, Sides, {0, 0, -1}, 2.);
    }

    inline void Claws(Meshes& M, const V3& At, const V3& Forward, const Weights& W, double S, double Toe)
    {
        const double Turns[4] = {-.42, 0., .42, Pi};
        for (int K = 0; K < 4; ++K)
        {
            V3 Direction = Quat::Axis({0, 1, 0}, Turns[K] * S).Rotate(Forward);
            Direction.Y = K < 3 ? -.18 : -.1;
            Direction = Direction.Normalized();
            const double Length = Toe * (K == 1 ? 1. : .85) * (K == 3 ? .5 : 1.);
            const V3 Tip = At + Direction * Length;
            const Rgba Dark{.1, 0, 0, 0};
            Tube(M.Hide, {At, At.Lerp(Tip, .5) + V3{0, .02, 0}, Tip}, {{.045, .04}, {.04, .035}, {.03, .025}}, {W, W, W}, {Dark, Dark, Dark}, 6, {0, 1, 0});
            Horn(M.Horn, Tip - Direction * .02, Tip + Direction * .07 + V3{0, .01, 0}, Tip + Direction * .1 + V3{0, -.07, 0}, .028, W, Claw, ClawTip, 6, 4);
        }
    }

    inline void Muscle(Surface& Hide, const V3& Center, const V3& Along, const V3& Radii, const Weights& W, const Rgba& C, int Tier)
    {
        const V3 Axis = Along.Normalized();
        const Basis B = Basis::LookingAt(-Axis, std::abs(Axis.Dot({0, 1, 0})) > .9 ? V3{0, 0, -1} : V3{0, 1, 0});
        Ellipsoid(Hide, Center, Radii, B, W, C, Tier > 0 ? 6 : 4, Tier > 0 ? 12 : 8);
    }

    inline void Legs(Meshes& M, const Rig& R, double S, int Tier)
    {
        const std::string N = S > 0 ? "r" : "l";
        const int Sides = Tier > 0 ? 14 : 8;
        const int Samples = Tier > 0 ? 6 : 3;
        const auto B = [&R, &N](const char* Name) { return R[std::string(Name) + "_" + N]; };
        const auto P = [&R, &N](const char* Name) { return R.Pos(std::string(Name) + "_" + N); };
        Limb(M.Hide, {P("hip") + V3{-.05 * S, .1, 0}, P("knee"), P("ankle"), P("foot")}, {{.4, .46}, {.22, .24}, {.13, .14}, {.11, .09}},
            {B("hip"), B("knee"), B("ankle"), B("foot")}, .4, Sides, Samples);
        Claws(M, P("foot"), {0, 0, 1}, {{B("foot"), 1.}}, S, .26);
        Limb(M.Hide, {P("shoulder") + V3{-.06 * S, .12, 0}, P("elbow"), P("wrist"), P("hand")}, {{.32, .36}, {.21, .22}, {.14, .15}, {.11, .09}},
            {B("shoulder"), B("elbow"), B("wrist"), B("hand")}, .35, Sides, Samples);
        Claws(M, P("hand"), {0, 0, 1}, {{B("hand"), 1.}}, S, .22);
        // Muscle masses: thigh and calf, knee cap, shoulder and forearm, and a heel pad.
        const Rgba LimbColor{.12, 0, 0, 0};
        const V3 Hip = P("hip"), Knee = P("knee"), Ankle = P("ankle");
        Muscle(M.Hide, Hip.Lerp(Knee, .38) + V3{.02 * S, 0, .1}, Knee - Hip, {.3, .34, .5}, {{B("hip"), 1.}}, LimbColor, Tier);
        Muscle(M.Hide, Knee.Lerp(Ankle, .3) + V3{0, .02, -.08}, Ankle - Knee, {.16, .17, .28}, {{B("knee"), 1.}}, LimbColor, Tier);
        Muscle(M.Hide, Knee + V3{0, .02, .1}, {0, 1, 0}, {.13, .12, .14}, {{B("knee"), 1.}}, LimbColor, Tier);
        Muscle(M.Hide, Ankle + V3{0, -.03, -.04}, {0, 1, 0}, {.11, .1, .12}, {{B("ankle"), 1.}}, LimbColor, Tier);
        const V3 Shoulder = P("shoulder"), Elbow = P("elbow"), Wrist = P("wrist");
        Muscle(M.Hide, Shoulder.Lerp(Elbow, .3) + V3{.04 * S, 0, .06}, Elbow - Shoulder, {.24, .26, .36}, {{B("shoulder"), 1.}}, LimbColor, Tier);
        Muscle(M.Hide, Elbow.Lerp(Wrist, .3) + V3{0, 0, .04}, Wrist - Elbow, {.14, .15, .27}, {{B("elbow"), 1.}}, LimbColor, Tier);
        // Elbow spurs on the forelegs.
        Horn(M.Horn, Elbow + V3{0, .03, -.04}, Elbow + V3{.03 * S, .02, -.16}, Elbow + V3{.05 * S, .1, -.26}, .045, {{B("elbow"), 1.}}, HornBase, HornTip, 6, 4);
    }

    inline void Wing(Meshes& M, const Rig& R, double S, int Tier)
    {
        const std::string N = S > 0 ? "r" : "l";
        const V3 Shoulder = R.Pos("wing_" + N), Elbow = R.Pos("wingelbow_" + N), Wrist = R.Pos("wingwrist_" + N);
        const int BShoulder = R["wing_" + N], BElbow = R["wingelbow_" + N], BWrist = R["wingwrist_" + N];
        int Fingers[4];
        V3 Tips[4];
        for (int K = 0; K < 4; ++K) { Fingers[K] = R["finger" + std::to_string(K) + "_" + N]; Tips[K] = Mirror(FingerTips[K], S); }
        const int Sides = Tier > 0 ? 10 : 6;
        const int Samples = Tier > 0 ? 5 : 3;
        // Arm bones and the knuckle.
        Limb(M.Hide, {Shoulder, Elbow, Wrist}, {{.14, .16}, {.085, .085}, {.065, .065}}, {BShoulder, BElbow, BWrist}, .3, Sides, Samples);
        Ellipsoid(M.Hide, Wrist, {.085, .085, .1}, Basis{}, {{BWrist, 1.}}, {.1, 0, 0, 0}, 5, 8);
        const Rgba Dark{.1, 0, 0, 0};
        for (int K = 0; K < 4; ++K)
        {
            const Weights FW{{Fingers[K], 1.}};
            const V3 Tip = Tips[K];
            Tube(M.Hide, {Wrist, Wrist.Lerp(Tip, .5), Tip}, {{.05, .05}, {.032, .032}, {.012, .012}}, {FW, FW, FW}, {Dark, Dark, Dark}, 6, {0, 1, 0});
            const V3 Out = (Tip - Wrist).Normalized();
            Horn(M.Horn, Tip, Tip + Out * .08, Tip + Out * .13 + V3{0, -.05, 0}, .02, FW, HornBase, HornTip, 5, 3);
        }
        // Thumb claw and an elbow spur.
        Horn(M.Horn, Wrist + V3{.02 * S, .05, .02}, Wrist + V3{.1 * S, .2, .22}, Wrist + V3{.06 * S, .1, .42}, .045, {{BWrist, 1.}}, HornBase, HornTip, 6, 5);
        Horn(M.Horn, Elbow + V3{0, .04, -.03}, Elbow + V3{.04 * S, .14, -.25}, Elbow + V3{.06 * S, .08, -.45}, .05, {{BElbow, 1.}}, HornBase, HornTip, 6, 5);
        // Membrane: Coons patches between the fingers and from the last finger to the flank.
        const int NU = Tier > 0 ? 7 : 4, NT = Tier > 0 ? 10 : 5;
        const V3 FlankFront{.42 * S, 1.95, .38}, FlankBack{.5 * S, 1.62, -1.35};
        const int Spine2 = R["spine2"], Root = R["root"];
        for (int Panel = 0; Panel < 4; ++Panel)
        {
            std::vector<Ring> Grid;
            for (int TI = 0; TI <= NT; ++TI)
            {
                const double T = double(TI) / NT;
                Ring Row;
                for (int UI = 0; UI <= NU; ++UI)
                {
                    const double U = double(UI) / NU;
                    V3 P;
                    Weights W;
                    if (Panel < 3)
                    {
                        const V3 A = Tips[Panel], B = Tips[Panel + 1];
                        const V3 Middle = A.Lerp(B, .5);
                        const V3 Bottom = A.Lerp(B, U) + (Wrist - Middle).Normalized() * ((A - B).Length() * .32 * std::sin(Pi * U));
                        const V3 Left = Wrist.Lerp(A, T), Right = Wrist.Lerp(B, T);
                        P = Wrist * (1. - T) + Bottom * T + Left * (1. - U) + Right * U
                            - (Wrist * ((1. - U) * (1. - T)) + Wrist * (U * (1. - T)) + A * ((1. - U) * T) + B * (U * T));
                        W = {{Fingers[Panel], 1. - U + .001}, {Fingers[Panel + 1], U + .001}};
                    }
                    else
                    {
                        const V3 A = Tips[3];
                        V3 Top;
                        if (U < .45) Top = Wrist.Lerp(Elbow, U / .45);
                        else if (U < .85) Top = Elbow.Lerp(Shoulder, (U - .45) / .4);
                        else Top = Shoulder.Lerp(FlankFront, (U - .85) / .15);
                        const V3 Middle = A.Lerp(FlankBack, .5);
                        const V3 Centroid = (Wrist + A + FlankBack + FlankFront) * .25;
                        const V3 Bottom = A.Lerp(FlankBack, U) + (Centroid - Middle).Normalized() * (.45 * std::sin(Pi * U));
                        const V3 Left = Wrist.Lerp(A, T), Right = FlankFront.Lerp(FlankBack, T);
                        P = Top * (1. - T) + Bottom * T + Left * (1. - U) + Right * U
                            - (Wrist * ((1. - U) * (1. - T)) + FlankFront * (U * (1. - T)) + A * ((1. - U) * T) + FlankBack * (U * T));
                        const Weights Arm = U < .5 ? Weights{{BWrist, 1. - U * 2.}, {BElbow, U * 2.}} : Weights{{BElbow, 2. - U * 2.}, {BShoulder, U * 2. - 1.}};
                        for (const auto& [Key, Value] : Arm) W[Key] += Value * (1. - T) * (1. - U * .5);
                        W[Fingers[3]] += (1. - U) * (T + .15);
                        const double BodyW = U * (T + .2);
                        W[Spine2] += BodyW * (1. - T);
                        W[Root] += BodyW * T;
                    }
                    // The membrane sags a little between its bones.
                    P += V3{0, -1, 0} * (.1 * std::sin(Pi * U) * std::sin(Pi * T));
                    Row.push_back(M.Membrane.Add(P, (Panel + U) / 4., T, {1, 1, 1, 1}, W));
                }
                Grid.push_back(Row);
            }
            for (int TI = 0; TI < NT; ++TI)
                for (int UI = 0; UI < NU; ++UI)
                {
                    const int A = Grid[TI][UI], B = Grid[TI][UI + 1], C = Grid[TI + 1][UI], D = Grid[TI + 1][UI + 1];
                    if (S > 0) { M.Membrane.Tri(A, B, C); M.Membrane.Tri(B, D, C); }
                    else { M.Membrane.Tri(A, C, B); M.Membrane.Tri(B, C, D); }
                }
        }
    }

    // Tier 0 is the far/low detail; tier 1 the close and boss detail. Elder adds the boss form.
    inline Meshes Build(int Tier, bool Elder)
    {
        const Rig& R = GetRig();
        Meshes M;
        Body(M, R, Tier, Elder);
        HeadGroup(M, R, Tier, Elder);
        for (double S : {1., -1.}) { Legs(M, R, S, Tier); Wing(M, R, S, Tier); }
        for (Surface* S : {&M.Hide, &M.Horn, &M.Membrane, &M.Eye}) S->ComputeNormals();
        return M;
    }

    // Built once per tier and form and shared, like the Godot mesh cache.
    inline const Meshes& Shared(int Tier, bool Elder)
    {
        static std::map<std::pair<int, bool>, Meshes> Cache;
        const auto Key = std::make_pair(Tier > 0 ? 1 : 0, Elder);
        auto It = Cache.find(Key);
        if (It == Cache.end()) It = Cache.emplace(Key, Build(Key.first, Elder)).first;
        return It->second;
    }

    // Albedo baked from the hide masks (R belly, G seam glow, B mouth, A dorsal) for engines without
    // the hide shader; alpha carries the seam-glow mask for EmissiveColor * VertexColor.A.
    struct Look { Rgba Hide{.1, .08, .08, 1}, Belly{.29, .23, .19, 1}, Mouth{.3, .04, .05, 1}, Membrane{.23, .07, .06, 1}; };
    inline Rgba BakeHide(const Rgba& Mask, const Look& L)
    {
        Rgba Base = Mix(L.Hide, L.Belly, Mask.R);
        const double Crown = .9 + .22 * Mask.A;
        Base = {Base.R * Crown, Base.G * Crown, Base.B * Crown, 1};
        Rgba Out = Mix(Base, L.Mouth, Mask.B);
        Out.A = Clamp(Mask.G + Mask.B * .4, 0, 1);
        return Out;
    }

    // ------------------------------------------------------------------ poses

    enum class Clip { Idle, Walk, Run, Fly, Attack, Death };
    inline Clip ClipFromName(const std::string& Name)
    {
        if (Name == "Walk") return Clip::Walk;
        if (Name == "Run") return Clip::Run;
        if (Name == "Fly") return Clip::Fly;
        if (Name == "Attack_A") return Clip::Attack;
        if (Name == "Death") return Clip::Death;
        return Clip::Idle;
    }

    struct State
    {
        Clip Current = Clip::Idle;
        double ClipTime = 0;     // seconds since the clip started
        double Time = 0;         // running time (breathing, sweeps)
        double LookYaw = 0, LookPitch = 0;
        double HitAge = 10;      // seconds since the last hit
        bool Flaring = false;    // breath or charge: throat lit, jaw open
        bool Rage = false;
        double BaseEmber = .2;
    };

    struct Pose
    {
        std::vector<Quat> Local, GlobalQ;
        std::vector<V3> GlobalP;
        V3 RootOffset;
        double Ember = .2, EyeGlow = 2.6, JawOpen = 0;
    };

    inline Quat E(double X, double Y = 0, double Z = 0) { return Quat::Euler(X, Y, Z); }

    inline WingPose Blend(const WingPose& A, const WingPose& B, double K)
    {
        WingPose Out;
        for (int I = 0; I < 6; ++I) Out[I] = A[I].Normalized().Lerp(B[I].Normalized(), K).Normalized();
        return Out;
    }

    // Look-at target in node space (Y-up metres, the actor's scale removed by the caller) -> (yaw, pitch).
    inline std::pair<double, double> LookWant(const V3& Target)
    {
        const V3 To = Target - HeadAt * Size;
        const double Flat = std::sqrt(To.X * To.X + To.Z * To.Z);
        const double Yaw = std::atan2(To.X, To.Z);
        if (Flat > .3 && std::abs(Yaw) < 1.9) return {Clamp(Yaw, -1.1, 1.1), Clamp(std::atan2(To.Y, Flat), -.55, .45)};
        return {0, 0};
    }

    inline Pose Evaluate(const State& S)
    {
        const Rig& R = GetRig();
        const std::size_t Count = R.Bones.size();
        std::vector<Quat> Local(Count);
        std::map<int, V3> Aims;
        const auto Set = [&](const std::string& Name, const Quat& Q) { Local[R[Name]] = Q; };
        const auto Wings = [&](const WingPose& P) {
            for (const auto& [N, Sign] : {std::pair<std::string, double>{"r", 1.}, {"l", -1.}})
            {
                Aims[R["wing_" + N]] = Mirror(P[0], Sign);
                Aims[R["wingelbow_" + N]] = Mirror(P[1], Sign);
                for (int K = 0; K < 4; ++K) Aims[R["finger" + std::to_string(K) + "_" + N]] = Mirror(P[2 + K], Sign);
            }
        };
        Pose Out;
        const double T = S.Time, CT = S.ClipTime;
        double JawOpen = 0, Ember = S.BaseEmber;
        const double Breath = std::sin(T * 1.3);
        Out.EyeGlow = S.Rage ? 4.2 : 2.6;
        switch (S.Current)
        {
        case Clip::Fly:
        {
            const double Phase = CT * Tau / 1.25;
            const double Up = .5 + .5 * std::sin(Phase);
            Wings(Blend(WingDown, WingUp, Up));
            Out.RootOffset.Y = .14 * (1. - Up) - .07;
            Set("spine1", E(.03 * std::sin(Phase + 1.)));
            Set("neck0", E(.3)); Set("neck1", E(.18 + .03 * std::sin(Phase))); Set("neck2", E(.05)); Set("neck3", E(-.08)); Set("neck4", E(-.15));
            Set("head", E(-.62 + .04 * std::sin(Phase + .5), .1 * std::sin(T * .5)));
            Set("tail1", E(-.05));
            for (int K = 2; K < 8; ++K) Set("tail" + std::to_string(K), E(-.04, .07 * std::sin(Phase * .5 - K * .6)));
            for (const char* N : {"r", "l"})
            {
                const std::string Sd = N;
                Set("hip_" + Sd, E(1.05)); Set("knee_" + Sd, E(.35)); Set("ankle_" + Sd, E(.7)); Set("foot_" + Sd, E(.9));
                Set("shoulder_" + Sd, E(-.55)); Set("elbow_" + Sd, E(1.6)); Set("wrist_" + Sd, E(-.6));
            }
            JawOpen = .08 + .06 * std::pow(std::max(0., std::sin(T * .7)), 6.);
            break;
        }
        case Clip::Walk:
        case Clip::Run:
        {
            const double Period = S.Current == Clip::Walk ? 1.4 : .8;
            const double P = CT * Tau / Period;
            Wings(WingFolded);
            Out.RootOffset.Y = -.035 * std::abs(std::sin(P));
            Set("root", E(0, 0, .025 * std::sin(P)));
            Set("neck0", E(.22)); Set("neck1", E(.12, .04 * std::sin(P))); Set("neck2", E(.04, .04 * std::sin(P - .4)));
            Set("head", E(-.12, .06 * std::sin(P - .8)));
            for (int K = 1; K < 8; ++K) Set("tail" + std::to_string(K), E(.04, .12 * std::sin(P - K * .5)));
            for (const auto& [Key, Offset] : {std::pair<std::string, double>{"hip_l", 0.}, {"shoulder_l", .25}, {"hip_r", .5}, {"shoulder_r", .75}})
            {
                const double LP = P + Offset * Tau;
                const double Swing = std::sin(LP), Lift = std::max(0., std::cos(LP));
                const std::string N = Key.substr(Key.size() - 1);
                if (Key.rfind("hip", 0) == 0)
                {
                    Set(Key, E(-.42 * Swing)); Set("knee_" + N, E(-.25 * Lift)); Set("ankle_" + N, E(.45 * Lift)); Set("foot_" + N, E(-.3 * Lift + .15 * Swing));
                }
                else
                {
                    Set(Key, E(-.38 * Swing)); Set("elbow_" + N, E(.45 * Lift)); Set("wrist_" + N, E(-.35 * Lift)); Set("hand_" + N, E(.25 * Lift));
                }
            }
            break;
        }
        case Clip::Attack:
        {
            const double K = Clamp(CT / .35, 0, 1);
            const double Strike = Clamp((CT - .35) / .2, 0, 1);
            const double Settle = Clamp((CT - .9) / .6, 0, 1);
            const double Rear = Ease(K, -2.) * (1. - Strike);
            const double Lunge = Ease(Strike, -2.) * (1. - Settle);
            Wings(Blend(WingMantle, WingSpread, Rear * .6 + Lunge * .4));
            Out.RootOffset.Y = .1 * Rear;
            Set("root", E(-.08 * Rear + .04 * Lunge));
            Set("neck0", E(-.25 * Rear + .3 * Lunge)); Set("neck1", E(-.2 * Rear + .3 * Lunge)); Set("neck2", E(-.15 * Rear + .2 * Lunge));
            Set("neck3", E(.08 * Lunge));
            Set("head", E(-.4 * Rear + .12 * Lunge));
            JawOpen = .25 * Rear + .8 * Lunge + .25 * (1. - Settle) * Strike;
            for (int K2 = 1; K2 < 8; ++K2) Set("tail" + std::to_string(K2), E(.05 - .06 * Rear, .1 * std::sin(T * 3. - K2 * .5) * Rear));
            Ember = std::max(Ember, S.BaseEmber + .3 * Lunge);
            break;
        }
        case Clip::Death:
        {
            const double K = Ease(Clamp(CT / 1.4, 0, 1), -1.8);
            Wings(Blend(WingFolded, WingDown, K));
            Out.RootOffset.Y = -.95 * K;
            Set("root", E(.08 * K, 0, .85 * K));
            for (int I = 0; I < 5; ++I) Set("neck" + std::to_string(I), E(.32 * K, .06 * K));
            Set("head", E(.45 * K));
            JawOpen = .35 * K;
            for (const char* N : {"r", "l"})
            {
                const std::string Sd = N;
                Set("hip_" + Sd, E(-.9 * K)); Set("knee_" + Sd, E(1.4 * K)); Set("shoulder_" + Sd, E(-.7 * K)); Set("elbow_" + Sd, E(1.2 * K));
            }
            for (int I = 1; I < 8; ++I) Set("tail" + std::to_string(I), E(-.06 * K, .08 * K));
            Ember = S.BaseEmber * (1. - K);
            Out.EyeGlow = Lerp(S.Rage ? 4.2 : 2.6, 0., K);
            break;
        }
        default:
        {
            // Idle: breathing, half-mantled wings, a slow head sweep and an occasional growl.
            Wings(Blend(WingFolded, WingMantle, (S.Rage ? .55 : .3) + .05 * Breath));
            // A stalking crouch: the neck low and forward, the head level and watching.
            Out.RootOffset.Y = .02 * Breath - .05;
            Set("spine1", E(.015 * Breath)); Set("spine2", E(-.02 * Breath));
            Set("neck0", E(.34 + .02 * std::sin(T * .7)));
            Set("neck1", E(.2, .05 * std::sin(T * .37)));
            Set("neck2", E(.04, .05 * std::sin(T * .37 - .3)));
            Set("neck3", E(-.12, .05 * std::sin(T * .37 - .6)));
            Set("neck4", E(-.2, .04 * std::sin(T * .37 - .9)));
            Set("head", E(-.12 + .03 * Breath, .06 * std::sin(T * .37 - 1.2), .04 * std::sin(T * .23)));
            for (int K = 1; K < 8; ++K) Set("tail" + std::to_string(K), E(.05, .1 * std::sin(T * .8 - K * .55)));
            const double Growl = std::pow(std::max(0., std::sin(T * .9)), 8.);
            JawOpen = .015 + .22 * Growl;
            Ember = std::max(Ember, S.BaseEmber + .5 * Growl);
        }
        }
        // The head tracks the traveler: the turn spreads down the neck, the head takes most of the tilt.
        for (const auto& [Name, Share] : {std::pair<std::string, double>{"neck1", .1}, {"neck2", .15}, {"neck3", .2}, {"neck4", .23}, {"head", .32}})
            Local[R[Name]] = Local[R[Name]] * E(0, S.LookYaw * Share, 0);
        Local[R["neck4"]] = Local[R["neck4"]] * E(-S.LookPitch * .35);
        Local[R["head"]] = Local[R["head"]] * E(-S.LookPitch * .65);
        // A hit jerks the head back.
        const double Hit = Clamp(1. - S.HitAge / .35, 0, 1);
        if (Hit > 0)
        {
            Local[R["head"]] = Local[R["head"]] * E(-.35 * Hit);
            Local[R["neck2"]] = Local[R["neck2"]] * E(-.15 * Hit);
            JawOpen += .3 * Hit;
        }
        if (S.Flaring) { Ember = std::max(Ember, 1.6); JawOpen = std::max(JawOpen, .55); }
        Out.JawOpen = Clamp(JawOpen, 0, .85);
        Local[R["jaw"]] = E(Out.JawOpen);
        if (S.Rage) Ember = std::max(Ember, S.BaseEmber + .35);
        Out.Ember = Ember;
        // Forward kinematics: Euler bones as given, aimed bones turned toward their target direction.
        Out.GlobalQ.assign(Count, Quat{});
        Out.GlobalP.assign(Count, V3{});
        for (std::size_t I = 0; I < Count; ++I)
        {
            const Bone& B = R.Bones[I];
            const Quat ParentQ = B.Parent >= 0 ? Out.GlobalQ[B.Parent] : Quat{};
            Quat Q = Local[I];
            const auto Aim = Aims.find(int(I));
            if (Aim != Aims.end())
            {
                const V3 RestDir = R.Aim.at(int(I)).Normalized();
                const V3 Target = ParentQ.Inverse().Rotate(Aim->second).Normalized();
                if (RestDir.Dot(Target) > -.98) Q = Quat::Arc(RestDir, Target);
            }
            Local[I] = Q;
            Out.GlobalQ[I] = ParentQ * Q;
            Out.GlobalP[I] = B.Parent >= 0 ? Out.GlobalP[B.Parent] + ParentQ.Rotate(B.Pos - R.Bones[B.Parent].Pos) : B.Pos + Out.RootOffset;
        }
        Out.Local = std::move(Local);
        return Out;
    }

    // Linear blend skinning into skeleton space (before Size): P' = sum w (G_P + G_Q (P - rest)).
    inline void Skin(const Surface& Mesh, const Pose& P, std::vector<V3>& Positions, std::vector<V3>& Normals)
    {
        const Rig& R = GetRig();
        Positions.resize(Mesh.Vertices.size());
        Normals.resize(Mesh.Vertices.size());
        for (std::size_t I = 0; I < Mesh.Vertices.size(); ++I)
        {
            const Vertex& V = Mesh.Vertices[I];
            V3 Pos, Nrm;
            for (int K = 0; K < 4; ++K)
            {
                if (V.W[K] <= 0) continue;
                const int B = V.Bones[K];
                Pos += (P.GlobalP[B] + P.GlobalQ[B].Rotate(V.P - R.Bones[B].Pos)) * V.W[K];
                Nrm += P.GlobalQ[B].Rotate(V.N) * V.W[K];
            }
            Positions[I] = Pos;
            Normals[I] = Nrm.Normalized();
        }
    }

    // Mouth (breath origin) and breath direction in skeleton space.
    inline V3 MouthPosition(const Pose& P)
    {
        const int Head = GetRig()["head"];
        return P.GlobalP[Head] + P.GlobalQ[Head].Rotate(V3{0, -.12, .92} * HeadScale);
    }
    inline V3 MouthDirection(const Pose& P) { return P.GlobalQ[GetRig()["head"]].Rotate({0, -.25, 1}).Normalized(); }

    // The breath cone (dread_dragon.gd _flame_mesh): along +Z from the mouth, faces outward.
    inline Surface Flame(double Length, double Near, double Far)
    {
        Surface S;
        const int Sides = 20, Rings = 10;
        std::vector<Ring> Loops;
        for (int I = 0; I <= Rings; ++I)
        {
            const double F = double(I) / Rings;
            const double Radius = Lerp(Near, Far, std::pow(F, .7));
            Ring Loop;
            for (int J = 0; J <= Sides; ++J)
            {
                const double A = double(J) / Sides * Tau;
                Loop.push_back(S.Add({std::sin(A) * Radius, std::cos(A) * Radius, F * Length}, double(J) / Sides, F, {1, 1, 1, 1 - F}, {{0, 1.}}));
            }
            Loops.push_back(Loop);
        }
        for (int I = 0; I < Rings; ++I) Stitch(S, Loops[I], Loops[I + 1]);
        S.ComputeNormals();
        return S;
    }
}
