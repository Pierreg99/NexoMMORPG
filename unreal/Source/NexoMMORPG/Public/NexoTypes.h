#pragma once
#include "CoreMinimal.h"
#include "NexoTypes.generated.h"

struct FNexoWorldInfo
{
    FString Id, Name, Map, Ground, Dragon, Objective;
    int32 Biome = 0;
    FLinearColor Fog = FLinearColor(.2f,.25f,.3f), Accent = FLinearColor(0.f,1.f,1.f);
};
struct FNexoModelInfo
{
    FString Id, Name, Package, Asset, Category;
    bool bSkeletal = false;
    TArray<FString> Clips;
    FString ObjectPath() const { return Package / Asset + TEXT(".") + Asset; }
    FString AnimationPath(const FString& Clip) const
    { const FString A = TEXT("A_") + Name + TEXT("_") + Clip; return Package / A + TEXT(".") + A; }
};
struct FNexoSkinInfo { FString Id, Name; FLinearColor Primary, Secondary, Trim, Emissive; };
struct FNexoAbilityInfo
{
    FString Id, Name; int32 Mode = 0;
    float Duration = 1.f, Cooldown = 6.f;
    FLinearColor Color = FLinearColor(0.f,1.f,1.f);
};
USTRUCT()
struct FNexoProgress
{
    GENERATED_BODY()
    UPROPERTY(SaveGame) FString WorldId;
    UPROPERTY(SaveGame) int32 Anchors = 0;
    UPROPERTY(SaveGame) bool bClaimed = false;
};
USTRUCT()
struct FNexoItemStack
{
    GENERATED_BODY()
    UPROPERTY(SaveGame) FString Id;
    UPROPERTY(SaveGame) int32 Count = 0;
};
