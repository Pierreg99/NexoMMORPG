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
    FVector Home;
    bool IsAlive() const { return Health > 0.f; }
    void ReceiveAbility(AController* InstigatorController, float Damage, float RootSeconds, FVector Impulse);
private:
    UFUNCTION() void OnRep_Health();
    UFUNCTION(NetMulticast, Unreliable) void MulticastAction(int32 Action);
    void PlayMotion(int32 Action);
    UPROPERTY() TObjectPtr<class UStaticMeshComponent> FallbackBody;
    UPROPERTY() TArray<TObjectPtr<class UAnimSequence>> MotionClips;
    int32 CurrentMotion = INDEX_NONE;
    double MotionUntil = 0.;
    double RootUntil = 0., AttackReady = 0.;
};
