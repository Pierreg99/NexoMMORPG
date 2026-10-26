#pragma once
#include "CoreMinimal.h"
#include "Blueprint/UserWidget.h"
#include "Components/ComboBoxString.h"
#include "NexoHUDWidget.generated.h"

class ANexoPlayerController;
class UBorder;
class UButton;
class UCanvasPanel;
class UCheckBox;
class UEditableTextBox;
class UGridPanel;
class UPanelWidget;
class UProgressBar;
class UNexoHUDWidget;
class UScrollBox;
class USizeBox;
class UTextBlock;
class UVerticalBox;

/** One row of the "Tasten" menu: clicking it starts the key capture for its action. */
UCLASS()
class NEXOMMORPG_API UNexoKeyRow : public UObject
{
    GENERATED_BODY()
public:
    FString Action;
    TWeakObjectPtr<UNexoHUDWidget> Owner;
    UPROPERTY() TObjectPtr<UButton> Button;
    UFUNCTION() void Clicked();
};

/** Asset-free native UMG HUD. Every interactive control also works through touch. */
UCLASS()
class NEXOMMORPG_API UNexoHUDWidget : public UUserWidget
{
    GENERATED_BODY()
public:
    void Refresh();
    void SetMenuVisible(bool bVisible);
    void ResetHeldInput();
protected:
    virtual TSharedRef<SWidget> RebuildWidget() override;
    virtual void NativeConstruct() override;
    virtual void NativeDestruct() override;
    virtual FReply NativeOnTouchStarted(const FGeometry& Geometry, const FPointerEvent& Event) override;
    virtual FReply NativeOnTouchMoved(const FGeometry& Geometry, const FPointerEvent& Event) override;
    virtual FReply NativeOnTouchEnded(const FGeometry& Geometry, const FPointerEvent& Event) override;
    virtual void NativeOnMouseCaptureLost(const FCaptureLostEvent& Event) override;
private:
    ANexoPlayerController* Controller() const;
    void BuildTree();
    void PopulateOptions();
    void RefreshLayout();
    void UpdateMove();
    void ClearHeldInput();
    UTextBlock* Text(const FString& Value, int32 Size = 14);
    UButton* Button(const FString& Label, UPanelWidget* Parent);
    UButton* PadButton(const FString& Label, UGridPanel* Grid, int32 Row, int32 Column);
    UComboBoxString* Field(UVerticalBox* Parent, const FString& Label);
    void Label(UVerticalBox* Parent, const FString& Value, int32 Size = 14);
    void UpdateItemOptions();
    void BuildKeys(UVerticalBox* Parent);
    void RefreshKeys();
    void RefreshBossBar(float Delta);
    void SetCaption(UButton* Target, const FString& Value);
public:
    void CaptureKey(const FString& Action);
private:

    UPROPERTY() TObjectPtr<UCanvasPanel> Root;
    UPROPERTY() TObjectPtr<UBorder> HUDPanel;
    UPROPERTY() TObjectPtr<UBorder> MenuPanel;
    UPROPERTY() TObjectPtr<UScrollBox> MenuScroll;
    UPROPERTY() TObjectPtr<UGridPanel> MovePad;
    UPROPERTY() TObjectPtr<UGridPanel> ActionPad;
    UPROPERTY() TObjectPtr<UButton> MenuButton;
    UPROPERTY() TObjectPtr<UButton> RestoreButton;
    UPROPERTY() TObjectPtr<UTextBlock> WorldText;
    UPROPERTY() TObjectPtr<UTextBlock> ObjectiveText;
    UPROPERTY() TObjectPtr<UTextBlock> VitalsText;
    UPROPERTY() TObjectPtr<UTextBlock> SkillText;
    UPROPERTY() TObjectPtr<UTextBlock> Notice;
    UPROPERTY() TObjectPtr<UTextBlock> MenuStatus;
    UPROPERTY() TObjectPtr<UComboBoxString> Worlds;
    UPROPERTY() TObjectPtr<UComboBoxString> Avatars;
    UPROPERTY() TObjectPtr<UComboBoxString> Palettes;
    UPROPERTY() TObjectPtr<UComboBoxString> Abilities;
    UPROPERTY() TObjectPtr<UComboBoxString> Quality;
    UPROPERTY() TObjectPtr<UComboBoxString> Heroes;
    UPROPERTY() TObjectPtr<UTextBlock> HeroText;
    UPROPERTY() TObjectPtr<UButton> ClassPad;
    UPROPERTY() TObjectPtr<UComboBoxString> Items;
    UPROPERTY() TObjectPtr<UCheckBox> Motion;
    UPROPERTY() TObjectPtr<UEditableTextBox> Address;
    UPROPERTY() TArray<TObjectPtr<USizeBox>> PadSizes;
    // Device-aware action pad captions and the "Tasten" rows.
    UPROPERTY() TObjectPtr<UButton> InteractPad;
    UPROPERTY() TObjectPtr<UButton> CastPad;
    UPROPERTY() TObjectPtr<UButton> StepPad;
    UPROPERTY() TObjectPtr<UButton> ShieldPad;
    UPROPERTY() TArray<TObjectPtr<UNexoKeyRow>> KeyRows;
    // Boss bar: name, health over a trailing damage ghost, subtitle with the rage tag.
    UPROPERTY() TObjectPtr<UBorder> BossPanel;
    UPROPERTY() TObjectPtr<UTextBlock> BossName;
    UPROPERTY() TObjectPtr<UTextBlock> BossLine;
    UPROPERTY() TObjectPtr<UProgressBar> BossHealth;
    UPROPERTY() TObjectPtr<UProgressBar> BossGhost;
    TWeakObjectPtr<class ANexoEnemy> BossSubject;
    double BossGhostRatio = 1.;
    double LastRefreshTime = 0.;

    TArray<FString> AvatarIds, PaletteIds, ItemIds, HeroIds;
    FString InventorySignature;
    bool bUpdating = false;
    bool bOptionsReady = false;
    bool bForward = false, bBack = false, bLeft = false, bRight = false;
    bool bJumpHeld = false, bSprintHeld = false;
    int32 LookPointer = INDEX_NONE;
    FVector2D LastLookPosition = FVector2D::ZeroVector;
    FVector2D LastLayoutSize = FVector2D::ZeroVector;

    UFUNCTION() void MenuClicked();
    UFUNCTION() void ResetKeysClicked();
    UFUNCTION() void PhotoClicked();
    UFUNCTION() void InteractClicked();
    UFUNCTION() void CastClicked();
    UFUNCTION() void DashClicked();
    UFUNCTION() void ShieldClicked();
    UFUNCTION() void EquipClicked();
    UFUNCTION() void UseClicked();
    UFUNCTION() void HostClicked();
    UFUNCTION() void JoinClicked();
    UFUNCTION() void WorldChanged(FString Value, ESelectInfo::Type Type);
    UFUNCTION() void AvatarChanged(FString Value, ESelectInfo::Type Type);
    UFUNCTION() void PaletteChanged(FString Value, ESelectInfo::Type Type);
    UFUNCTION() void AbilityChanged(FString Value, ESelectInfo::Type Type);
    UFUNCTION() void QualityChanged(FString Value, ESelectInfo::Type Type);
    UFUNCTION() void HeroChanged(FString Value, ESelectInfo::Type Type);
    UFUNCTION() void ClassClicked();
    UFUNCTION() void MotionChanged(bool bChecked);
    UFUNCTION() void ForwardPressed();
    UFUNCTION() void ForwardReleased();
    UFUNCTION() void BackPressed();
    UFUNCTION() void BackReleased();
    UFUNCTION() void LeftPressed();
    UFUNCTION() void LeftReleased();
    UFUNCTION() void RightPressed();
    UFUNCTION() void RightReleased();
    UFUNCTION() void JumpPressed();
    UFUNCTION() void JumpReleased();
    UFUNCTION() void SprintPressed();
    UFUNCTION() void SprintReleased();
};
