#pragma once
#include "CoreMinimal.h"
#include "Engine/GameInstance.h"
#include "GameFramework/SaveGame.h"
#include "Dom/JsonObject.h"
#include "NexoTypes.h"
#include "NexoVehicles.h"
#include "NexoDragonFlight.h"
#include "NexoSuperpowers.h"
#include "NexoStory.h"
#include "NexoHeroes.h"
#include "NexoGameInstance.generated.h"
class ANexoPlayerState;

UCLASS()
class NEXOMMORPG_API UNexoSaveGame : public USaveGame
{
    GENERATED_BODY()
public:
    UPROPERTY(SaveGame) int32 Version = 1;
    UPROPERTY(SaveGame) TArray<FNexoProgress> Progress;
    UPROPERTY(SaveGame) TArray<FNexoItemStack> Inventory;
    UPROPERTY(SaveGame) int32 Essence = 0;
    UPROPERTY(SaveGame) int32 Experience = 0;
    UPROPERTY(SaveGame) FString AvatarId = TEXT("nexus-scout-full-pilot");
    UPROPERTY(SaveGame) FString PaletteId;
    UPROPERTY(SaveGame) int32 Quality = 2;
    UPROPERTY(SaveGame) bool bReducedMotion = false;
    UPROPERTY(SaveGame) FString HeroClass = TEXT("Scout");
};
UCLASS()
class NEXOMMORPG_API UNexoGameInstance : public UGameInstance
{
    GENERATED_BODY()
public:
    virtual void Init() override;
    TArray<FNexoWorldInfo> Worlds;
    TArray<FNexoModelInfo> Models;
    TArray<FNexoSkinInfo> Skins;
    TArray<FNexoAbilityInfo> Abilities;
    // Shared Worldscale catalog: region flora kits, clearings, budgets and patrol layout.
    TSharedPtr<FJsonObject> Worldscale;
    // Optional catalogs shared with Godot; an absent file leaves the struct empty without a data error.
    FNexoVehicleCatalog Vehicles;
    FNexoSuperpowers Superpowers;
    FNexoDragonCatalog Dragons;
    FNexoStoryCatalog Story;
    // Hero classes from heroes.json (NexoHeroes.h); empty when the catalog is absent.
    std::vector<NexoHeroes::HeroClass> Heroes;
    const NexoHeroes::HeroClass* Hero(const FString& Id) const;
    int32 Quality = 2;
    bool bReducedMotion = false;
    FString DataError;
    const FNexoModelInfo* Model(const FString& Id) const;
    const FNexoWorldInfo* World(const FString& Id) const;
    void ApplyQuality(int32 Value);
    void SaveOffline(const ANexoPlayerState* State);
    void RestoreOffline(ANexoPlayerState* State);
private:
    UPROPERTY() TObjectPtr<UNexoSaveGame> SaveData;
};
