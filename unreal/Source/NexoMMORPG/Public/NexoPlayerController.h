#pragma once
#include "CoreMinimal.h"
#include "GameFramework/PlayerController.h"
#include "NexoControls.h"
#include "NexoPlayerController.generated.h"
class UNexoHUDWidget;
class UNexoGameInstance;
class ANexoPlayerState;
class ANexoWorldDirector;
UCLASS()
class NEXOMMORPG_API ANexoPlayerController : public APlayerController
{
    GENERATED_BODY()
public:
    virtual void BeginPlay() override;
    virtual void SetupInputComponent() override;
    virtual void PlayerTick(float Delta) override;
    virtual void EndPlay(const EEndPlayReason::Type Reason) override;
    UPROPERTY() TObjectPtr<UNexoHUDWidget> UI;
    FString NoticeText;
    bool bMenuOpen = false, bPhoto = false;
    int32 SelectedAbility = 0;
    ANexoPlayerState* GetNexoState() const;
    ANexoWorldDirector* GetDirector() const;
    UNexoGameInstance* GetCatalog() const;
    void ToggleMenu();
    void TogglePhoto();
    void SelectWorld(int32 Index);
    void SetAppearance(const FString& Avatar, const FString& Palette);
    void SelectAbility(int32 Index);
    void CastSelected();
    void Interact();
    void Equip(const FString& Id);
    void UseItem(const FString& Id);
    void Host();
    void Join(const FString& Address);
    void SetQuality(int32 Value);
    void SetReducedMotion(bool Value);
    void SetTouchDirection(FVector2D Value);
    void LookDelta(FVector2D Value);
    void JumpPressed();
    void JumpReleased();
    void SprintPressed();
    void SprintReleased();
    void Dash();
    void Shield();
    void ClassSkill();
    void SelectHero(const FString& Id);
    UFUNCTION(Client, Reliable) void ClientNotice(const FString& Message);
    virtual bool InputKey(const FInputKeyParams& Params) override;
    // Input comfort (NexoControls.h): rebindable keyboard keys saved to the user's Input.ini, the device in
    // use for prompts (keyboard and mouse, gamepad or touch) and the key capture of the "Tasten" menu.
    NexoControls::Bindings Bindings = NexoControls::Bindings::Defaults();
    NexoControls::Device InputDevice = NexoControls::Device::Keyboard;
    FString CaptureAction;
    void BeginCapture(const FString& Action);
    void ResetBindings();
    FString Glyph(const FString& Action) const;
    void UseTouch() { InputDevice = NexoControls::Device::Touch; }
private:
    void LoadBindings();
    void ApplyBindings(const TArray<FString>& Actions);
    FVector2D TouchDirection = FVector2D::ZeroVector;
    FDelegateHandle ActivationHandle;
    void OnApplicationActivation(bool bActive);
    UFUNCTION(Server,Reliable) void ServerInteract();
    UFUNCTION(Server,Reliable) void ServerCast(int32 Index);
    UFUNCTION(Server,Reliable) void ServerAppearance(const FString& Avatar,const FString& Palette);
    UFUNCTION(Server,Reliable) void ServerEquip(const FString& Id);
    UFUNCTION(Server,Reliable) void ServerUseItem(const FString& Id);
    UFUNCTION(Server,Reliable) void ServerSprint(bool bEnabled);
    UFUNCTION(Server,Reliable) void ServerClassSkill();
    UFUNCTION(Server,Reliable) void ServerHero(const FString& Id);
};
