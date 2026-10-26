#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "NexoTypes.h"
#include "NexoWorldDirector.generated.h"
class UProceduralMeshComponent;
class UStaticMeshComponent;
class USkeletalMeshComponent;
class UMaterialInstanceDynamic;
class ANexoEnemy;
class ANexoCharacter;
// Ambient animal on a circular route; the component itself is owned through ANexoWorldDirector::Generated.
struct FNexoRoamer
{
    TWeakObjectPtr<USceneComponent> Node;
    FVector2D Center = FVector2D::ZeroVector;
    float Phase = 0.f, Radius = 300.f, Speed = .15f, Height = 0.f;
};
UCLASS()
class NEXOMMORPG_API ANexoWorldDirector : public AActor
{
    GENERATED_BODY()
public:
    ANexoWorldDirector();
    virtual void BeginPlay() override;
    virtual void Tick(float Delta) override;
    virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& Out) const override;
    UPROPERTY(ReplicatedUsing=OnRep_WorldIndex) int32 WorldIndex = 0;
    bool bAssetsMissing = false;
    const FNexoWorldInfo* GetWorldInfo() const;
    float GroundZ(float X, float Y) const;
    FVector GetAnchorLocation(int32 Index) const;
    FVector GetPortalLocation() const;
    bool CanActivateAnchor(int32 Index) const;
    bool HasLivingBoss() const;
    // The boss bar's subject: the living boss within 40 m, else the nearest living anchor guardian within 18 m.
    ANexoEnemy* EngagedFoe(const FVector& From) const;
    void ApplyAreaEffect(ANexoCharacter* Caster, const FNexoAbilityInfo& Skill);
    // The caster's hero class skill (NexoHeroes.h): self effects, then hits in a circle or cone, pulses and burns.
    void ApplyClassSkill(ANexoCharacter* Caster);
    void SpawnAbilityVisual(const FVector& Location, const FNexoAbilityInfo& Skill);
    void ApplyQuality();
    // Worldscale evidence for HUD/QA: authored flora instances and physical blockers in this region.
    int32 FloraInstances = 0;
    int32 FloraBlockers = 0;
private:
    void BuildFlora(const FNexoWorldInfo& Info, TFunctionRef<void(USceneComponent*)> Keep);
    void SpawnPatrols(const FNexoWorldInfo& Info);
    UFUNCTION() void OnRep_WorldIndex();
    void BuildWorld();
    UPROPERTY() TObjectPtr<UProceduralMeshComponent> Terrain;
    UPROPERTY() TArray<TObjectPtr<USceneComponent>> Generated;
    UPROPERTY() TArray<TObjectPtr<UStaticMeshComponent>> Animated;
    UPROPERTY(Replicated) TArray<TObjectPtr<ANexoEnemy>> Enemies;
    UPROPERTY(Replicated) TArray<TObjectPtr<ANexoEnemy>> Patrols;
    UPROPERTY() TArray<TObjectPtr<UMaterialInstanceDynamic>> FloraMaterials;
    TArray<float> FloraDensity;
    TArray<FNexoRoamer> Roamers;
    UPROPERTY() TArray<TObjectPtr<UStaticMeshComponent>> AnchorMeshes;
    UPROPERTY() TObjectPtr<USkeletalMeshComponent> Companion;
    // The region's procedural dread dragon and the flight cycle that carries it.
    UPROPERTY() TObjectPtr<class UNexoDreadDragonComponent> Dread;
    UPROPERTY() TObjectPtr<class UNexoDragonFlightComponent> DragonFlight;
    UPROPERTY() TObjectPtr<USkeletalMeshComponent> RewardChest;
    TArray<FTransform> RestTransforms;
    UPROPERTY() TArray<TObjectPtr<USceneComponent>> MotionRoots;
    TArray<FTransform> MotionRest;
    int32 BuiltWorldIndex = INDEX_NONE;
    bool bChestOpened = false;
    float VisualTime = 0.f;
};
