#include "NexoDreadDragon.h"
#include "NexoWarden.h"
#include <cassert>
#include <iostream>
// Portable checks of the procedural bosses against godot/scripts/dread_dragon.gd and nexus_warden.gd:
// triangle counts equal to the Godot meshes, finite skinned geometry, outward winding, and the clips.
using namespace NexoProcedural;

static void Valid(const Surface& S, int Bones)
{
    for (const Vertex& V : S.Vertices)
    {
        assert(V.P.Finite() && V.N.Finite() && std::abs(V.N.Length() - 1) < 1e-6);
        double Sum = 0;
        for (int K = 0; K < 4; ++K) { assert(V.Bones[K] >= 0 && V.Bones[K] < Bones && V.W[K] >= 0); Sum += V.W[K]; }
        assert(std::abs(Sum - 1) < 1e-9);
    }
    for (int I : S.Indices) assert(I >= 0 && I < int(S.Vertices.size()));
    assert(S.Indices.size() % 3 == 0);
}

// Signed volume of a closed surface: positive when its triangles face outward.
static double Volume(const Surface& S)
{
    double Sum = 0;
    for (std::size_t I = 0; I + 2 < S.Indices.size(); I += 3)
    {
        const V3& A = S.Vertices[S.Indices[I]].P; const V3& B = S.Vertices[S.Indices[I + 1]].P; const V3& C = S.Vertices[S.Indices[I + 2]].P;
        // Godot winding: (A, B, C) faces (A - C) x (A - B), i.e. clockwise seen from the front.
        Sum += A.Dot(C.Cross(B)) / 6.;
    }
    return Sum;
}

// Mean of the face normals dotted with the direction from the centroid: > 0 means outward overall.
static double Outward(const Surface& S)
{
    V3 Center;
    for (const Vertex& V : S.Vertices) Center += V.P;
    Center = Center * (1. / std::max<std::size_t>(1, S.Vertices.size()));
    double Sum = 0;
    for (std::size_t I = 0; I + 2 < S.Indices.size(); I += 3)
    {
        const V3& A = S.Vertices[S.Indices[I]].P; const V3& B = S.Vertices[S.Indices[I + 1]].P; const V3& C = S.Vertices[S.Indices[I + 2]].P;
        Sum += (A - C).Cross(A - B).Dot(((A + B + C) * (1. / 3.) - Center).Normalized());
    }
    return Sum;
}

static void Dragon()
{
    namespace D = NexoDreadDragon;
    const D::Rig& R = D::GetRig();
    const int Bones = int(R.Bones.size());
    assert(Bones == 47 && R["root"] == 0 && R["jaw"] == 16 && R["finger3_l"] == 46);
    for (const D::Bone& B : R.Bones) assert(B.Parent < int(&B - R.Bones.data()));
    // Triangle counts equal to the Godot meshes (tier 0 / tier 1, plain / elder).
    struct Expect { int Tier; bool Elder; std::size_t Hide, Horn, Membrane, Eye; };
    for (const Expect& E : {Expect{0, false, 4840, 4984, 320, 288}, Expect{0, true, 4840, 5180, 320, 288},
             Expect{1, false, 14736, 6404, 1120, 288}, Expect{1, true, 14736, 6600, 1120, 288}})
    {
        const D::Meshes& M = D::Shared(E.Tier, E.Elder);
        assert(M.Hide.Triangles() == E.Hide && M.Horn.Triangles() == E.Horn && M.Membrane.Triangles() == E.Membrane && M.Eye.Triangles() == E.Eye);
        for (const Surface* S : {&M.Hide, &M.Horn, &M.Membrane, &M.Eye}) Valid(*S, Bones);
        assert(Outward(M.Hide) > 0 && Outward(M.Eye) > 0);
    }
    const D::Meshes& M = D::Shared(1, true);
    // Rest pose: skinning is the identity and the feet stand on the ground.
    D::State Rest;
    Rest.Current = D::Clip::Idle;
    D::Pose P = D::Evaluate(Rest);
    for (std::size_t I = 0; I < P.GlobalP.size(); ++I) assert(P.GlobalP[I].Finite());
    std::vector<V3> Positions, Normals;
    {
        D::Pose Identity = P;
        for (std::size_t I = 0; I < Identity.GlobalQ.size(); ++I) { Identity.GlobalQ[I] = {}; Identity.GlobalP[I] = R.Bones[I].Pos; }
        D::Skin(M.Hide, Identity, Positions, Normals);
        for (std::size_t I = 0; I < Positions.size(); ++I) assert((Positions[I] - M.Hide.Vertices[I].P).Length() < 1e-9);
    }
    double Lowest = 1e9, Highest = -1e9;
    for (const Vertex& V : M.Hide.Vertices) { Lowest = std::min(Lowest, V.P.Y); Highest = std::max(Highest, V.P.Y); }
    assert(Lowest > -.1 && Lowest < .1 && Highest > 3. && Highest < 4.);
    // Every clip gives finite geometry; flying beats the wings, the attack opens the jaw, death collapses.
    const auto Tip = [&](const D::Pose& Q) { return Q.GlobalP[R["finger0_r"]] + Q.GlobalQ[R["finger0_r"]].Rotate(R.Aim.at(R["finger0_r"])); };
    for (D::Clip C : {D::Clip::Idle, D::Clip::Walk, D::Clip::Run, D::Clip::Fly, D::Clip::Attack, D::Clip::Death})
        for (double Time : {0., .3, .62, 1.1, 2.4})
        {
            D::State S;
            S.Current = C; S.ClipTime = Time; S.Time = Time + 5;
            const D::Pose Q = D::Evaluate(S);
            for (const Surface* Part : {&M.Hide, &M.Horn, &M.Membrane})
            {
                D::Skin(*Part, Q, Positions, Normals);
                for (std::size_t I = 0; I < Positions.size(); ++I) assert(Positions[I].Finite() && Normals[I].Finite());
            }
        }
    D::State Fly;
    Fly.Current = D::Clip::Fly;
    Fly.ClipTime = 1.25 * .25;
    const double Up = Tip(D::Evaluate(Fly)).Y;
    Fly.ClipTime = 1.25 * .75;
    const double Down = Tip(D::Evaluate(Fly)).Y;
    assert(Up - Down > 2.);
    D::State Bite;
    Bite.Current = D::Clip::Attack;
    Bite.ClipTime = .5;
    assert(D::Evaluate(Bite).JawOpen > .6 && P.JawOpen < .3);
    D::State Dead;
    Dead.Current = D::Clip::Death;
    Dead.ClipTime = 3;
    const D::Pose Fallen = D::Evaluate(Dead);
    assert(Fallen.RootOffset.Y < -.9 && Fallen.EyeGlow < 1e-9);
    // Looking right turns the snout toward +X; the breath leaves the mouth forward and down.
    const auto Want = D::LookWant({6, 2.2, 6});
    assert(Want.first > .6 && Want.first < 1.1);
    D::State Watch;
    Watch.LookYaw = Want.first; Watch.LookPitch = Want.second;
    const D::Pose Turned = D::Evaluate(Watch);
    assert(D::MouthPosition(Turned).X > D::MouthPosition(P).X + .3);
    assert(D::MouthDirection(P).Z > .6 && D::MouthDirection(P).Y < 0);
    assert(D::LookWant({0, 2, -8}).first == 0);
    // The breath cone faces outward and colours bake from the hide masks.
    assert(Outward(D::Flame(7, .14, 1.6)) > 0);
    const D::Look L;
    const Rgba Belly = D::BakeHide({1, 0, 0, 0}, L), Mouth = D::BakeHide({0, 0, 1, 0}, L);
    assert(std::abs(Belly.R - L.Belly.R * .9) < 1e-9 && std::abs(Mouth.G - L.Mouth.G) < 1e-9 && Mouth.A > .3);
    std::cout << "dragon: 47 bones, tier 1 elder " << M.Hide.Triangles() + M.Horn.Triangles() + M.Membrane.Triangles() + M.Eye.Triangles() << " triangles\n";
}

static void Warden()
{
    namespace W = NexoWarden;
    const auto& J = W::Joints();
    assert(J.size() == 16 && W::JointIndex("hips") == 0 && W::JointIndex("weapon") >= 0);
    for (std::size_t I = 1; I < J.size(); ++I) assert(J[I].Parent >= 0 && J[I].Parent < int(I));
    // Part triangle counts equal to the Godot meshes.
    assert(W::Torso().Triangles() == 1472 && W::Helm(false).Triangles() == 1480 && W::Helm(true).Triangles() == 1856 && W::Cape().Triangles() == 240);
    assert(W::Limb(.22, {.34, .26}, {.31, .23}, 0, 20).Triangles() == 360 && W::Shell(.24, .75, 1.25, 20).Triangles() == 320);
    assert(W::Gauntlet(1).Triangles() == 208 && W::Sabaton(20).Triangles() == 500);
    // Closed parts face outward.
    assert(Volume(W::Torso()) > 0 && Volume(W::Limb(.38, {.11, .1}, {.09, .085}, .015, 20)) > 0 && Outward(W::Sabaton(20)) > 0);
    assert(Outward(W::Helm(true)) > 0 && Outward(W::TorusPart(.3, .35)) > 0 && Outward(W::BoxPart()) > 0);
    {
        Surface Can;
        Cylinder(Can, .13, .2, .16);
        Sphere(Can, .04, {0, 1, 0});
        assert(Volume(Can) > 0);
    }
    for (bool Boss : {false, true})
        for (int Tier : {0, 1})
        {
            const W::Model& M = W::Shared(Boss, Tier);
            std::size_t Total = 0;
            for (const W::JointParts& P : M.Parts)
                for (const Surface& S : P.Sections) { Valid(S, 1); Total += S.Triangles(); }
            assert(Total > 8000 && Total < 20000);
            assert(!M.Parts[W::JointIndex("weapon")].Sections[int(W::Role::Blade)].Vertices.empty());
            assert(!M.Parts[W::JointIndex("neck")].Sections[int(W::Role::Visor)].Vertices.empty());
        }
    // Idle: the sword rests point-down in front; the head is about 2.3 m up.
    std::vector<Quat> Q;
    std::vector<V3> P;
    W::State Idle;
    W::Globals(W::Evaluate(Idle), Q, P);
    const int Weapon = W::JointIndex("weapon"), Neck = W::JointIndex("neck"), Hips = W::JointIndex("hips");
    assert(Q[Weapon].Rotate({0, 1, 0}).Y < -.2 && Q[Weapon].Rotate({0, 1, 0}).Z > .5 && P[Neck].Y > 2.2 && P[Neck].Y < 2.5);
    // Attack: the blade swings back over the helm on the wind-up and is out in front at StrikeAt.
    W::State Swing;
    Swing.Current = W::Clip::Attack;
    Swing.ClipTime = .3;
    W::Globals(W::Evaluate(Swing), Q, P);
    assert(Q[Weapon].Rotate({0, 1, 0}).Z < -.5 && P[Weapon].Y > 2.);
    Swing.ClipTime = W::StrikeAt;
    W::Globals(W::Evaluate(Swing), Q, P);
    const V3 Point = P[Weapon] + Q[Weapon].Rotate({0, 1.5, 0});
    assert(Point.Z > 1. && P[Weapon].Z > .4);
    // Walking swings the legs; death kneels and dims the visor.
    W::State Walk;
    Walk.Current = W::Clip::Walk;
    Walk.ClipTime = 1.15 * .25;
    assert(std::abs(W::Evaluate(Walk).Euler[W::JointIndex("hip_l")].X) > .3);
    W::State Dead;
    Dead.Current = W::Clip::Death;
    Dead.ClipTime = 3;
    const W::Pose Fallen = W::Evaluate(Dead);
    W::Globals(Fallen, Q, P);
    assert(Fallen.HipsY < .7 && Fallen.VisorGlow < 1e-9 && P[Hips].Y < .7);
    for (const Quat& R : Q) assert(std::isfinite(R.W));
    // The helm turns toward the traveler, within limits.
    const auto Want = W::LookWant({5, 2.5, 5});
    assert(Want.first > .7 && Want.first <= .9 && std::abs(Want.second) < 1e-9 && W::LookWant({0, 2, -5}).first == 0);
    W::State Look;
    Look.LookYaw = Want.first;
    assert(W::Evaluate(Look).Euler[Neck].Y > .6);
    std::cout << "warden: " << J.size() << " joints, " << int(W::Role::Count) << " material roles\n";
}

int main()
{
    Dragon();
    Warden();
    std::cout << "PASS bosses: dread dragon rig, meshes, skinning and clips; Nexus Warden armor, joints and clips\n";
    return 0;
}
