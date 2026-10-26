#pragma once
#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "NexoCharacter.generated.h"
class USpringArmComponent;
class UCameraComponent;
class UStaticMeshComponent;
class USkeletalMeshComponent;
UCLASS()
class NEXOMMORPG_API ANexoCharacter : public ACharacter
{
    GENERATED_BODY()
public:
    ANexoCharacter();
    virtual void BeginPlay() override;
    virtual void Tick(float Delta) override;
    virtual void SetupPlayerInputComponent(UInputComponent* Input) override;
    virtual void PossessedBy(AController* NewController) override;
    virtual void OnRep_PlayerState() override;
    virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& Out) const override;
    virtual float TakeDamage(float Amount,const FDamageEvent& Event,AController* EventInstigator,AActor* Causer) override;
    UPROPERTY(Replicated) float Health = 100.f;
    UPROPERTY(Replicated) double ShieldUntil = 0.;
    // Class skill haste (Relaisfeld, Sprintimpuls); walk speed also follows the hero class.
    UPROPERTY(Replicated) double HasteUntil = 0.;
    UPROPERTY(ReplicatedUsing=OnRep_Sprinting) bool bSprinting = false;
    UPROPERTY(ReplicatedUsing=OnRep_Equipment) FString EquippedId;
    void ApplyAppearance();
    void SetSprint(bool bEnabled);
    void PhaseStep(float Distance = 260.f);
    void EquipItem(const FString& Id);
    void MoveForward(float Value);
    void MoveRight(float Value);
    UFUNCTION(NetMulticast,Unreliable) void MulticastAbility(int32 Index);
    UFUNCTION(NetMulticast,Unreliable) void MulticastClassSkill(int32 Fx,FLinearColor Color,FVector At);
    void RefreshSpeed();
private:
    UPROPERTY() TObjectPtr<USpringArmComponent> CameraBoom;
    UPROPERTY() TObjectPtr<UCameraComponent> FollowCamera;
    UPROPERTY() TObjectPtr<UStaticMeshComponent> Equipment;
    UPROPERTY() TObjectPtr<USkeletalMeshComponent> AnimatedEquipment;
    UPROPERTY() TObjectPtr<UStaticMeshComponent> FallbackVisual;
    FString CurrentClip;
    void TurnRate(float Value);
    void LookRate(float Value);
    UFUNCTION() void OnRep_Equipment();
    UFUNCTION() void OnRep_Sprinting();
};
