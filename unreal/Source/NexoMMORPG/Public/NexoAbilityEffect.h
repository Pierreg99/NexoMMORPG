#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "NexoTypes.h"
#include "NexoAbilityEffect.generated.h"
class UStaticMeshComponent;
class UMaterialInstanceDynamic;

// Transient cosmetic actor spawned separately on each machine by the character's multicast.
UCLASS()
class NEXOMMORPG_API ANexoAbilityEffect : public AActor
{
    GENERATED_BODY()
public:
    ANexoAbilityEffect();
    virtual void BeginPlay() override;
    virtual void Tick(float Delta) override;
    FNexoAbilityInfo Skill;
    bool bReducedMotion = false;
private:
    UPROPERTY() TArray<TObjectPtr<UStaticMeshComponent>> Parts;
    UPROPERTY() TObjectPtr<UMaterialInstanceDynamic> EffectMaterial;
    float Elapsed = 0.f;
};
