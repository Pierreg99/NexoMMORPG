#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Pawn.h"
#include "Dom/JsonObject.h"
#include "NexoVehicles.generated.h"
class UBoxComponent;
class UStaticMeshComponent;
class USpringArmComponent;
class UCameraComponent;
class ANexoCharacter;

// One hover car from Content/Data/vehicles.json. Assumed catalog units (to be checked against the Godot
// vehicles module): metres, kilograms, metres per second (maxSpeed), m/s² (acceleration), radians per second
// (turnRate), grip 0..1 (share of sideways slip removed per GripRate second), seconds for boost.
struct FNexoVehicleInfo
{
    FString Id, Name, Class;
    float Length = 4.4f, Width = 2.f, Height = 1.2f, HoverHeight = .6f, Mass = 1200.f;
    float MaxSpeed = 30.f, BoostFactor = 1.5f, Acceleration = 12.f, TurnRate = 1.6f, Grip = .8f;
    FLinearColor Paint = FLinearColor(.1f,.12f,.16f), Accent = FLinearColor(.8f,.85f,.9f), Glow = FLinearColor(0.f,1.f,1.f);
    int32 Seats = 2;
    float BoostSeconds = 3.f, BoostRecharge = 6.f;
    // Imported by Tools/import_assets.py from assets/models/vehicles/<id>.glb.
    FString MeshPath() const;
};
struct FNexoVehicleParking { int32 PerRegion = 0; float Clearance = 4.f, MinDistanceFromCamp = 12.f; };
struct FNexoVehicleCatalog
{
    TArray<FNexoVehicleInfo> Vehicles;
    FNexoVehicleParking Parking;
    const FNexoVehicleInfo* Find(const FString& Id) const { return Vehicles.FindByPredicate([&](const FNexoVehicleInfo& V){return V.Id==Id;}); }
};
namespace NexoVehicles
{
    constexpr float GripRate = 8.f, DriftGrip = .25f, EnterDistance = 350.f;
    bool ReadCatalog(const FJsonObject& Data, FNexoVehicleCatalog& Out, FString& Error);
    // Boost energy 0..1: drains over BoostSeconds while boosting, refills over BoostRecharge otherwise.
    inline float StepBoost(float Energy, bool bBoosting, float Delta, const FNexoVehicleInfo& Info)
    {
        if (bBoosting && Energy > 0.f) return FMath::Max(0.f, Energy - Delta / FMath::Max(.1f, Info.BoostSeconds));
        return FMath::Min(1.f, Energy + Delta / FMath::Max(.1f, Info.BoostRecharge));
    }
    // Unreal-side parking rule (metres, catalog plane): walkable, dry spots inside the explorable radius, at least
    // MinDistanceFromCamp from every enemy camp and Clearance from every other point of interest and car.
    // Deterministic per region; the Godot vehicles module may place cars differently until both are aligned.
    TArray<FVector2D> ParkingSpots(int32 Biome, int32 WorldIndex, const FNexoVehicleParking& Parking, const TArray<FVector2D>& PatrolHomes);
}

// Four-point hover car: each corner traces down and applies a spring-damper force; drive, grip, drift and boost
// come from the catalog. Physics runs on the authority; the driving client sends its input.
UCLASS()
class NEXOMMORPG_API ANexoHoverCar : public APawn
{
    GENERATED_BODY()
public:
    ANexoHoverCar();
    virtual void BeginPlay() override;
    virtual void Tick(float Delta) override;
    virtual void SetupPlayerInputComponent(UInputComponent* Input) override;
    virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& Out) const override;
    UPROPERTY(ReplicatedUsing=OnRep_VehicleId) FString VehicleId;
    UPROPERTY(Replicated) TObjectPtr<ANexoCharacter> Driver;
    UPROPERTY(Replicated) float BoostEnergy = 1.f;
    // Server: the character's controller possesses the car; the character rides hidden in the seat.
    bool CanEnter(const ANexoCharacter* Character) const;
    bool Enter(ANexoCharacter* Character);
    // Server: puts the driver beside the car, keeps its health and returns control.
    bool Exit();
    ANexoCharacter* GetDriver() const { return Driver; }
    static ANexoHoverCar* FindNearest(const UWorld* World, const FVector& Location, float MaxDistance = NexoVehicles::EnterDistance);
    // Local input from the controller (touch pad, sprint and jump bindings live on the PlayerController).
    void SetTouchDrive(FVector2D Value) { TouchDrive = Value; }
    void SetBoost(bool bEnabled) { bBoostHeld = bEnabled; }
    void SetDrift(bool bEnabled) { bDrift = bEnabled; }
    float GetSpeed() const;
    const FNexoVehicleInfo& GetInfo() const { return Info; }
private:
    UPROPERTY() TObjectPtr<UBoxComponent> Chassis;
    UPROPERTY() TObjectPtr<UStaticMeshComponent> Body;
    UPROPERTY() TObjectPtr<UStaticMeshComponent> Underglow;
    UPROPERTY() TObjectPtr<USpringArmComponent> CameraBoom;
    UPROPERTY() TObjectPtr<UCameraComponent> Camera;
    FNexoVehicleInfo Info;
    FVector2D TouchDrive = FVector2D::ZeroVector;
    float AxisThrottle = 0.f, AxisSteer = 0.f, Throttle = 0.f, Steer = 0.f, SendAt = 0.f;
    bool bBoostHeld = false, bDrift = false;
    int32 Contacts = 0;
    void ApplyVehicle();
    void Hover(float Delta);
    void Drive(float Delta);
    void ThrottleAxis(float Value) { AxisThrottle = Value; }
    void SteerAxis(float Value) { AxisSteer = Value; }
    UFUNCTION(Server, Unreliable) void ServerDrive(float InThrottle, float InSteer, bool bInBoost, bool bInDrift);
    UFUNCTION() void OnRep_VehicleId();
};
