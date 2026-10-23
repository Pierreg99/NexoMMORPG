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
    virtual void InitGame(const FString& MapName,const FString& Options,FString& ErrorMessage) override;
    virtual void StartPlay() override;
    virtual void PostLogin(APlayerController* NewPlayer) override;
    virtual AActor* ChoosePlayerStart_Implementation(AController* Player) override;
private:
    int32 WorldIndex=0;
};
