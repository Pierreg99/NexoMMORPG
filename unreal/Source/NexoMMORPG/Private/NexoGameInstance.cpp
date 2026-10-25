#include "NexoGameInstance.h"
#include "NexoPlayerState.h"
#include "NexoRules.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"
#include "Serialization/JsonReader.h"
#include "Dom/JsonObject.h"
#include "Serialization/JsonSerializer.h"
#include "Kismet/GameplayStatics.h"
#include "GameFramework/GameUserSettings.h"
#include "Engine/Engine.h"
#include "Engine/World.h"

namespace
{
    // Optional catalog: false without an error when the file is absent, an error when it is unreadable.
    TSharedPtr<FJsonObject> ReadOptional(const FString& File, FString& Error)
    {
        const FString Path=FPaths::ProjectContentDir()/TEXT("Data")/File;FString Text;TSharedPtr<FJsonObject> Object;
        if(!FPaths::FileExists(Path))return nullptr;
        if(!FFileHelper::LoadFileToString(Text,*Path) || !FJsonSerializer::Deserialize(TJsonReaderFactory<>::Create(Text),Object) || !Object.IsValid())
        { Error += TEXT("Daten ungültig: ") + File + TEXT(". "); return nullptr; }
        return Object;
    }
    TArray<TSharedPtr<FJsonValue>> ReadRows(const FString& File, const FString& Key, FString& Error)
    {
        FString Text; TSharedPtr<FJsonObject> Object;
        if (!FFileHelper::LoadFileToString(Text, *(FPaths::ProjectContentDir()/TEXT("Data")/File)) ||
            !FJsonSerializer::Deserialize(TJsonReaderFactory<>::Create(Text),Object) || !Object.IsValid())
        { Error += TEXT("Daten fehlen/ungültig: ") + File + TEXT(". "); return {}; }
        const TArray<TSharedPtr<FJsonValue>>* Rows = nullptr;
        if (!Object->TryGetArrayField(Key,Rows)) { Error += TEXT("Katalog fehlt: ") + Key; return {}; }
        return *Rows;
    }
    FLinearColor ReadColor(const TSharedPtr<FJsonObject>& Row,const TCHAR* Key)
    { FString Hex; return Row->TryGetStringField(Key,Hex) ? FLinearColor(FColor::FromHex(Hex)) : FLinearColor::White; }
}
void UNexoGameInstance::Init()
{
    Super::Init();
    for (const auto& Value : ReadRows(TEXT("worlds.json"),TEXT("worlds"),DataError))
    {
        const auto Row=Value->AsObject(); if(!Row.IsValid()) continue;
        FNexoWorldInfo W;
        W.Id=Row->GetStringField(TEXT("id"));W.Name=Row->GetStringField(TEXT("name"));W.Map=Row->GetStringField(TEXT("map"));
        W.Ground=Row->GetStringField(TEXT("ground"));W.Dragon=Row->GetStringField(TEXT("dragon"));W.Objective=Row->GetStringField(TEXT("objective"));
        W.Biome=Row->GetIntegerField(TEXT("biome"));W.Fog=ReadColor(Row,TEXT("fog"));W.Accent=ReadColor(Row,TEXT("accent"));
        if(!W.Id.IsEmpty() && W.Biome>=0 && W.Biome<=10) Worlds.Add(W);
    }
    for (const auto& Value : ReadRows(TEXT("models.json"),TEXT("models"),DataError))
    {
        const auto Row=Value->AsObject();if(!Row.IsValid())continue;
        FNexoModelInfo M;M.Id=Row->GetStringField(TEXT("id"));M.Name=Row->GetStringField(TEXT("name"));
        M.Package=Row->GetStringField(TEXT("package"));M.Asset=Row->GetStringField(TEXT("asset"));M.Category=Row->GetStringField(TEXT("category"));M.bSkeletal=Row->GetBoolField(TEXT("skeletal"));
        const TArray<TSharedPtr<FJsonValue>>* Clips=nullptr;
        if(Row->TryGetArrayField(TEXT("clips"),Clips))for(const auto& C:*Clips)M.Clips.Add(C->AsString());
        if(M.Package.StartsWith(TEXT("/Game/Nexo/Models/")))Models.Add(M);
    }
    for (const auto& Value : ReadRows(TEXT("skins.json"),TEXT("skins"),DataError))
    {
        const auto Row=Value->AsObject();if(!Row.IsValid())continue;
        const auto Palette=Row->GetObjectField(TEXT("palette"));FNexoSkinInfo S;
        S.Id=Row->GetStringField(TEXT("id"));S.Name=Row->GetStringField(TEXT("name"));S.Primary=ReadColor(Palette,TEXT("primary"));
        S.Secondary=ReadColor(Palette,TEXT("secondary"));S.Trim=ReadColor(Palette,TEXT("trim"));S.Emissive=ReadColor(Palette,TEXT("emissive"));Skins.Add(S);
    }
    for(const auto& Value:ReadRows(TEXT("abilities.json"),TEXT("abilities"),DataError))
    {
        const auto Row=Value->AsObject();if(!Row.IsValid())continue;
        FNexoAbilityInfo A;A.Id=Row->GetStringField(TEXT("id"));A.Name=Row->GetStringField(TEXT("name"));A.Mode=Row->GetIntegerField(TEXT("mode"));
        A.Duration=Row->GetNumberField(TEXT("duration"));A.Cooldown=Row->GetNumberField(TEXT("cooldown"));A.Color=ReadColor(Row,TEXT("color"));
        if(A.Mode>=0 && A.Mode<=8 && A.Duration>0 && A.Cooldown>A.Duration)Abilities.Add(A);
    }
    {
        FString Text;TSharedPtr<FJsonObject> Object;const TSharedPtr<FJsonObject>* Kits=nullptr;
        if(FFileHelper::LoadFileToString(Text,*(FPaths::ProjectContentDir()/TEXT("Data/worldscale.json"))) &&
            FJsonSerializer::Deserialize(TJsonReaderFactory<>::Create(Text),Object) && Object.IsValid() &&
            Object->TryGetObjectField(TEXT("kits"),Kits) && (*Kits)->Values.Num()==12) Worldscale=Object;
        else DataError+=TEXT("Daten fehlen/ungültig: worldscale.json. ");
    }
    if(const TSharedPtr<FJsonObject> Data=ReadOptional(TEXT("vehicles.json"),DataError))NexoVehicles::ReadCatalog(*Data,Vehicles,DataError);
    if(const TSharedPtr<FJsonObject> Data=ReadOptional(TEXT("superpowers.json"),DataError))NexoSuperpowers::ReadCatalog(*Data,Superpowers,DataError);
    if(const TSharedPtr<FJsonObject> Data=ReadOptional(TEXT("dragons.json"),DataError))NexoDragonFlight::ReadCatalog(*Data,Dragons,DataError);
    if(const TSharedPtr<FJsonObject> Data=ReadOptional(TEXT("story.json"),DataError))NexoStory::ReadCatalog(*Data,Story,DataError);
    SaveData=Cast<UNexoSaveGame>(UGameplayStatics::LoadGameFromSlot(TEXT("NexoStandaloneV1"),0));
    if(!SaveData || SaveData->Version!=1)
    {
        SaveData=Cast<UNexoSaveGame>(UGameplayStatics::CreateSaveGameObject(UNexoSaveGame::StaticClass()));
#if PLATFORM_ANDROID
        if(SaveData)SaveData->Quality=0;
#endif
    }
    Quality=FMath::Clamp(SaveData->Quality,0,2);bReducedMotion=SaveData->bReducedMotion;
    ApplyQuality(Quality);
}
const FNexoModelInfo* UNexoGameInstance::Model(const FString& Id) const
{ return Models.FindByPredicate([&](const FNexoModelInfo& M){return M.Id==Id;}); }
const FNexoWorldInfo* UNexoGameInstance::World(const FString& Id) const
{ return Worlds.FindByPredicate([&](const FNexoWorldInfo& W){return W.Id==Id;}); }
void UNexoGameInstance::ApplyQuality(int32 Value)
{
    Quality=FMath::Clamp(Value,0,2);
    if(GEngine)if(UGameUserSettings* Settings=GEngine->GetGameUserSettings())
    {
        Settings->SetOverallScalabilityLevel(Quality==2?3:Quality==1?2:0);
        Settings->SetResolutionScaleValueEx(Quality==2?100.f:Quality==1?85.f:60.f);
        Settings->SetFrameRateLimit(Quality==0?30.f:60.f);Settings->ApplySettings(false);
    }
    if(SaveData){SaveData->Quality=Quality;SaveData->bReducedMotion=bReducedMotion;UGameplayStatics::SaveGameToSlot(SaveData,TEXT("NexoStandaloneV1"),0);}
}
void UNexoGameInstance::SaveOffline(const ANexoPlayerState* State)
{
    if(!State || !SaveData || !GetWorld() || GetWorld()->GetNetMode()!=NM_Standalone)return;
    SaveData->Progress=State->Progress;SaveData->Inventory=State->Inventory;SaveData->Essence=State->Essence;SaveData->Experience=State->Experience;
    SaveData->AvatarId=State->AvatarId;SaveData->PaletteId=State->PaletteId;
    UGameplayStatics::SaveGameToSlot(SaveData,TEXT("NexoStandaloneV1"),0);
}
void UNexoGameInstance::RestoreOffline(ANexoPlayerState* State)
{
    if(!State || !SaveData || !State->HasAuthority() || !GetWorld() || GetWorld()->GetNetMode()!=NM_Standalone)return;
    State->Progress.Empty();State->Inventory.Empty();State->Essence=0;
    for(const auto& P:SaveData->Progress)
    {
        if(!World(P.WorldId) || State->Progress.ContainsByPredicate([&](const FNexoProgress& Existing){return Existing.WorldId==P.WorldId;}))continue;
        FNexoProgress Clean=P;Clean.Anchors=FMath::Clamp(P.Anchors,0,7);Clean.bClaimed=P.bClaimed && Clean.Anchors==7;
        State->Progress.Add(Clean);if(Clean.bClaimed)State->Essence+=50;
    }
    for(const auto& I:SaveData->Inventory)if(const auto* M=Model(I.Id))
        if(M->Category==TEXT("item") && I.Count>0)State->GiveItem(I.Id,FMath::Min(I.Count,999));
    // Older v1 saves have no experience field and load at level 1.
    State->Experience=FMath::Clamp(SaveData->Experience,0,NexoRules::XpForLevel(NexoRules::MaxLevel));
    State->SetAppearance(SaveData->AvatarId,SaveData->PaletteId);
}
