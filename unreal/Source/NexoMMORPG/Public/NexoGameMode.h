#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "NexoGameMode.generated.h"

UCLASS()
class NEXOMMORPG_API ANexoGameMode : public AGameModeBase
{
    GENERATED_BODY()
public:
    ANexoGameMode();
    virtual void StartPlay() override;
};
