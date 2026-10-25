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
    void ApplyAreaEffect(ANexoCharacter* Caster, const FNexoAbilityInfo& Skill);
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
    UPROPERTY() TArray<TObjectPtr<UStaticMeshComponent>> AnchorMeshes;
    UPROPERTY() TObjectPtr<USkeletalMeshComponent> Companion;
    UPROPERTY() TObjectPtr<USkeletalMeshComponent> RewardChest;
    TArray<FTransform> RestTransforms;
    UPROPERTY() TArray<TObjectPtr<USceneComponent>> MotionRoots;
    TArray<FTransform> MotionRest;
    int32 BuiltWorldIndex = INDEX_NONE;
    bool bChestOpened = false;
    float VisualTime = 0.f;
};
