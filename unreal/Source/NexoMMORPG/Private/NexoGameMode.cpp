#include "NexoGameMode.h"
#include "NexoCharacter.h"
#include "NexoPlayerController.h"
#include "NexoPlayerState.h"
#include "NexoWorldDirector.h"
#include "NexoGameInstance.h"
#include "NexoRules.h"
#include "GameFramework/PlayerStart.h"
#include "Kismet/GameplayStatics.h"
#include "Engine/Engine.h"
#include "Engine/World.h"
ANexoGameMode::ANexoGameMode()
{
    DefaultPawnClass=ANexoCharacter::StaticClass();PlayerControllerClass=ANexoPlayerController::StaticClass();
    PlayerStateClass=ANexoPlayerState::StaticClass();bUseSeamlessTravel=true;
}
void ANexoGameMode::InitGame(const FString& MapName,const FString& Options,FString& ErrorMessage)
{
    Super::InitGame(MapName,Options,ErrorMessage);
    if(const auto* GI=GetGameInstance<UNexoGameInstance>())
    {
        for(int32 I=0;I<GI->Worlds.Num();++I)if(MapName.EndsWith(GI->Worlds[I].Map)){WorldIndex=I;break;}
        const FString Requested=UGameplayStatics::ParseOption(Options,TEXT("World"));
        if(!Requested.IsEmpty())for(int32 I=0;I<GI->Worlds.Num();++I)if(GI->Worlds[I].Id==Requested){WorldIndex=I;break;}
    }
}
void ANexoGameMode::StartPlay()
{
    const FTransform Identity=FTransform::Identity;
    if(auto* Director=GetWorld()->SpawnActorDeferred<ANexoWorldDirector>(ANexoWorldDirector::StaticClass(),Identity))
    {Director->WorldIndex=WorldIndex;UGameplayStatics::FinishSpawningActor(Director,Identity);}
    Super::StartPlay();
    if(const auto* GI=GetGameInstance<UNexoGameInstance>())
        if(!GI->DataError.IsEmpty()&&GEngine)GEngine->AddOnScreenDebugMessage(-1,30.f,FColor::Red,GI->DataError);
}
void ANexoGameMode::PostLogin(APlayerController* NewPlayer)
{
    Super::PostLogin(NewPlayer);
    if(auto* GI=GetGameInstance<UNexoGameInstance>())GI->RestoreOffline(NewPlayer->GetPlayerState<ANexoPlayerState>());
    if(auto* Character=Cast<ANexoCharacter>(NewPlayer->GetPawn()))Character->ApplyAppearance();
}
AActor* ANexoGameMode::ChoosePlayerStart_Implementation(AController* Player)
{
    const auto* GI=GetGameInstance<UNexoGameInstance>();
    const auto Biome=GI&&GI->Worlds.IsValidIndex(WorldIndex)?static_cast<NexoRules::Biome>(GI->Worlds[WorldIndex].Biome):NexoRules::Biome::Forest;
    // A small safe spawn fan avoids overlapping capsules when multiple clients connect.
    const int32 Index=FMath::Max(0,GetNumPlayers()-1)%8;
    const float X=-600.f, Y=(Index-3.5f)*100.f;
    const FVector Location(X,Y,NexoRules::Height(Biome,X/100.,Y/100.)*100.+110.);
    FActorSpawnParameters Params;Params.SpawnCollisionHandlingOverride=ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
    return GetWorld()->SpawnActor<APlayerStart>(Location,FRotator::ZeroRotator,Params);
}
