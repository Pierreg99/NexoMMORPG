#include "NexoPlayerState.h"
#include "NexoGameInstance.h"
#include "NexoCharacter.h"
#include "NexoRules.h"
#include "Net/UnrealNetwork.h"
ANexoPlayerState::ANexoPlayerState(){ReadyTimes.Init(0.,9);}
void ANexoPlayerState::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
    Super::GetLifetimeReplicatedProps(OutLifetimeProps);
    DOREPLIFETIME(ANexoPlayerState,Progress);DOREPLIFETIME(ANexoPlayerState,Inventory);DOREPLIFETIME(ANexoPlayerState,Essence);DOREPLIFETIME(ANexoPlayerState,Experience);
    DOREPLIFETIME(ANexoPlayerState,AvatarId);DOREPLIFETIME(ANexoPlayerState,PaletteId);DOREPLIFETIME(ANexoPlayerState,ReadyTimes);DOREPLIFETIME(ANexoPlayerState,HeroClass);DOREPLIFETIME(ANexoPlayerState,HeroReadyAt);
}
void ANexoPlayerState::CopyProperties(APlayerState* Other)
{
    Super::CopyProperties(Other);
    if(auto* N=Cast<ANexoPlayerState>(Other)){N->Progress=Progress;N->Inventory=Inventory;N->Essence=Essence;N->Experience=Experience;N->AvatarId=AvatarId;N->PaletteId=PaletteId;N->HeroClass=HeroClass;N->ReadyTimes.Init(0.,9);}
}
FNexoProgress ANexoPlayerState::GetProgress(const FString& Id) const
{
    if(const auto* P=Progress.FindByPredicate([&](const FNexoProgress& V){return V.WorldId==Id;}))return *P;
    FNexoProgress Empty;Empty.WorldId=Id;return Empty;
}
bool ANexoPlayerState::CanEnterEndworld() const
{
    return GetProgress(TEXT("hyper-dimension")).bClaimed && GetProgress(TEXT("quantum-realms")).bClaimed && GetProgress(TEXT("devil-haze-sky")).bClaimed;
}
bool ANexoPlayerState::Activate(const FString& WorldId,int32 Anchor,double Distance)
{
    const auto* GI=GetGameInstance<UNexoGameInstance>();if(!HasAuthority() || !GI || !GI->World(WorldId))return false;
    auto* P=Progress.FindByPredicate([&](const FNexoProgress& V){return V.WorldId==WorldId;});
    FNexoProgress New;New.WorldId=WorldId;
    NexoRules::Progress Core{static_cast<uint8>(P?P->Anchors:0),P?P->bClaimed:false};
    if(!NexoRules::Activate(Core,Anchor,Distance))return false;
    if(!P){Progress.Add(New);P=&Progress.Last();}P->Anchors=Core.Anchors;
    TArray<FString> Items;for(const auto& M:GI->Models)if(M.Category==TEXT("item"))Items.Add(M.Id);
    if(Items.Num())GiveItem(Items[(Anchor+Progress.Num())%Items.Num()]);
    ForceNetUpdate();Persist();return true;
}
bool ANexoPlayerState::Claim(const FString& WorldId,double Distance)
{
    if(!HasAuthority())return false;
    auto* P=Progress.FindByPredicate([&](const FNexoProgress& V){return V.WorldId==WorldId;});if(!P)return false;
    NexoRules::Progress Core{static_cast<uint8>(P->Anchors),P->bClaimed};
    if(!NexoRules::Claim(Core,Distance))return false;
    P->bClaimed=true;Essence+=50;ForceNetUpdate();Persist();return true;
}
int32 ANexoPlayerState::ItemCount(const FString& Id) const
{const auto* Item=Inventory.FindByPredicate([&](const FNexoItemStack& I){return I.Id==Id;});return Item?Item->Count:0;}
void ANexoPlayerState::GiveItem(const FString& Id,int32 Count)
{
    const auto* GI=GetGameInstance<UNexoGameInstance>();const auto* M=GI?GI->Model(Id):nullptr;
    if(!HasAuthority() || !M || M->Category!=TEXT("item") || Count<=0)return;
    auto* Item=Inventory.FindByPredicate([&](const FNexoItemStack& I){return I.Id==Id;});
    if(Item)Item->Count=FMath::Min(999,Item->Count+FMath::Min(Count,999));
    else{FNexoItemStack New;New.Id=Id;New.Count=FMath::Min(Count,999);Inventory.Add(New);}ForceNetUpdate();
}
bool ANexoPlayerState::ConsumeItem(const FString& Id)
{
    if(!HasAuthority())return false;
    auto* Item=Inventory.FindByPredicate([&](const FNexoItemStack& I){return I.Id==Id;});
    if(!Item || Item->Count<1)return false;--Item->Count;ForceNetUpdate();Persist();return true;
}
void ANexoPlayerState::SetAppearance(const FString& Avatar,const FString& Palette)
{
    const auto* GI=GetGameInstance<UNexoGameInstance>();const auto* M=GI?GI->Model(Avatar):nullptr;
    if(!HasAuthority() || !M || M->Category!=TEXT("avatar"))return;
    if(!Palette.IsEmpty() && !GI->Skins.ContainsByPredicate([&](const FNexoSkinInfo& S){return S.Id==Palette;}))return;
    AvatarId=Avatar;PaletteId=Palette;OnRep_Appearance();ForceNetUpdate();Persist();
}
int32 ANexoPlayerState::GetLevel() const{return NexoRules::LevelForXp(Experience);}
float ANexoPlayerState::GetMaxHealth() const{return float(NexoHeroes::MaxHealth(GetHero(),NexoRules::MaxHealth(GetLevel())));}
const NexoHeroes::HeroClass* ANexoPlayerState::GetHero() const
{const auto* GI=GetGameInstance<UNexoGameInstance>();return GI?GI->Hero(HeroClass):nullptr;}
void ANexoPlayerState::SetHeroClass(const FString& Id)
{
    const auto* GI=GetGameInstance<UNexoGameInstance>();
    if(!HasAuthority() || !GI || !GI->Hero(Id) || Id==HeroClass)return;
    HeroClass=Id;HeroReadyAt=0.;OnRep_Appearance();
    if(auto* C=Cast<ANexoCharacter>(GetPawn())){C->Health=FMath::Min(C->Health,GetMaxHealth());C->ForceNetUpdate();}
    ForceNetUpdate();Persist();
}
void ANexoPlayerState::GrantExperience(int32 Amount)
{
    if(!HasAuthority() || Amount<=0)return;
    const int32 Before=GetLevel();
    Experience=FMath::Min(Experience+FMath::Min(Amount,100000),NexoRules::XpForLevel(NexoRules::MaxLevel));
    if(GetLevel()>Before)if(auto* C=Cast<ANexoCharacter>(GetPawn())){C->Health=GetMaxHealth();C->ForceNetUpdate();}
    ForceNetUpdate();Persist();
}
void ANexoPlayerState::OnRep_Appearance(){if(auto* C=Cast<ANexoCharacter>(GetPawn()))C->ApplyAppearance();}
void ANexoPlayerState::Persist(){if(auto* GI=GetGameInstance<UNexoGameInstance>())GI->SaveOffline(this);}
