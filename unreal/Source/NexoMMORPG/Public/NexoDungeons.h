#pragma once
// Engine-independent boss dungeon rules in metres/seconds. Mirrors godot/scripts/dungeons.gd: the Hyper-Riss
// waves, Hyperdrache and Hypergod health, damage scaling, the five hyper-abilities' hit tests, the signature
// weighting of the ability choice and the reward rule. Tuning defaults match Content/Data/dungeons.json.
// Also compiled by the standalone test unreal/Tests/dungeons.cpp.
#include <array>
#include <cmath>
#include <cstring>

namespace NexoDungeons
{
    constexpr double Pi = 3.14159265358979323846;
    constexpr double ArenaAltitude = 420., ArenaRadius = 19., GateReach = 3.4, ExitReach = 2.6;
    constexpr int Minions = 4, Escorts = 2, Waves = 3;
    constexpr double WaveDelay = 3., FirstWaveDelay = 2.;
    constexpr double GodHealthBase = 2400., GodHealthPerRegion = 320., PhaseTwoBelow = .5, Cadence = 3.4, EnragedPace = .65;
    constexpr int RewardGold = 500, RewardGoldPerRegion = 150, RewardXp = 600, RewardXpPerRegion = 60;
    constexpr double DragonHealthBase = 900., DragonHealthPerRegion = 140., DragonDamage = 20., DragonScale = 1.7;
    constexpr double PalmRadius = 4.4, PalmDamage = 18.;

    struct Ability { const char* Id; const char* Name; double Damage, Radius, Seconds; };
    // Prismenstrahl: Radius is the beam range; Meteorhagel: impact radius; Singularität: nova radius;
    // Zeitbruch: pulse radius; Echo-Klone: no damage.
    inline const std::array<Ability, 5>& Abilities()
    {
        static const std::array<Ability, 5> Table{{
            {"prismenstrahl", "Prismenstrahl", 26, 24, 3.2},
            {"meteorhagel", "Meteorhagel", 30, 3, 1.1},
            {"singularitaet", "Singularität", 40, 9, 2.6},
            {"zeitbruch", "Zeitbruch", 14, 12, 3.5},
            {"echos", "Echo-Klone", 0, 0, 1},
        }};
        return Table;
    }
    constexpr double BeamWidth = .16, BeamSweep = 4.7, BeamJumpClear = .6, BeamWarn = .9;
    constexpr int MeteorCount = 6, MeteorBonusEnraged = 3;
    constexpr double MeteorInterval = .45, Pull = 4.5, PullEnraged = 1.3, Slow = .5;

    struct God { const char* Id; const char* Name; const char* Signature; };
    inline const std::array<God, 4>& Gods()
    {
        static const std::array<God, 4> Table{{{"aion", "Aion", "zeitbruch"}, {"solara", "Solara", "prismenstrahl"},
            {"vorrax", "Vorrax", "singularitaet"}, {"kyrion", "Kyrion", "meteorhagel"}}};
        return Table;
    }
    inline const God& GodFor(int WorldIndex) { return Gods()[((WorldIndex % 4) + 4) % 4]; }

    inline int Region(int WorldIndex) { return WorldIndex < 0 ? 0 : (WorldIndex > 11 ? 11 : WorldIndex); }
    inline double GodHealth(int WorldIndex) { return GodHealthBase + GodHealthPerRegion * Region(WorldIndex); }
    inline double DragonHealth(int WorldIndex) { return DragonHealthBase + DragonHealthPerRegion * Region(WorldIndex); }
    inline bool Enraged(double Health, double MaxHealth) { return MaxHealth > 0 && Health > 0 && Health < MaxHealth * PhaseTwoBelow; }
    // Region scaling (+8 % per region) and +25 % in Hyperform.
    inline double Damage(double Base, int WorldIndex, bool bEnraged) { return Base * (1. + Region(WorldIndex) * .08) * (bEnraged ? 1.25 : 1.); }
    inline double CadenceSeconds(bool bEnraged) { return Cadence * (bEnraged ? EnragedPace : 1.); }

    struct Reward { int Gold = 0, Xp = 0; bool bArtifact = false; };
    // The first clear per region pays in full with an artifact; repeats pay a quarter.
    inline Reward RewardFor(int WorldIndex, bool bFirstClear)
    {
        Reward Out{RewardGold + RewardGoldPerRegion * Region(WorldIndex), RewardXp + RewardXpPerRegion * Region(WorldIndex), bFirstClear};
        if (!bFirstClear) { Out.Gold /= 4; Out.Xp /= 4; }
        return Out;
    }

    // Godot yaw convention: atan2(x, z).
    inline double Wrap(double Angle) { while (Angle > Pi) Angle -= 2 * Pi; while (Angle < -Pi) Angle += 2 * Pi; return Angle; }
    // Beam yaw after the warning: from Start, sweeping Sweep radians over the ability's seconds.
    inline double BeamYaw(double Start, double Sweep, double Age, double Pace)
    {
        const double Warn = BeamWarn * Pace;
        if (Age < Warn) return Start;
        const double K = (Age - Warn) / Abilities()[0].Seconds;
        return Start + Sweep * (K < 0 ? 0 : (K > 1 ? 1 : K));
    }
    // The beam hits a traveler within range, inside the beam's half-width plus body width, below jump clearance.
    inline bool BeamHits(double Dx, double Dz, double HeightAboveFloor, double Yaw)
    {
        const double Distance = std::sqrt(Dx * Dx + Dz * Dz);
        const double Off = std::abs(Wrap(std::atan2(Dx, Dz) - Yaw));
        return Distance < Abilities()[0].Radius && Off < BeamWidth + std::atan2(.45, Distance > .1 ? Distance : .1) && HeightAboveFloor < BeamJumpClear;
    }
    inline int MeteorTotal(bool bEnraged) { return MeteorCount + (bEnraged ? MeteorBonusEnraged : 0); }
    inline bool MeteorHits(double Dx, double Dz, double HeightAboveFloor) { return std::sqrt(Dx * Dx + Dz * Dz) < Abilities()[1].Radius && HeightAboveFloor < 2.5; }
    // Singularity pull per second toward the point; stops 0.9 m out and while dodging.
    inline double PullSpeed(double Distance, bool bEnraged, bool bDodging) { return (Distance > .9 && !bDodging) ? Pull * (bEnraged ? PullEnraged : 1.) : 0.; }
    inline bool NovaHits(double Distance, double HeightAboveFloor) { return Distance < Abilities()[2].Radius && HeightAboveFloor < 4.; }
    inline bool TimeBreakHits(double Distance) { return Distance < Abilities()[3].Radius; }

    // Ability choice: the four attacks minus the last one, with the signature weighted three times;
    // in Hyperform the echoes come first whenever their 16 s timer is ready.
    struct Pool { std::array<const char*, 8> Ids{}; int Size = 0; };
    inline Pool ChoicePool(const char* Signature, const char* Last)
    {
        Pool Out;
        for (int I = 0; I < 4; ++I)
        {
            const char* Id = Abilities()[I].Id;
            if (Last && std::strcmp(Id, Last) == 0) continue;
            Out.Ids[Out.Size++] = Id;
            if (std::strcmp(Id, Signature) == 0) { Out.Ids[Out.Size++] = Id; Out.Ids[Out.Size++] = Id; }
        }
        return Out;
    }
    inline int EchoCount(int WorldIndex) { return 2 + (Region(WorldIndex) >= 6 ? 1 : 0); }
}
