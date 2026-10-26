// Writes posed meshes of the portable boss cores (NexoDreadDragon.h, NexoWarden.h) as Wavefront OBJ files in
// Godot space (Y-up metres) so the Unreal port's geometry can be rendered and compared outside the engine.
// g++ -std=c++17 -O2 -Iunreal/Source/NexoMMORPG/Public unreal/Tools/export_bosses.cpp -o export && ./export <dir>
#include "NexoDreadDragon.h"
#include "NexoWarden.h"
#include <fstream>
#include <iostream>
using namespace NexoProcedural;

static void Write(std::ofstream& Out, int& Base, const std::string& Group, const std::vector<V3>& P, const std::vector<V3>& N, const Surface& S)
{
    Out << "g " << Group << "\n";
    for (const V3& V : P) Out << "v " << V.X << " " << V.Y << " " << V.Z << "\n";
    for (const V3& V : N) Out << "vn " << V.X << " " << V.Y << " " << V.Z << "\n";
    for (std::size_t I = 0; I + 2 < S.Indices.size(); I += 3)
    {
        Out << "f";
        for (int K = 0; K < 3; ++K) { const int J = Base + S.Indices[I + K] + 1; Out << " " << J << "//" << J; }
        Out << "\n";
    }
    Base += int(P.size());
}

int main(int Count, char** Args)
{
    const std::string Dir = Count > 1 ? Args[1] : ".";
    struct Shot { const char* Name; NexoDreadDragon::Clip Clip; double At; bool Elder; double Yaw; };
    for (const Shot& S : {Shot{"dragon-idle", NexoDreadDragon::Clip::Idle, 2., false, .5}, Shot{"dragon-fly", NexoDreadDragon::Clip::Fly, .3, false, 0.},
             Shot{"dragon-elder-attack", NexoDreadDragon::Clip::Attack, .55, true, 0.}})
    {
        const NexoDreadDragon::Meshes& M = NexoDreadDragon::Shared(1, S.Elder);
        NexoDreadDragon::State State;
        State.Current = S.Clip; State.ClipTime = S.At; State.Time = S.At + 3; State.LookYaw = S.Yaw; State.Flaring = S.Clip == NexoDreadDragon::Clip::Attack;
        const NexoDreadDragon::Pose Pose = NexoDreadDragon::Evaluate(State);
        std::ofstream Out(Dir + "/" + S.Name + ".obj");
        int Base = 0;
        std::vector<V3> P, N;
        const std::pair<const char*, const Surface*> Parts[] = {{"hide", &M.Hide}, {"horn", &M.Horn}, {"membrane", &M.Membrane}, {"eye", &M.Eye}};
        for (const auto& [Group, Surf] : Parts)
        {
            NexoDreadDragon::Skin(*Surf, Pose, P, N);
            for (V3& V : P) V = V * NexoDreadDragon::Size;
            Write(Out, Base, Group, P, N, *Surf);
        }
    }
    for (const auto& [Name, Boss, Clip, At] : {std::tuple<const char*, bool, NexoWarden::Clip, double>{"warden-guard", false, NexoWarden::Clip::Idle, 1.},
             {"warden-boss", true, NexoWarden::Clip::Idle, 1.}, {"warden-boss-attack", true, NexoWarden::Clip::Attack, .3}})
    {
        const NexoWarden::Model& Model = NexoWarden::Shared(Boss, 1);
        NexoWarden::State State;
        State.Current = Clip; State.ClipTime = At; State.Time = At;
        std::vector<Quat> Q; std::vector<V3> G;
        NexoWarden::Globals(NexoWarden::Evaluate(State), Q, G);
        std::ofstream Out(Dir + "/" + Name + ".obj");
        int Base = 0;
        for (std::size_t J = 0; J < Model.Parts.size(); ++J)
            for (int R = 0; R < int(NexoWarden::Role::Count); ++R)
            {
                const Surface& S = Model.Parts[J].Sections[R];
                if (S.Vertices.empty()) continue;
                std::vector<V3> P, N;
                for (const Vertex& V : S.Vertices) { P.push_back(G[J] + Q[J].Rotate(V.P)); N.push_back(Q[J].Rotate(V.N)); }
                Write(Out, Base, NexoWarden::RoleName(NexoWarden::Role(R)), P, N, S);
            }
    }
    std::cout << "exported 6 posed meshes to " << Dir << "\n";
    return 0;
}
