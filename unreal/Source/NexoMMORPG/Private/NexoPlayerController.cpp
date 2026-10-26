#include "NexoPlayerController.h"
#include "NexoHUDWidget.h"
#include "NexoGameInstance.h"
#include "NexoPlayerState.h"
#include "NexoCharacter.h"
#include "NexoWorldDirector.h"
#include "NexoRules.h"
#include "Blueprint/UserWidget.h"
#include "Components/InputComponent.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "Kismet/GameplayStatics.h"
#include "Framework/Application/SlateApplication.h"
#include "GameFramework/InputSettings.h"
#include "GameFramework/PlayerInput.h"

void ANexoPlayerController::BeginPlay()
{
    Super::BeginPlay();
    if(!IsLocalController())return;
    UI=CreateWidget<UNexoHUDWidget>(this,UNexoHUDWidget::StaticClass());if(UI)UI->AddToViewport();
    SetInputMode(FInputModeGameOnly());bShowMouseCursor=false;
    if(FSlateApplication::IsInitialized())ActivationHandle=FSlateApplication::Get().OnApplicationActivationStateChanged().AddUObject(this,&ANexoPlayerController::OnApplicationActivation);
    if(const auto* GI=GetCatalog())if(!GI->DataError.IsEmpty())NoticeText=GI->DataError;
    LoadBindings();
}
void ANexoPlayerController::EndPlay(const EEndPlayReason::Type Reason)
{
    if(auto* State=GetNexoState())State->Persist();
    TouchDirection=FVector2D::ZeroVector;
    if(FSlateApplication::IsInitialized())FSlateApplication::Get().OnApplicationActivationStateChanged().Remove(ActivationHandle);
    if(auto* Character=Cast<ANexoCharacter>(GetPawn()))Character->SetSprint(false);
    if(UI)UI->RemoveFromParent();Super::EndPlay(Reason);
}
void ANexoPlayerController::OnApplicationActivation(bool bActive)
{if(!bActive){if(UI)UI->ResetHeldInput();TouchDirection=FVector2D::ZeroVector;JumpReleased();SprintReleased();FlushPressedKeys();}}
void ANexoPlayerController::SetupInputComponent()
{
    Super::SetupInputComponent();
    InputComponent->BindAction(TEXT("Menu"),IE_Pressed,this,&ANexoPlayerController::ToggleMenu);
    InputComponent->BindAction(TEXT("Photo"),IE_Pressed,this,&ANexoPlayerController::TogglePhoto);
    InputComponent->BindAction(TEXT("Interact"),IE_Pressed,this,&ANexoPlayerController::Interact);
    InputComponent->BindAction(TEXT("Cast"),IE_Pressed,this,&ANexoPlayerController::CastSelected);
    InputComponent->BindAction(TEXT("Jump"),IE_Pressed,this,&ANexoPlayerController::JumpPressed);
    InputComponent->BindAction(TEXT("Jump"),IE_Released,this,&ANexoPlayerController::JumpReleased);
    InputComponent->BindAction(TEXT("Sprint"),IE_Pressed,this,&ANexoPlayerController::SprintPressed);
    InputComponent->BindAction(TEXT("Sprint"),IE_Released,this,&ANexoPlayerController::SprintReleased);
    InputComponent->BindAction(TEXT("Dash"),IE_Pressed,this,&ANexoPlayerController::Dash);
    InputComponent->BindAction(TEXT("Shield"),IE_Pressed,this,&ANexoPlayerController::Shield);
    InputComponent->BindAction(TEXT("ClassSkill"),IE_Pressed,this,&ANexoPlayerController::ClassSkill);
}
void ANexoPlayerController::PlayerTick(float Delta)
{
    Super::PlayerTick(Delta);if(!IsLocalController())return;
    if(auto* Character=Cast<ANexoCharacter>(GetPawn()))
    {Character->MoveForward(TouchDirection.X);Character->MoveRight(TouchDirection.Y);}
    if(UI)UI->Refresh();
}
ANexoPlayerState* ANexoPlayerController::GetNexoState() const{return GetPlayerState<ANexoPlayerState>();}
ANexoWorldDirector* ANexoPlayerController::GetDirector() const
{for(TActorIterator<ANexoWorldDirector> It(GetWorld());It;++It)return *It;return nullptr;}
UNexoGameInstance* ANexoPlayerController::GetCatalog() const{return GetGameInstance<UNexoGameInstance>();}
void ANexoPlayerController::ToggleMenu()
{
    bMenuOpen=!bMenuOpen;bPhoto=false;TouchDirection=FVector2D::ZeroVector;SprintReleased();FlushPressedKeys();
    bShowMouseCursor=bMenuOpen;
    if(bMenuOpen){FInputModeGameAndUI Mode;Mode.SetHideCursorDuringCapture(false);SetInputMode(Mode);}
    else SetInputMode(FInputModeGameOnly());
    if(UI)UI->SetMenuVisible(bMenuOpen);
}
void ANexoPlayerController::TogglePhoto()
{
    bPhoto=!bPhoto;bMenuOpen=false;TouchDirection=FVector2D::ZeroVector;SprintReleased();FlushPressedKeys();
    bShowMouseCursor=false;SetInputMode(FInputModeGameOnly());if(UI)UI->SetMenuVisible(false);
}
void ANexoPlayerController::SelectWorld(int32 Index)
{
    const auto* GI=GetCatalog();const auto* PS=GetNexoState();if(!GI||!GI->Worlds.IsValidIndex(Index))return;
    if(GI->Worlds[Index].Id==TEXT("endworld")&&(!PS||!PS->CanEnterEndworld()))
    {NoticeText=TEXT("Endworld: zuerst Hyper Dimension, Quantum Realms und Devil Haze Sky abschließen.");return;}
    if(!HasAuthority()){NoticeText=TEXT("Im Online-Spiel wechselt nur der Host die gemeinsame Welt.");return;}
    if(PS)const_cast<ANexoPlayerState*>(PS)->Persist();
    const FString URL=TEXT("/Game/Nexo/Maps/")+GI->Worlds[Index].Map;
    if(GetNetMode()==NM_Standalone)UGameplayStatics::OpenLevel(this,FName(*URL));
    else GetWorld()->ServerTravel(URL,false);
}
void ANexoPlayerController::SetAppearance(const FString& Avatar,const FString& Palette){ServerAppearance(Avatar,Palette);}
void ANexoPlayerController::ServerAppearance_Implementation(const FString& Avatar,const FString& Palette)
{if(auto* PS=GetNexoState())PS->SetAppearance(Avatar,Palette);}
void ANexoPlayerController::SelectAbility(int32 Index)
{if(const auto* GI=GetCatalog())if(GI->Abilities.IsValidIndex(Index))SelectedAbility=Index;}
void ANexoPlayerController::CastSelected(){if(!bMenuOpen&&!bPhoto)ServerCast(SelectedAbility);}
void ANexoPlayerController::ServerCast_Implementation(int32 Index)
{
    auto* GI=GetCatalog();auto* PS=GetNexoState();auto* Character=Cast<ANexoCharacter>(GetPawn());auto* Director=GetDirector();
    if(!GI||!PS||!Character||!Director||Character->Health<=0||!GI->Abilities.IsValidIndex(Index))return;
    if(PS->ReadyTimes.Num()!=GI->Abilities.Num())PS->ReadyTimes.Init(0.,GI->Abilities.Num());
    const auto& Skill=GI->Abilities[Index];const double Now=GetWorld()->GetTimeSeconds();
    if(!NexoRules::CanCast(Now,PS->ReadyTimes[Index])){ClientNotice(TEXT("Die Fähigkeit lädt noch auf."));return;}
    PS->ReadyTimes[Index]=Now+NexoHeroes::AbilityCooldown(PS->GetHero(),Skill.Cooldown,1.);
    if(Skill.Mode==2)Character->ShieldUntil=Now+Skill.Duration;
    if(Skill.Mode==4||Skill.Mode==6)Character->PhaseStep();
    Director->ApplyAreaEffect(Character,Skill);Character->MulticastAbility(Index);PS->ForceNetUpdate();
}
void ANexoPlayerController::ClassSkill(){if(!bMenuOpen&&!bPhoto)ServerClassSkill();}
void ANexoPlayerController::ServerClassSkill_Implementation()
{
    auto* PS=GetNexoState();auto* Character=Cast<ANexoCharacter>(GetPawn());auto* Director=GetDirector();
    const NexoHeroes::HeroClass* Hero=PS ? PS->GetHero() : nullptr;
    if(!PS||!Hero||!Character||!Director||Character->Health<=0)return;
    const double Now=GetWorld()->GetTimeSeconds();
    if(!NexoRules::CanCast(Now,PS->HeroReadyAt)){ClientNotice(FString::Printf(TEXT("%s lädt noch: %d s"),UTF8_TO_TCHAR(Hero->Signature.Name.c_str()),FMath::CeilToInt(PS->HeroReadyAt-Now)));return;}
    PS->HeroReadyAt=Now+NexoHeroes::AbilityCooldown(Hero,Hero->Signature.Cooldown,1.);
    Director->ApplyClassSkill(Character);PS->ForceNetUpdate();
    ClientNotice(FString(UTF8_TO_TCHAR(Hero->Name.c_str()))+TEXT(" · ")+UTF8_TO_TCHAR(Hero->Signature.Name.c_str()));
}
void ANexoPlayerController::SelectHero(const FString& Id){ServerHero(Id);}
void ANexoPlayerController::ServerHero_Implementation(const FString& Id){if(auto* PS=GetNexoState())PS->SetHeroClass(Id);}
void ANexoPlayerController::Interact(){if(!bMenuOpen&&!bPhoto)ServerInteract();}
void ANexoPlayerController::ServerInteract_Implementation()
{
    auto* PS=GetNexoState();auto* D=GetDirector();const auto* C=Cast<ANexoCharacter>(GetPawn());
    const auto* W=D?D->GetWorldInfo():nullptr;if(!PS||!D||!C||!W||C->Health<=0)return;
    if(W->Id==TEXT("endworld")&&!PS->CanEnterEndworld()){ClientNotice(TEXT("Endworld-Kampagne ist noch gesperrt."));return;}
    for(int32 I=0;I<3;++I)
    {
        const double Distance=FVector::Distance(C->GetActorLocation()-FVector(0,0,90),D->GetAnchorLocation(I))/100.;
        if(Distance>2.5)continue;
        if(!D->CanActivateAnchor(I)){ClientNotice(TEXT("Besiege zuerst den Wächter dieses Ankers."));return;}
        ClientNotice(PS->Activate(W->Id,I,Distance)?TEXT("Resonanzanker aktiviert. Item aufgenommen."):TEXT("Diesen Anker hast du bereits aktiviert."));return;
    }
    const double Distance=FVector::Distance(C->GetActorLocation()-FVector(0,0,90),D->GetPortalLocation())/100.;
    if(Distance<=3.)
    {
        if(D->HasLivingBoss()){ClientNotice(TEXT("Der Endworld-Wächter hält das Portal geschlossen."));return;}
        ClientNotice(PS->Claim(W->Id,Distance)?TEXT("Gebiet abgeschlossen! +50 Nexus-Essenz."):TEXT("Aktiviere alle drei Anker. Belohnungen gibt es einmal pro Gebiet."));return;
    }
    ClientNotice(TEXT("E aktiviert nahe Resonanzanker oder das Portal nach drei Ankern."));
}
void ANexoPlayerController::Equip(const FString& Id){ServerEquip(Id);}
void ANexoPlayerController::ServerEquip_Implementation(const FString& Id)
{
    auto* PS=GetNexoState();auto* C=Cast<ANexoCharacter>(GetPawn());
    if(!PS||!C||PS->ItemCount(Id)<1){ClientNotice(TEXT("Dieses Item ist nicht in deinem Inventar."));return;}C->EquipItem(Id);
}
void ANexoPlayerController::UseItem(const FString& Id){ServerUseItem(Id);}
void ANexoPlayerController::ServerUseItem_Implementation(const FString& Id)
{
    auto* PS=GetNexoState();auto* C=Cast<ANexoCharacter>(GetPawn());
    if(!PS||!C||C->Health<=0||C->Health>=PS->GetMaxHealth()||(Id!=TEXT("item-potion")&&Id!=TEXT("item-food")))
    {ClientNotice(TEXT("Nahrung und Tränke heilen bei fehlender Gesundheit."));return;}
    if(PS->ConsumeItem(Id)){C->Health=FMath::Min(PS->GetMaxHealth(),C->Health+40.f);C->ForceNetUpdate();ClientNotice(TEXT("+40 Gesundheit."));}
}
void ANexoPlayerController::Host()
{
    if(GetNetMode()!=NM_Standalone){NoticeText=TEXT("Eine Online-Verbindung ist bereits aktiv.");return;}
    if(auto* PS=GetNexoState())PS->Persist();
    const auto* D=GetDirector();const auto* W=D?D->GetWorldInfo():nullptr;
    UGameplayStatics::OpenLevel(this,FName(*(TEXT("/Game/Nexo/Maps/")+(W?W->Map:TEXT("Auralis")))),true,TEXT("listen"));
}
void ANexoPlayerController::Join(const FString& Address)
{
    FString Clean=Address.TrimStartAndEnd();
    if(Clean.IsEmpty()||Clean.Len()>253||Clean.Contains(TEXT(".."))) {NoticeText=TEXT("Host/IP mit optionalem Port eingeben.");return;}
    for(TCHAR Ch:Clean)if(!FChar::IsAlnum(Ch)&&Ch!=TEXT('.')&&Ch!=TEXT('-')&&Ch!=TEXT(':'))
    {NoticeText=TEXT("Ungültige Host-Adresse. Keine URLs oder Reiseoptionen eingeben.");return;}
    if(auto* PS=GetNexoState())PS->Persist();ClientTravel(Clean,TRAVEL_Absolute);
}
void ANexoPlayerController::SetQuality(int32 Value)
{if(auto* GI=GetCatalog())GI->ApplyQuality(Value);if(auto* D=GetDirector())D->ApplyQuality();}
void ANexoPlayerController::SetReducedMotion(bool Value)
{if(auto* GI=GetCatalog()){GI->bReducedMotion=Value;GI->ApplyQuality(GI->Quality);}if(auto* D=GetDirector())D->ApplyQuality();}
void ANexoPlayerController::SetTouchDirection(FVector2D Value){TouchDirection=Value.SizeSquared()>1.f?Value.GetSafeNormal():Value;}
void ANexoPlayerController::LookDelta(FVector2D Value){if(!bMenuOpen){AddYawInput(Value.X*.12f);AddPitchInput(-Value.Y*.1f);}}
void ANexoPlayerController::JumpPressed(){if(!bMenuOpen&&!bPhoto)if(auto* C=Cast<ANexoCharacter>(GetPawn()))C->Jump();}
void ANexoPlayerController::JumpReleased(){if(auto* C=Cast<ANexoCharacter>(GetPawn()))C->StopJumping();}
void ANexoPlayerController::SprintPressed(){if(!bMenuOpen&&!bPhoto){if(auto* C=Cast<ANexoCharacter>(GetPawn()))C->SetSprint(true);ServerSprint(true);}}
void ANexoPlayerController::SprintReleased(){if(auto* C=Cast<ANexoCharacter>(GetPawn()))C->SetSprint(false);ServerSprint(false);}
void ANexoPlayerController::ServerSprint_Implementation(bool bEnabled){if(auto* C=Cast<ANexoCharacter>(GetPawn()))C->SetSprint(bEnabled);}
void ANexoPlayerController::Dash(){if(!bMenuOpen&&!bPhoto)ServerCast(4);}
void ANexoPlayerController::Shield(){if(!bMenuOpen&&!bPhoto)ServerCast(2);}
void ANexoPlayerController::ClientNotice_Implementation(const FString& Message){NoticeText=Message;}

// ---------------------------------------------------------------- controls

namespace
{
    bool IsKeyboardKey(const FKey& Key){return Key.IsValid() && !Key.IsGamepadKey() && !Key.IsMouseButton() && !Key.IsTouch() && !Key.IsAxis1D() && !Key.IsAxis2D();}
}
void ANexoPlayerController::LoadBindings()
{
    // Saved rebinds live in the user's Input.ini; read the keyboard keys of each rebindable action back.
    const UInputSettings* Settings=UInputSettings::GetInputSettings();if(!Settings)return;
    for(const NexoControls::Action& A:NexoControls::Actions())
    {
        std::vector<std::string> Keys;
        if(A.Scale==0.)
        {
            TArray<FInputActionKeyMapping> Mappings;Settings->GetActionMappingByName(FName(A.Mapping),Mappings);
            for(const FInputActionKeyMapping& M:Mappings)if(IsKeyboardKey(M.Key))Keys.push_back(TCHAR_TO_UTF8(*M.Key.GetFName().ToString()));
        }
        else
        {
            TArray<FInputAxisKeyMapping> Mappings;Settings->GetAxisMappingByName(FName(A.Mapping),Mappings);
            for(const FInputAxisKeyMapping& M:Mappings)if(IsKeyboardKey(M.Key) && M.Scale*A.Scale>0.f)Keys.push_back(TCHAR_TO_UTF8(*M.Key.GetFName().ToString()));
        }
        if(!Keys.empty())Bindings.Keys[A.Id]=Keys;
    }
}
void ANexoPlayerController::ApplyBindings(const TArray<FString>& Actions)
{
    UInputSettings* Settings=UInputSettings::GetInputSettings();if(!Settings)return;
    for(const FString& Id:Actions)
    {
        const NexoControls::Action* A=NexoControls::Find(TCHAR_TO_UTF8(*Id));if(!A)continue;
        const FName Mapping(A->Mapping);
        // Replace only the keyboard keys of this action (or axis direction); gamepad and mouse stay.
        if(A->Scale==0.)
        {
            TArray<FInputActionKeyMapping> Mappings;Settings->GetActionMappingByName(Mapping,Mappings);
            for(const FInputActionKeyMapping& M:Mappings)if(IsKeyboardKey(M.Key))Settings->RemoveActionMapping(M,false);
            for(const std::string& Key:Bindings.KeysOf(A->Id))Settings->AddActionMapping(FInputActionKeyMapping(Mapping,FKey(FName(UTF8_TO_TCHAR(Key.c_str())))),false);
        }
        else
        {
            TArray<FInputAxisKeyMapping> Mappings;Settings->GetAxisMappingByName(Mapping,Mappings);
            for(const FInputAxisKeyMapping& M:Mappings)if(IsKeyboardKey(M.Key) && M.Scale*A->Scale>0.f)Settings->RemoveAxisMapping(M,false);
            for(const std::string& Key:Bindings.KeysOf(A->Id))Settings->AddAxisMapping(FInputAxisKeyMapping(Mapping,FKey(FName(UTF8_TO_TCHAR(Key.c_str()))),float(A->Scale)),false);
        }
    }
    Settings->SaveKeyMappings();Settings->ForceRebuildKeymaps();
    if(PlayerInput)PlayerInput->ForceRebuildingKeyMaps(true);
}
void ANexoPlayerController::BeginCapture(const FString& Action)
{
    if(!NexoControls::Find(TCHAR_TO_UTF8(*Action)))return;
    CaptureAction=Action;NoticeText=TEXT("Neue Taste drücken · Esc bricht ab");
}
void ANexoPlayerController::ResetBindings()
{
    Bindings=NexoControls::Bindings::Defaults();CaptureAction.Reset();
    TArray<FString> All;for(const NexoControls::Action& A:NexoControls::Actions())All.Add(UTF8_TO_TCHAR(A.Id));
    ApplyBindings(All);NoticeText=TEXT("Standardbelegung wiederhergestellt.");
}
FString ANexoPlayerController::Glyph(const FString& Action) const
{
    return UTF8_TO_TCHAR(NexoControls::Glyph(Bindings,InputDevice,TCHAR_TO_UTF8(*Action)).c_str());
}
bool ANexoPlayerController::InputKey(const FInputKeyParams& Params)
{
    // Prompts follow the last device used; the left stick's dead zone does not count as gamepad use.
    if(Params.Event==IE_Pressed || (Params.IsGamepad() && FMath::Abs(Params.Delta.X)>.3))
        InputDevice=Params.IsGamepad() ? NexoControls::Device::Gamepad : (Params.Key.IsTouch() ? NexoControls::Device::Touch : NexoControls::Device::Keyboard);
    if(!CaptureAction.IsEmpty() && Params.Event==IE_Pressed && !Params.IsGamepad())
    {
        const FString Action=CaptureAction;
        if(Params.Key==EKeys::Escape){CaptureAction.Reset();NoticeText=TEXT("Belegung unverändert.");return true;}
        if(!IsKeyboardKey(Params.Key))return Super::InputKey(Params);
        CaptureAction.Reset();
        const std::string Key=TCHAR_TO_UTF8(*Params.Key.GetFName().ToString());
        const std::vector<std::string> Freed=Bindings.Assign(TCHAR_TO_UTF8(*Action),Key);
        TArray<FString> Changed{Action};for(const std::string& F:Freed)Changed.Add(UTF8_TO_TCHAR(F.c_str()));
        ApplyBindings(Changed);
        NoticeText=UTF8_TO_TCHAR(NexoControls::Confirmation(TCHAR_TO_UTF8(*Action),Key,Freed).c_str());
        return true;
    }
    return Super::InputKey(Params);
}
