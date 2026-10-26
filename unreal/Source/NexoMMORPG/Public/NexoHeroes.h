#pragma once
// Engine-independent hero class rules shared with godot/scripts/heroes.gd and Content/Data/heroes.json:
// stat multipliers, the passive hooks (outgoing and incoming damage, last stand, regeneration, kill
// effects) and the class skill's area test and cooldown. Also compiled by unreal/Tests/heroes.cpp.
#include <algorithm>
#include <cmath>
#include <string>
#include <vector>

namespace NexoHeroes
{
    struct Stats { double Health = 1, Damage = 1, Melee = 1, Ability = 1, Armor = 0, Speed = 1, Cooldown = 1, Stamina = 1; };
    struct Passive { std::string Name, Kind, Text; double Value = 0, Threshold = 0; };
    struct Skill
    {
        std::string Name, Text;
        double Cooldown = 10, Radius = 0, Cone = 0, Damage = 0, Root = 0, Push = 0, Burn = 0, Slow = 0, Shield = 0, Phase = 0, Heal = 0,
            Dash = 0, Interval = .5, Haste = 1, HasteSeconds = 0, Lifesteal = 0;
        int Fx = 0, Pulses = 1;
        bool Echo = false;
    };
    struct HeroClass
    {
        std::string Id, Name, Role, Motif, Color, Summary;
        bool New = false;
        Stats Stat;
        Passive Trait;
        Skill Signature;
        bool Is(const char* Kind) const { return Trait.Kind == Kind; }
    };

    inline const HeroClass* Find(const std::vector<HeroClass>& Classes, const std::string& Id)
    {
        for (const HeroClass& C : Classes) if (C.Id == Id) return &C;
        return nullptr;
    }

    inline double MaxHealth(const HeroClass* C, double Base) { return C ? std::round(Base * C->Stat.Health) : Base; }
    inline double Speed(const HeroClass* C, bool Hasted) { return C ? C->Stat.Speed * (Hasted ? C->Signature.Haste : 1.) : 1.; }
    inline double AbilityCooldown(const HeroClass* C, double Base, double LevelScale) { return Base * (C ? C->Stat.Cooldown : 1.) * LevelScale; }
    inline double AbilityRadius(const HeroClass* C, double Radius) { return C && C->Is("radius") ? Radius * C->Trait.Value : Radius; }
    inline int Experience(const HeroClass* C, int Amount) { return C && C->Is("xp") ? int(std::lround(Amount * C->Trait.Value)) : Amount; }

    // What the passive needs to know about a hit.
    struct HitContext { double Health = 1, MaxHealth = 1, TargetHealth = 1, TargetMax = 1; bool Locked = false, Riposte = false; };

    // Every hit the traveler lands: damage stat, rage at low health, marked prey, ambush and riposte.
    inline double Outgoing(const HeroClass* C, double Amount, const HitContext& H)
    {
        if (!C) return Amount;
        Amount *= C->Stat.Damage;
        if (C->Is("low_health_damage") && H.Health < H.MaxHealth * C->Trait.Threshold) Amount *= C->Trait.Value;
        if (C->Is("lock_damage") && H.Locked) Amount *= C->Trait.Value;
        if (C->Is("ambush") && H.TargetHealth >= H.TargetMax - .01) Amount *= C->Trait.Value;
        if (C->Is("riposte") && H.Riposte) Amount *= C->Trait.Value;
        return Amount;
    }

    struct Incoming { double Damage = 0; bool LastStand = false; };
    // Incoming damage after guard: armor and Standhaft; Gottesschild leaves 1 health once per Threshold seconds.
    inline Incoming Receive(const HeroClass* C, double Amount, double Health, double MaxHealth, double Now, double LastStandAt)
    {
        Incoming Out{Amount, false};
        if (!C) return Out;
        double Armor = C->Stat.Armor;
        if (C->Is("fortify") && Health < MaxHealth * C->Trait.Threshold) Armor += C->Trait.Value;
        Out.Damage = Amount * (1. - std::max(-.5, std::min(.8, Armor)));
        if (C->Is("last_stand") && Out.Damage >= Health && Now - LastStandAt >= C->Trait.Threshold)
        {
            Out.Damage = std::max(0., Health - 1.);
            Out.LastStand = true;
        }
        return Out;
    }

    // Health regained this frame (Feldreparatur, Lebensquell) after Threshold seconds without a hit.
    inline double Regen(const HeroClass* C, double SinceHurt, double Delta)
    {
        return C && C->Is("regen") && SinceHurt >= C->Trait.Threshold ? C->Trait.Value * Delta : 0.;
    }
    inline double KillHeal(const HeroClass* C) { return C && C->Is("kill_heal") ? C->Trait.Value : 0.; }

    // The class skill's area: a circle, or a cone of Cone degrees around Facing (x, z in metres; Facing normalised).
    inline bool Covers(double OX, double OZ, double FX, double FZ, double Radius, double Cone, double X, double Z)
    {
        const double DX = X - OX, DZ = Z - OZ, D = std::sqrt(DX * DX + DZ * DZ);
        if (D > Radius) return false;
        if (Cone <= 0 || D < .6) return true;
        const double Cos = std::max(-1., std::min(1., (DX * FX + DZ * FZ) / D));
        return std::acos(Cos) * 180. / 3.14159265358979323846 <= Cone * .5;
    }

    // Seconds after the cast at which each pulse lands (one immediate hit unless Pulses > 1 or a dash).
    inline std::vector<double> PulseTimes(const Skill& S)
    {
        std::vector<double> Out;
        if (S.Pulses > 1) for (int I = 0; I < S.Pulses; ++I) Out.push_back(.05 + I * S.Interval);
        else Out.push_back(S.Dash > 0 ? .2 : 0.);
        if (S.Echo) Out.push_back(.6);
        return Out;
    }
}
