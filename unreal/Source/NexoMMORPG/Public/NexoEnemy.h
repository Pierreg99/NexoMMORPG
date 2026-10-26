#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "NexoEnemy.generated.h"
UCLASS()
class NEXOMMORPG_API ANexoEnemy : public ACharacter
{
    GENERATED_BODY()
public:
    ANexoEnemy();
    virtual void BeginPlay() override;
    virtual void Tick(float Delta) override;
    virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& Out) const override;
    UPROPERTY(ReplicatedUsing=OnRep_Health) float Health = 70.f;
    UPROPERTY(Replicated) bool bBoss = false;
    // Worldscale wild patrols: own model, wander/aggro/leash behaviour, respawn and experience only.
    UPROPERTY(Replicated) bool bPatrol = false;
    UPROPERTY(Replicated) FString ModelId;
    UPROPERTY(Replicated) float ModelScale = 1.f;
    // Replicated so clients can draw the boss bar.
    UPROPERTY(Replicated) float MaxHealth = 70.f;
    float AttackDamage = 12.f, AggroRange = 1200.f, LeashRange = 1600.f, WanderRange = 350.f, RespawnSeconds = 45.f;
    int32 RewardExperience = 0;
    FVector Home;
    bool IsAlive() const { return Health > 0.f; }
    void ReceiveAbility(AController* InstigatorController, float Damage, float RootSeconds, FVector Impulse);
private:
    UFUNCTION() void OnRep_Health();
    UFUNCTION(NetMulticast, Unreliable) void MulticastAction(int32 Action);
    void PlayMotion(int32 Action);
    UPROPERTY() TObjectPtr<class UStaticMeshComponent> FallbackBody;
    // Anchor guardians and the boss wear the procedural Nexus Warden (NexoBossVisuals.h) instead of a model.
    UPROPERTY() TObjectPtr<class UNexoWardenComponent> Warden;
    UPROPERTY() TArray<TObjectPtr<class UAnimSequence>> MotionClips;
    int32 CurrentMotion = INDEX_NONE;
    double MotionUntil = 0.;
    double RootUntil = 0., AttackReady = 0., WanderAt = 0.;
    FVector WanderTarget = FVector::ZeroVector;
    bool bShownDead = false;
    void Revive();
};
