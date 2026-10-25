#pragma once
#include "CoreMinimal.h"
#include "GameFramework/PlayerState.h"
#include "NexoTypes.h"
#include "NexoPlayerState.generated.h"
UCLASS()
class NEXOMMORPG_API ANexoPlayerState : public APlayerState
{
    GENERATED_BODY()
public:
    ANexoPlayerState();
    virtual void GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& Out) const override;
    virtual void CopyProperties(APlayerState* Other) override;
    UPROPERTY(Replicated) TArray<FNexoProgress> Progress;
    UPROPERTY(Replicated) TArray<FNexoItemStack> Inventory;
    UPROPERTY(Replicated) int32 Essence = 0;
    UPROPERTY(Replicated) int32 Experience = 0;
    UPROPERTY(ReplicatedUsing=OnRep_Appearance) FString AvatarId = TEXT("nexus-scout-full-pilot");
    UPROPERTY(ReplicatedUsing=OnRep_Appearance) FString PaletteId;
    UPROPERTY(Replicated) TArray<double> ReadyTimes;
    FNexoProgress GetProgress(const FString& Id) const;
    bool CanEnterEndworld() const;
    bool Activate(const FString& WorldId, int32 Anchor, double Distance);
    bool Claim(const FString& WorldId, double Distance);
    int32 ItemCount(const FString& Id) const;
    void GiveItem(const FString& Id, int32 Count = 1);
    bool ConsumeItem(const FString& Id);
    void SetAppearance(const FString& Avatar, const FString& Palette);
    int32 GetLevel() const;
    float GetMaxHealth() const;
    // Server-only: adds experience; a level-up refills the pawn to its new maximum health.
    void GrantExperience(int32 Amount);
    void Persist();
private:
    UFUNCTION() void OnRep_Appearance();
};
