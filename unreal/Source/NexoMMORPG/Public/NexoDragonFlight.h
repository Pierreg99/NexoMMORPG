#pragma once
#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "Dom/JsonObject.h"
#include "NexoDragonFlight.generated.h"
class USceneComponent;
class UAnimSequence;

// Content/Data/dragons.json: species, flights per region, the tyrant boss and riding tuning (metres, seconds).
// Look: hide, belly and membrane colours (hex) and the base ember glow of the procedural dread dragon.
struct FNexoDragonSpecies
{
    FString Id, Name, Element, Breath = TEXT("#ff6a1a"), Hide = TEXT("#1a1414"), Belly = TEXT("#4a3a30"), Membrane = TEXT("#3a1210");
    float Scale = 1.f, FlightSpeed = 12.f, CruiseAltitude = 15.f, Ember = .25f;
};
struct FNexoTyrantTuning
{
    float Scale = 2.5f, HealthBase = 1200.f, HealthPerRegion = 150.f, BreathDamage = 30.f, SlamDamage = 40.f, BiteDamage = 25.f, EnrageBelow = .3f;
    int32 RewardGold = 500, RewardXp = 600;
    float Health(int32 WorldIndex) const { return HealthBase + HealthPerRegion * FMath::Clamp(WorldIndex, 0, 11); }
    bool Enraged(float Current, float Maximum) const { return Maximum > 0.f && Current > 0.f && Current / Maximum < EnrageBelow; }
};
struct FNexoDragonRiding { float Speed = 18.f, Boost = 1.6f, Climb = 8.f, Ceiling = 60.f; };
struct FNexoDragonCatalog
{
    TArray<FNexoDragonSpecies> Species;
    TArray<int32> FlightsPerRegion; // 12 entries
    FNexoTyrantTuning Tyrant;
    FNexoDragonRiding Riding;
    bool bLoaded = false;
    int32 Flights(int32 WorldIndex) const { return FlightsPerRegion.IsValidIndex(WorldIndex) ? FlightsPerRegion[WorldIndex] : 0; }
};

// The region dragon's 60 s cycle from godot/scripts/game.gd _fly_dragon, as a pure function in Godot metres
// (X, Up, Z): perched until 18 s, takeoff to 21 s, a banking circuit until 51 s, landing until 54 s.
namespace NexoDragonFlight
{
    constexpr double Cycle = 60., PerchedUntil = 18., TakeoffUntil = 21., CircuitUntil = 51., LandingUntil = 54.;
    constexpr double WorldOffset = 7., CenterLift = 15., RadiusShare = .55, MinRadius = 18., MaxRadius = 34., Bank = .32;
    enum class EPhase : uint8 { Perched, Takeoff, Circuit, Landing };
    struct FPoint { double X = 0, Up = 0, Z = 0; };
    struct FSample { FPoint Position; EPhase Phase = EPhase::Perched; bool bAirborne = false; double BankTarget = 0; };
    bool ReadCatalog(const FJsonObject& Data, FNexoDragonCatalog& Out, FString& Error);
    // Godot's ease(x, curve) for the in-out curves used here.
    inline double Ease(double X, double Curve)
    {
        X = FMath::Clamp(X, 0., 1.);
        if (Curve > 0) return Curve < 1 ? 1 - FMath::Pow(1 - X, 1 / Curve) : FMath::Pow(X, Curve);
        if (Curve < 0) return X < .5 ? FMath::Pow(X * 2, -Curve) * .5 : (1 - FMath::Pow(1 - (X - .5) * 2, -Curve)) * .5 + .5;
        return 0;
    }
    inline FSample Sample(double Seconds, int32 WorldIndex, const FPoint& Perch, double CenterGround, double ExplorableRadius)
    {
        const double C = FMath::Fmod(Seconds + WorldIndex * WorldOffset, Cycle);
        const FPoint Center{0, CenterGround + CenterLift, 0};
        const double Radius = FMath::Clamp(ExplorableRadius * RadiusShare, MinRadius, MaxRadius);
        const auto Circuit = [&](double S)
        {
            const double Angle = FMath::Atan2(Perch.Z, Perch.X) + (S - TakeoffUntil) * .2;
            return FPoint{Center.X + FMath::Cos(Angle) * Radius, Center.Up + FMath::Sin((S - TakeoffUntil) * .5) * .12 * Radius, Center.Z + FMath::Sin(Angle) * Radius};
        };
        const auto Lerp = [](const FPoint& A, const FPoint& B, double K) { return FPoint{A.X + (B.X - A.X) * K, A.Up + (B.Up - A.Up) * K, A.Z + (B.Z - A.Z) * K}; };
        FSample Out;
        if (C < PerchedUntil || C >= LandingUntil) { Out.Position = Perch; return Out; }
        Out.bAirborne = true;
        if (C < TakeoffUntil)
        {
            const double K = Ease((C - PerchedUntil) / (TakeoffUntil - PerchedUntil), -2.);
            Out.Position = Lerp(Perch, Circuit(TakeoffUntil), K); Out.Position.Up += FMath::Sin(K * PI) * 3.; Out.Phase = EPhase::Takeoff;
        }
        else if (C < CircuitUntil) { Out.Position = Circuit(C); Out.Phase = EPhase::Circuit; Out.BankTarget = Bank; }
        else { Out.Position = Lerp(Circuit(CircuitUntil), Perch, Ease((C - CircuitUntil) / (LandingUntil - CircuitUntil), -2.)); Out.Phase = EPhase::Landing; }
        return Out;
    }
    // Godot (x, up, z) metres -> Unreal (X, Y, Z-up) centimetres, as NexoWorldscale::ToUnreal.
    inline FVector ToUnreal(const FPoint& P) { return FVector(P.X * 100., P.Z * 100., P.Up * 100.); }
}

// Drives a dragon visual along NexoDragonFlight::Sample: heading follows the flight, it banks into the circuit
// and switches between its Fly and Idle clips (imported skeletal dragons, or the procedural dread dragon's
// clips). Reduced motion freezes it, as in Godot.
UCLASS(ClassGroup=(Nexo), meta=(BlueprintSpawnableComponent))
class NEXOMMORPG_API UNexoDragonFlightComponent : public UActorComponent
{
    GENERATED_BODY()
public:
    UNexoDragonFlightComponent();
    virtual void TickComponent(float Delta, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;
    // Target defaults to the owner's root. Perch and ground are Unreal centimetres; radius in metres.
    void Configure(USceneComponent* InTarget, const FVector& PerchCm, int32 InWorldIndex, float CenterGroundCm, float ExplorableRadiusMetres, UAnimSequence* InFly, UAnimSequence* InIdle);
    NexoDragonFlight::EPhase GetPhase() const { return Phase; }
private:
    UPROPERTY() TObjectPtr<USceneComponent> Target;
    UPROPERTY() TObjectPtr<UAnimSequence> FlyClip;
    UPROPERTY() TObjectPtr<UAnimSequence> IdleClip;
    NexoDragonFlight::FPoint Perch;
    NexoDragonFlight::EPhase Phase = NexoDragonFlight::EPhase::Perched;
    int32 WorldIndex = 0;
    double CenterGround = 0, Radius = 24, Clock = 0;
    float Yaw = 0.f, Roll = 0.f;
    bool bConfigured = false, bWasAirborne = false;
};
