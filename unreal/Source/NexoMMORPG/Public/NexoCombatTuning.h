#pragma once
// Engine-independent combat tuning in metres/seconds. Mirrors godot/scripts/combat_rules.gd (weapons, combos,
// guard/parry, dodge frames, stamina, the ABILITIES table and cooldown_scale), the runtime rules of
// godot/scripts/combat.gd (burn ticks, push/pull, armor, phase) and the enemy timings of godot/scripts/game.gd
// (_attack_step telegraph, camp alert). Also compiled by the standalone test unreal/Tests/combat.cpp.
#include <algorithm>
#include <array>
#include <cmath>
#include <cstring>

namespace NexoCombatTuning
{
    // ---------------------------------------------------------------- abilities (catalog mode 0-8)
    // Damage at level 1, radius, root seconds, push (negative pulls toward the caster), burn damage per tick,
    // slow seconds, phase (untouchable) seconds, a strike at the arrival point, and a half-strength echo.
    struct Ability
    {
        double Damage = 0, Radius = 0, Root = 0, Push = 0, Burn = 0, Slow = 0, Phase = 0;
        bool Arrive = false, Echo = false;
        const char* Text = "";
    };
    inline const std::array<Ability, 9>& Abilities()
    {
        static const std::array<Ability, 9> Table{{
            {24, 5.5, 0, 0, 2.5, 0, 0, false, false, "Glutstoß um dich herum; setzt Gegner 3 s in Brand."},
            {22, 7.5, 0, 3, 0, 0, 0, false, false, "Flutwelle; stößt alle Gegner im Umkreis zurück."},
            {10, 6, 0, 0, 0, 3, 0, false, false, "Eisschild: 2,5 s ohne Schaden; Frost trifft und verlangsamt nahe Gegner 3 s."},
            {26, 5.5, 4, 0, 0, 0, 0, false, false, "Wurzeln halten Gegner 4 s fest."},
            {0, 0, 0, 0, 0, 0, .55, false, false, "Schattenschritt nach vorn; kurz unberührbar."},
            {32, 7.5, 0, -2, 0, 0, 0, false, false, "Sternenriss; zieht Gegner zu dir heran."},
            {36, 4, 0, 0, 0, 0, .45, true, false, "Faltsprung nach vorn; Schaden am Zielpunkt, kurz unberührbar."},
            {18, 7.5, 1, 0, 0, 0, 0, false, true, "Quantenimpuls; wiederholt sich nach 0,6 s mit halber Kraft."},
            {48, 5.5, 0, 3, 0, 0, 0, false, false, "Höllennova mit Rückstoß; der stärkste Einzelschlag."}}};
        return Table;
    }
    inline const Ability& AbilityFor(int Mode) { return Abilities()[static_cast<std::size_t>(std::clamp(Mode, 0, 8))]; }
    // Cooldowns shorten by 1 % per level above the first, at most 25 % (no lower clamp, as in Godot).
    inline double CooldownScale(int Level) { return 1. - std::min(.25, (Level - 1) * .01); }
    constexpr int ShieldMode = 2, StrongMode = 8;
    constexpr double ArrivalDelay = .2, EchoDelay = .6, EchoScale = .5, PulseRoot = 1.;
    constexpr double PhaseDashSpeed = 16, PhaseDashSeconds = .18, ArrivalDistance = 2.9;

    // ---------------------------------------------------------------- burns, push/pull, armor
    constexpr double BurnTick = .5, BurnSeconds = 3.;
    inline int BurnTicks() { return static_cast<int>(std::round(BurnSeconds / BurnTick)); } // 6
    struct Burn { double Damage = 0, Next = 0; int Ticks = 0; };
    // A new burn ticks first one tick from now; igniting a burning target only refills its ticks.
    inline void Ignite(Burn& B, bool bAlreadyBurning, double Damage, double Now)
    {
        if (bAlreadyBurning) { B.Ticks = BurnTicks(); return; }
        B = {Damage, Now + BurnTick, BurnTicks()};
    }
    // At most one tick per update, like combat.gd; returns true when a tick of B.Damage is due now.
    inline bool BurnStep(Burn& B, double Now, bool bTargetAlive)
    {
        if (!bTargetAlive || B.Ticks <= 0 || Now < B.Next) return false;
        B.Next += BurnTick; --B.Ticks; return true;
    }
    inline bool BurnFinished(const Burn& B, bool bTargetAlive) { return !bTargetAlive || B.Ticks <= 0; }
    // Planar displacement along caster->target: pushes move away; pulls move closer but stop 1.3 m from the caster.
    // Bosses ignore both.
    inline double PushDisplacement(double Push, double Distance) { return Push > 0 ? Push : std::max(Push, 1.3 - Distance); }
    constexpr double ArmorPerPiece = .04;
    inline double ArmorReduction(int Pieces) { return std::clamp(Pieces, 0, 4) * ArmorPerPiece; }

    // ---------------------------------------------------------------- enemy telegraph and camp alert
    constexpr double WindupSeconds = .45, StrikeReach = 2.4, EngageReach = 1.9;
    constexpr double GuardianInterval = 1.6, BossInterval = 1.1, PatrolInterval = 1.4, SlowIntervalScale = 1.5, SlowSpeedScale = .5;
    constexpr double GuardianDamage = 12, BossDamage = 24;
    constexpr double CampAlertSeconds = 8, CampAlertDistance = 24, CampLeashScale = 1.5;
    constexpr double LeaderHealthScale = 2.4, LeaderDamageScale = 1.5;
    constexpr int LeaderExperienceScale = 3;
    struct Telegraph { double AttackAt = 0, StrikeAt = -1; };
    enum class Step { Idle, WindUp, Committed, Strike, Missed };
    // Mirrors game.gd _attack_step: the wind-up starts inside 1.9 m, the hit lands .45 s later only if the
    // target is still within 2.4 m. Every result except Idle means the attacker is committed (does not move).
    inline Step AttackStep(Telegraph& T, double Now, double RootUntil, double Distance, double Interval, bool bEngaged, bool bTargetAlive)
    {
        if (Now < RootUntil) { T.StrikeAt = -1; return Step::Idle; }
        if (T.StrikeAt > 0)
        {
            if (Now < T.StrikeAt) return Step::Committed;
            T.StrikeAt = -1;
            return Distance < StrikeReach && bTargetAlive ? Step::Strike : Step::Missed;
        }
        if (bEngaged && Distance < EngageReach && Now >= T.AttackAt && bTargetAlive)
        {
            T.AttackAt = Now + Interval; T.StrikeAt = Now + WindupSeconds;
            return Step::WindUp;
        }
        return Step::Idle;
    }
    inline bool Alerted(double AlertUntil, double Now) { return AlertUntil > Now; }

    // ---------------------------------------------------------------- melee (combat_rules.gd)
    struct Weapon
    {
        const char* Id; const char* Name;
        std::array<double, 3> Damage;
        double Reach, Arc, Windup, Strike, Duration;
        std::array<const char*, 3> Poses;
        double Stamina, Push;
        const char* Color;
    };
    inline const std::array<Weapon, 3>& Weapons()
    {
        static const std::array<Weapon, 3> Table{{
            {"unarmed", "Nexus-Faust", {10, 12, 18}, 1.7, 1.3, .1, .2, .42, {"punch_r", "punch_l", "uppercut"}, 5, 1.5, "#9fe8ff"},
            {"item-riftblade", "Rissklinge", {17, 19, 28}, 2.3, 1.9, .12, .24, .46, {"slash_r", "slash_l", "overhead"}, 7, 2, "#7fe9ff"},
            {"item-hellglaive", "Höllengleve", {25, 25, 42}, 3.1, 2.5, .2, .36, .66, {"sweep", "thrust", "overhead"}, 10, 3.2, "#ff7a3e"}}};
        return Table;
    }
    inline const Weapon& WeaponFor(const char* Id)
    {
        for (const Weapon& W : Weapons()) if (Id && std::strcmp(W.Id, Id) == 0) return W;
        return Weapons()[0];
    }
    inline bool IsWeapon(const char* Id) { return Id && std::strcmp(Id, "unarmed") != 0 && &WeaponFor(Id) != &Weapons()[0]; }
    constexpr double ComboWindow = .45, HeavyThreshold = .3, MaxCharge = 1, HeavyStamina = 22, HeavyTimeScale = 1.35, HeavyReachScale = 1.15;
    constexpr double DodgeStamina = 24, DodgeDuration = .38, DodgeSpeed = 11, IFrameStart = .04, IFrameEnd = .3;
    constexpr double ParryWindow = .25, ParryRoot = 1.6, ParryStamina = 15, GuardBreakSeconds = 1;
    constexpr double MaxStamina = 100, StaminaRegen = 26, StaminaDelay = .6;
    inline int NextStep(int Previous, double SinceEnd)
    {
        if (Previous < 0 || Previous >= 2 || !std::isfinite(SinceEnd) || SinceEnd > ComboWindow) return 0;
        return Previous + 1;
    }
    inline double LightDamage(const Weapon& W, int Step, double LevelScale) { return W.Damage[static_cast<std::size_t>(std::clamp(Step, 0, 2))] * LevelScale; }
    inline double HeavyDamage(const Weapon& W, double Charge, double LevelScale) { return LightDamage(W, 2, LevelScale) * (1.6 + std::clamp(Charge, 0., MaxCharge)); }
    inline double ChargeFor(double Held) { return std::clamp((Held - HeavyThreshold) / (MaxCharge - HeavyThreshold), 0., 1.); }
    // Planar (x, z) hit test: inside reach plus body radius and inside the arc around the facing.
    inline bool InArc(double OX, double OZ, double FX, double FZ, double TX, double TZ, double Reach, double Arc, double Radius = .4)
    {
        const double DX = TX - OX, DZ = TZ - OZ, Distance = std::hypot(DX, DZ);
        if (Distance > Reach + Radius) return false;
        if (Distance < .35) return true;
        const double FL = std::hypot(FX, FZ);
        if (FL < 1e-9) return false;
        const double AX = FX / FL, AZ = FZ / FL, BX = DX / Distance, BZ = DZ / Distance;
        return std::abs(std::atan2(AX * BZ - AZ * BX, AX * BX + AZ * BZ)) <= Arc * .5 + std::atan2(Radius, Distance);
    }
    struct Guard { double Damage = 0, Stamina = 0; bool Parry = false, Blocked = false; };
    inline Guard Guarded(double Amount, bool bBlocking, double BlockAge, double FX, double FZ, double AX, double AZ, bool bShield)
    {
        const double FL = std::hypot(FX, FZ), AL = std::hypot(AX, AZ);
        const bool Front = FL > 1e-9 && AL > 1e-9 && (FX / FL) * (AX / AL) + (FZ / FL) * (AZ / AL) > .25;
        if (!bBlocking || !Front) return {Amount, 0, false, false};
        if (BlockAge <= ParryWindow) return {0, 0, true, true};
        const double Reduction = bShield ? .85 : .6;
        return {Amount * (1 - Reduction), Amount * 1.2, false, true};
    }
    inline bool DodgeInvulnerable(double SinceStart) { return SinceStart >= IFrameStart && SinceStart <= IFrameEnd; }
    inline double Regen(double Stamina, double SinceSpent, double Delta) { return SinceSpent < StaminaDelay ? Stamina : std::min(MaxStamina, Stamina + StaminaRegen * Delta); }

    // Incoming hit pipeline of combat.gd receive_hit: shield, phase, dodge frames, parry/block, then armor.
    enum class Outcome { Shielded, Phased, Dodged, Parried, Hit };
    struct Incoming { Outcome Result = Outcome::Hit; double Damage = 0, StaminaCost = 0; bool Blocked = false; };
    inline Incoming ResolveIncoming(double Amount, double Now, double ShieldUntil, double PhaseUntil, bool bDodging, double SinceDodge,
        const Guard& G, int ArmorPieces)
    {
        if (Now < ShieldUntil) return {Outcome::Shielded, 0, 0, false};
        if (Now < PhaseUntil) return {Outcome::Phased, 0, 0, false};
        if (bDodging && DodgeInvulnerable(SinceDodge)) return {Outcome::Dodged, 0, 0, false};
        if (G.Parry) return {Outcome::Parried, 0, 0, true};
        (void)Amount;
        return {Outcome::Hit, G.Damage * (1 - ArmorReduction(ArmorPieces)), G.Stamina, G.Blocked};
    }
}
