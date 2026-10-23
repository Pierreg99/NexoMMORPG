#include "NexoGameMode.h"
#include "GameFramework/Character.h"
#include "Engine/Engine.h"
ANexoGameMode::ANexoGameMode()
{
    DefaultPawnClass = ACharacter::StaticClass();
}
void ANexoGameMode::StartPlay()
{
    Super::StartPlay();
    if (GEngine) GEngine->AddOnScreenDebugMessage(-1, 12.f, FColor::Cyan,
        TEXT("NEXO Unreal: native project loaded. Import source assets before playing."));
}
