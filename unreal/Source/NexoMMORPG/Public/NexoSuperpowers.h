#pragma once
#include "CoreMinimal.h"
#include "Dom/JsonObject.h"

// Content/Data/superpowers.json: the Nexus Eye vision mode, traversal tuning, Overdrive charge and the four
// ultimates (Gravity Well, Chrono Stasis, Orbital Lance, Nexus Wings). Metres and seconds.
struct FNexoEyeTuning { float Duration = 8.f, Cooldown = 12.f, Range = 40.f, EnergyPerSecond = 12.f, RechargePerSecond = 8.f; };
// Traversal values are read as numbers; a boolean in the catalog maps to 1/0 (an enabled flag).
struct FNexoTraversalTuning { float DoubleJump = 0.f, AirDash = 0.f, GlideFall = 0.f, GlideSpeed = 0.f, FlightSpeed = 0.f; };
struct FNexoOverdriveTuning { float ChargePerDamage = .5f, ChargePerKill = 10.f, Max = 100.f; };
struct FNexoUltimate { FString Id, Name, Text; float Cost = 100.f, Radius = 8.f, Duration = 3.f, Damage = 0.f; FLinearColor Color = FLinearColor(0.f,1.f,1.f); };
struct FNexoSuperpowers
{
    FNexoEyeTuning Eye;
    FNexoTraversalTuning Traversal;
    FNexoOverdriveTuning Overdrive;
    TArray<FNexoUltimate> Ultimates;
    bool bLoaded = false;
    const FNexoUltimate* Ultimate(const FString& Id) const { return Ultimates.FindByPredicate([&](const FNexoUltimate& U){return U.Id==Id;}); }
};

namespace NexoSuperpowers
{
    bool ReadCatalog(const FJsonObject& Data, FNexoSuperpowers& Out, FString& Error);

    // Overdrive: damage dealt and kills charge the meter up to Max; an ultimate spends its cost.
    inline float ChargeOverdrive(float Current, float DamageDealt, int32 Kills, const FNexoOverdriveTuning& T)
    {
        const float Gain = FMath::Max(0.f, FMath::IsFinite(DamageDealt) ? DamageDealt : 0.f) * T.ChargePerDamage + FMath::Max(0, Kills) * T.ChargePerKill;
        return FMath::Clamp(Current + Gain, 0.f, FMath::Max(0.f, T.Max));
    }
    inline bool CanUnleash(float Current, const FNexoUltimate& U) { return U.Cost >= 0.f && Current >= U.Cost; }
    inline bool Unleash(float& Current, const FNexoUltimate& U) { if (!CanUnleash(Current, U)) return false; Current -= U.Cost; return true; }

    // Nexus Eye energy model. Energy is 0..EyeCapacity (Unreal-side assumption: the schema gives no capacity).
    // Active: drains EnergyPerSecond and ends at zero energy or after Duration, then the cooldown starts.
    // Inactive: recharges RechargePerSecond.
    constexpr float EyeCapacity = 100.f;
    struct FEyeState { float Energy = EyeCapacity; double ActiveUntil = 0., ReadyAt = 0.; bool bActive = false; };
    inline bool CanOpenEye(const FEyeState& S, double Now, const FNexoEyeTuning& T)
    { return !S.bActive && Now >= S.ReadyAt && S.Energy >= FMath::Min(EyeCapacity, T.EnergyPerSecond); }
    inline bool ToggleEye(FEyeState& S, double Now, const FNexoEyeTuning& T)
    {
        if (S.bActive) { S.bActive = false; S.ReadyAt = Now + T.Cooldown; return true; }
        if (!CanOpenEye(S, Now, T)) return false;
        S.bActive = true; S.ActiveUntil = Now + T.Duration; return true;
    }
    // Returns true on the step that closes the Eye.
    inline bool StepEye(FEyeState& S, double Now, float Delta, const FNexoEyeTuning& T)
    {
        Delta = FMath::Max(0.f, Delta);
        if (S.bActive)
        {
            S.Energy = FMath::Max(0.f, S.Energy - T.EnergyPerSecond * Delta);
            if (S.Energy <= 0.f || Now >= S.ActiveUntil) { S.bActive = false; S.ReadyAt = Now + T.Cooldown; return true; }
            return false;
        }
        S.Energy = FMath::Min(EyeCapacity, S.Energy + T.RechargePerSecond * Delta);
        return false;
    }
    inline bool InEyeRange(const FVector& Viewer, const FVector& Target, const FNexoEyeTuning& T)
    { return FVector::DistSquared(Viewer, Target) <= FMath::Square(T.Range * 100.f); }
}
