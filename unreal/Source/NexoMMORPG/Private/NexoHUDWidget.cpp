#include "NexoHUDWidget.h"
#include "NexoCharacter.h"
#include "NexoGameInstance.h"
#include "NexoPlayerController.h"
#include "NexoPlayerState.h"
#include "NexoRules.h"
#include "NexoWorldDirector.h"
#include "NexoEnemy.h"
#include "NexoControls.h"
#include "Blueprint/WidgetLayoutLibrary.h"
#include "Blueprint/WidgetTree.h"
#include "Components/Border.h"
#include "Components/Button.h"
#include "Components/CanvasPanel.h"
#include "Components/CanvasPanelSlot.h"
#include "Components/CheckBox.h"
#include "Components/EditableTextBox.h"
#include "Components/GridPanel.h"
#include "Components/GridSlot.h"
#include "Components/HorizontalBox.h"
#include "Components/HorizontalBoxSlot.h"
#include "Components/Overlay.h"
#include "Components/OverlaySlot.h"
#include "Components/ProgressBar.h"
#include "Components/ScrollBox.h"
#include "Components/SizeBox.h"
#include "Components/TextBlock.h"
#include "Components/VerticalBox.h"
#include "Components/VerticalBoxSlot.h"
#include "Engine/World.h"
#include "GameFramework/GameStateBase.h"
#include "Input/Reply.h"

namespace
{
    const FLinearColor Ink(.025f,.04f,.06f,.96f);
    const FLinearColor Paper(.9f,.93f,.94f,1.f);
    const FLinearColor Teal(.3f,.88f,.83f,1.f);
    FString ModelLabel(const FString& Id)
    {
        static const TMap<FString,FString> Names = {
            {TEXT("nexus-scout-full-pilot"),TEXT("Nexus Scout · Full")},
            {TEXT("nexus-scout-mini-pilot"),TEXT("Nexus Scout · Mini")},
            {TEXT("nexo-explorer-01"),TEXT("Nexo Explorer")},
            {TEXT("explorer-blocky"),TEXT("Explorer · Blocky")},
            {TEXT("item-helmet"),TEXT("Helm")}, {TEXT("item-chestplate"),TEXT("Brustpanzer")},
            {TEXT("item-gauntlets"),TEXT("Handschuhe")}, {TEXT("item-boots"),TEXT("Stiefel")},
            {TEXT("item-shield"),TEXT("Schild")}, {TEXT("item-potion"),TEXT("Trank")},
            {TEXT("item-food"),TEXT("Nahrung")}, {TEXT("item-scroll"),TEXT("Schriftrolle")},
            {TEXT("item-crystal"),TEXT("Kristall")}, {TEXT("item-amulet"),TEXT("Amulett")},
            {TEXT("item-artifact"),TEXT("Artefakt")}
        };
        if (const FString* Found = Names.Find(Id)) return *Found;
        return Id;
    }
    void SetTextIfChanged(UTextBlock* Block, const FString& Value)
    {
        if (Block && Block->GetText().ToString() != Value) Block->SetText(FText::FromString(Value));
    }
    void Place(UWidget* Widget, FAnchors Anchors, FVector2D Alignment, FVector2D Position, FVector2D Size, int32 Z)
    {
        if (UCanvasPanelSlot* Slot = Cast<UCanvasPanelSlot>(Widget->Slot))
        {
            Slot->SetAnchors(Anchors); Slot->SetAlignment(Alignment);
            Slot->SetPosition(Position); Slot->SetSize(Size); Slot->SetZOrder(Z);
        }
    }
}

ANexoPlayerController* UNexoHUDWidget::Controller() const
{
    return Cast<ANexoPlayerController>(GetOwningPlayer());
}

TSharedRef<SWidget> UNexoHUDWidget::RebuildWidget()
{
    if (!WidgetTree) WidgetTree = NewObject<UWidgetTree>(this, TEXT("NexoWidgetTree"));
    if (!WidgetTree->RootWidget) BuildTree();
    return Super::RebuildWidget();
}

UTextBlock* UNexoHUDWidget::Text(const FString& Value, int32 Size)
{
    UTextBlock* Result = WidgetTree->ConstructWidget<UTextBlock>();
    Result->SetText(FText::FromString(Value)); Result->SetColorAndOpacity(FSlateColor(Paper));
    FSlateFontInfo Font = Result->GetFont(); Font.Size = Size; Result->SetFont(Font);
    Result->SetAutoWrapText(true);
    return Result;
}

void UNexoHUDWidget::Label(UVerticalBox* Parent, const FString& Value, int32 Size)
{
    UTextBlock* Result = Text(Value,Size);
    UVerticalBoxSlot* Slot = Parent->AddChildToVerticalBox(Result);
    Slot->SetPadding(FMargin(0,10,0,5));
}

UButton* UNexoHUDWidget::Button(const FString& Value, UPanelWidget* Parent)
{
    UButton* Result = WidgetTree->ConstructWidget<UButton>();
    Result->SetBackgroundColor(FLinearColor(.08f,.17f,.2f,1.f));
    Result->SetColorAndOpacity(Paper); Result->SetIsFocusable(true);
    UTextBlock* Caption = Text(Value,14); Caption->SetJustification(ETextJustify::Center);
    Result->SetContent(Caption);
    if (Parent && Parent->IsA<UVerticalBox>())
    {
        USizeBox* Target = WidgetTree->ConstructWidget<USizeBox>();
        Target->SetMinDesiredHeight(44.f); Target->SetContent(Result); Parent->AddChild(Target);
    }
    else if (Parent) Parent->AddChild(Result);
    return Result;
}

UButton* UNexoHUDWidget::PadButton(const FString& Value, UGridPanel* Grid, int32 Row, int32 Column)
{
    USizeBox* Size = WidgetTree->ConstructWidget<USizeBox>();
    Size->SetWidthOverride(58); Size->SetHeightOverride(58);
    UButton* Result = Button(Value,nullptr); Size->SetContent(Result);
    UGridSlot* Slot = Grid->AddChildToGrid(Size,Row,Column); Slot->SetPadding(FMargin(3));
    PadSizes.Add(Size);
    return Result;
}

UComboBoxString* UNexoHUDWidget::Field(UVerticalBox* Parent, const FString& Value)
{
    Label(Parent,Value);
    UComboBoxString* Result = WidgetTree->ConstructWidget<UComboBoxString>();
    USizeBox* Target = WidgetTree->ConstructWidget<USizeBox>();
    Target->SetMinDesiredHeight(44.f); Target->SetContent(Result);
    UVerticalBoxSlot* Slot = Parent->AddChildToVerticalBox(Target);
    Slot->SetPadding(FMargin(0,0,0,4));
    return Result;
}

void UNexoHUDWidget::BuildTree()
{
    Root = WidgetTree->ConstructWidget<UCanvasPanel>(); WidgetTree->RootWidget = Root;
    // A transparent background lets unhandled touch events reach this widget for camera dragging.
    UBorder* CameraSurface = WidgetTree->ConstructWidget<UBorder>();
    CameraSurface->SetBrushColor(FLinearColor::Transparent); Root->AddChild(CameraSurface);
    if (UCanvasPanelSlot* Slot = Cast<UCanvasPanelSlot>(CameraSurface->Slot))
    { Slot->SetAnchors(FAnchors(0,0,1,1)); Slot->SetOffsets(FMargin(0)); Slot->SetZOrder(0); }

    HUDPanel = WidgetTree->ConstructWidget<UBorder>(); HUDPanel->SetBrushColor(Ink);
    HUDPanel->SetPadding(FMargin(14)); Root->AddChild(HUDPanel);
    UVerticalBox* HUD = WidgetTree->ConstructWidget<UVerticalBox>(); HUDPanel->SetContent(HUD);
    WorldText = Text(TEXT("NEXO · Welt wird vorbereitet"),20); WorldText->SetColorAndOpacity(FSlateColor(Teal));
    HUD->AddChildToVerticalBox(WorldText);
    ObjectiveText = Text(TEXT(""),14); HUD->AddChildToVerticalBox(ObjectiveText)->SetPadding(FMargin(0,6));
    VitalsText = Text(TEXT(""),13); HUD->AddChildToVerticalBox(VitalsText);
    SkillText = Text(TEXT(""),13); HUD->AddChildToVerticalBox(SkillText);
    Notice = Text(TEXT("WASD · Maus ziehen · E Interaktion · Q Fähigkeit"),12);
    HUD->AddChildToVerticalBox(Notice)->SetPadding(FMargin(0,6,0,0));

    MenuButton = Button(TEXT("Menü · Esc"),Root);
    MenuButton->OnClicked.AddDynamic(this,&UNexoHUDWidget::MenuClicked);
    RestoreButton = Button(TEXT("HUD zeigen"),Root);
    RestoreButton->OnClicked.AddDynamic(this,&UNexoHUDWidget::PhotoClicked);
    RestoreButton->SetVisibility(ESlateVisibility::Collapsed);

    MenuPanel = WidgetTree->ConstructWidget<UBorder>(); MenuPanel->SetBrushColor(Ink);
    MenuPanel->SetPadding(FMargin(16)); Root->AddChild(MenuPanel);
    MenuScroll = WidgetTree->ConstructWidget<UScrollBox>(); MenuPanel->SetContent(MenuScroll);
    UVerticalBox* Fields = WidgetTree->ConstructWidget<UVerticalBox>(); MenuScroll->AddChild(Fields);
    Label(Fields,TEXT("DEINE EXPEDITION"),20);
    Label(Fields,TEXT("Welt, Ausrüstung und Verbindung"),13);
    MenuStatus = Text(TEXT(""),12);
    Fields->AddChildToVerticalBox(MenuStatus)->SetPadding(FMargin(0,4,0,8));
    Worlds = Field(Fields,TEXT("Region"));
    Worlds->SetToolTipText(FText::FromString(TEXT("Endworld öffnet sich nach Hyper Dimension, Quantum Realms und Devil Haze Sky. Online wechselt nur der Host die Welt.")));
    Worlds->OnSelectionChanged.AddDynamic(this,&UNexoHUDWidget::WorldChanged);
    Avatars = Field(Fields,TEXT("Charaktermodell"));
    Avatars->OnSelectionChanged.AddDynamic(this,&UNexoHUDWidget::AvatarChanged);
    Palettes = Field(Fields,TEXT("Farbvariante"));
    Palettes->SetToolTipText(FText::FromString(TEXT("100 Farbvorlagen auf den vorhandenen Modellen; keine 200 separat modellierten Outfits.")));
    Palettes->OnSelectionChanged.AddDynamic(this,&UNexoHUDWidget::PaletteChanged);
    Heroes = Field(Fields,TEXT("Heldenklasse · Werte, Passiv und Klassenfähigkeit"));
    Heroes->OnSelectionChanged.AddDynamic(this,&UNexoHUDWidget::HeroChanged);
    HeroText = Text(TEXT(""),12); HeroText->SetColorAndOpacity(FSlateColor(FLinearColor(.81f,.91f,.95f)));
    Fields->AddChildToVerticalBox(HeroText)->SetPadding(FMargin(0,2,0,6));
    Abilities = Field(Fields,TEXT("Fähigkeit · Q"));
    Abilities->OnSelectionChanged.AddDynamic(this,&UNexoHUDWidget::AbilityChanged);
    Quality = Field(Fields,TEXT("Grafikprofil"));
    Quality->AddOption(TEXT("Performance · Mobil")); Quality->AddOption(TEXT("Ausgewogen")); Quality->AddOption(TEXT("Cinematic · PC"));
    Quality->OnSelectionChanged.AddDynamic(this,&UNexoHUDWidget::QualityChanged);
    Motion = WidgetTree->ConstructWidget<UCheckBox>(); Motion->SetContent(Text(TEXT("Weniger Umgebungsbewegung"),13));
    USizeBox* MotionTarget = WidgetTree->ConstructWidget<USizeBox>();
    MotionTarget->SetMinDesiredHeight(44.f); MotionTarget->SetContent(Motion);
    Fields->AddChildToVerticalBox(MotionTarget)->SetPadding(FMargin(0,6));
    Motion->OnCheckStateChanged.AddDynamic(this,&UNexoHUDWidget::MotionChanged);
    UButton* Photo = Button(TEXT("Fotomodus · H"),Fields);
    Photo->OnClicked.AddDynamic(this,&UNexoHUDWidget::PhotoClicked);

    Items = Field(Fields,TEXT("Inventar · Anzahl im Besitz"));
    UHorizontalBox* InventoryActions = WidgetTree->ConstructWidget<UHorizontalBox>();
    USizeBox* InventoryTarget = WidgetTree->ConstructWidget<USizeBox>(); InventoryTarget->SetMinDesiredHeight(44.f);
    InventoryTarget->SetContent(InventoryActions); Fields->AddChildToVerticalBox(InventoryTarget);
    UButton* Equip = Button(TEXT("Ausrüsten"),InventoryActions);
    UButton* Use = Button(TEXT("Benutzen"),InventoryActions);
    if (UHorizontalBoxSlot* Slot = Cast<UHorizontalBoxSlot>(Equip->Slot)) { Slot->SetSize(FSlateChildSize(ESlateSizeRule::Fill)); Slot->SetPadding(FMargin(0,0,4,0)); }
    if (UHorizontalBoxSlot* Slot = Cast<UHorizontalBoxSlot>(Use->Slot)) Slot->SetSize(FSlateChildSize(ESlateSizeRule::Fill));
    Equip->OnClicked.AddDynamic(this,&UNexoHUDWidget::EquipClicked);
    Use->OnClicked.AddDynamic(this,&UNexoHUDWidget::UseClicked);
    Label(Fields,TEXT("VERBINDUNG"),17);
    Label(Fields,TEXT("LAN / Direkt-IP · Zum Hosten wird diese Welt als Listen-Server geöffnet."),12);
    UButton* HostButton = Button(TEXT("Welt online hosten"),Fields);
    HostButton->OnClicked.AddDynamic(this,&UNexoHUDWidget::HostClicked);
    Address = WidgetTree->ConstructWidget<UEditableTextBox>();
    Address->SetText(FText::FromString(TEXT("127.0.0.1:7777")));
    Address->SetHintText(FText::FromString(TEXT("Serveradresse:Port")));
    USizeBox* AddressTarget = WidgetTree->ConstructWidget<USizeBox>(); AddressTarget->SetMinDesiredHeight(44.f);
    AddressTarget->SetContent(Address); Fields->AddChildToVerticalBox(AddressTarget)->SetPadding(FMargin(0,8));
    UButton* JoinButton = Button(TEXT("Server beitreten"),Fields);
    JoinButton->OnClicked.AddDynamic(this,&UNexoHUDWidget::JoinClicked);
    BuildKeys(Fields);
    MenuPanel->SetVisibility(ESlateVisibility::Collapsed);

    MovePad = WidgetTree->ConstructWidget<UGridPanel>(); Root->AddChild(MovePad);
    UButton* Forward = PadButton(TEXT("Vor"),MovePad,0,1);
    Forward->OnPressed.AddDynamic(this,&UNexoHUDWidget::ForwardPressed); Forward->OnReleased.AddDynamic(this,&UNexoHUDWidget::ForwardReleased);
    UButton* Left = PadButton(TEXT("Links"),MovePad,1,0);
    Left->OnPressed.AddDynamic(this,&UNexoHUDWidget::LeftPressed); Left->OnReleased.AddDynamic(this,&UNexoHUDWidget::LeftReleased);
    UButton* Back = PadButton(TEXT("Zurück"),MovePad,1,1);
    Back->OnPressed.AddDynamic(this,&UNexoHUDWidget::BackPressed); Back->OnReleased.AddDynamic(this,&UNexoHUDWidget::BackReleased);
    UButton* Right = PadButton(TEXT("Rechts"),MovePad,1,2);
    Right->OnPressed.AddDynamic(this,&UNexoHUDWidget::RightPressed); Right->OnReleased.AddDynamic(this,&UNexoHUDWidget::RightReleased);
    UButton* Sprint = PadButton(TEXT("Sprint"),MovePad,2,0);
    Sprint->OnPressed.AddDynamic(this,&UNexoHUDWidget::SprintPressed); Sprint->OnReleased.AddDynamic(this,&UNexoHUDWidget::SprintReleased);

    ActionPad = WidgetTree->ConstructWidget<UGridPanel>(); Root->AddChild(ActionPad);
    UButton* Interact = PadButton(TEXT("E\nAnker"),ActionPad,0,0); InteractPad = Interact;
    Interact->OnClicked.AddDynamic(this,&UNexoHUDWidget::InteractClicked);
    UButton* Cast = PadButton(TEXT("Q\nWirken"),ActionPad,0,1); CastPad = Cast;
    Cast->OnClicked.AddDynamic(this,&UNexoHUDWidget::CastClicked);
    UButton* Step = PadButton(TEXT("1\nSchritt"),ActionPad,1,0); StepPad = Step;
    Step->OnClicked.AddDynamic(this,&UNexoHUDWidget::DashClicked);
    UButton* Shield = PadButton(TEXT("2\nSchild"),ActionPad,1,1); ShieldPad = Shield;
    Shield->OnClicked.AddDynamic(this,&UNexoHUDWidget::ShieldClicked);
    ClassPad = PadButton(TEXT("G\nKlasse"),ActionPad,3,1);
    ClassPad->OnClicked.AddDynamic(this,&UNexoHUDWidget::ClassClicked);
    UButton* PhotoTouch = PadButton(TEXT("Foto"),ActionPad,2,0);
    PhotoTouch->OnClicked.AddDynamic(this,&UNexoHUDWidget::PhotoClicked);
    UButton* Jump = PadButton(TEXT("Sprung"),ActionPad,2,1);
    Jump->OnPressed.AddDynamic(this,&UNexoHUDWidget::JumpPressed); Jump->OnReleased.AddDynamic(this,&UNexoHUDWidget::JumpReleased);

    // Boss bar at the top centre: the name, a 40-segment-style bar over a pale damage ghost, and a subtitle.
    BossPanel = WidgetTree->ConstructWidget<UBorder>(); BossPanel->SetBrushColor(FLinearColor(.01f,.03f,.05f,.72f));
    BossPanel->SetPadding(FMargin(12,6)); Root->AddChild(BossPanel);
    UVerticalBox* Boss = WidgetTree->ConstructWidget<UVerticalBox>(); BossPanel->SetContent(Boss);
    BossName = Text(TEXT(""),18); BossName->SetJustification(ETextJustify::Center); Boss->AddChildToVerticalBox(BossName);
    UOverlay* Bars = WidgetTree->ConstructWidget<UOverlay>();
    USizeBox* BarHeight = WidgetTree->ConstructWidget<USizeBox>(); BarHeight->SetHeightOverride(14.f); BarHeight->SetContent(Bars);
    Boss->AddChildToVerticalBox(BarHeight)->SetPadding(FMargin(0,4));
    BossGhost = WidgetTree->ConstructWidget<UProgressBar>(); BossGhost->SetFillColorAndOpacity(FLinearColor(1.f,.92f,.75f,.55f));
    BossHealth = WidgetTree->ConstructWidget<UProgressBar>(); BossHealth->SetFillColorAndOpacity(FLinearColor(1.f,.1f,.14f,1.f));
    FProgressBarStyle Clear = BossHealth->GetWidgetStyle(); Clear.BackgroundImage.TintColor = FSlateColor(FLinearColor::Transparent);
    BossHealth->SetWidgetStyle(Clear);
    for (UProgressBar* Bar : {BossGhost.Get(), BossHealth.Get()})
        if (UOverlaySlot* Slot = Bars->AddChildToOverlay(Bar)) { Slot->SetHorizontalAlignment(HAlign_Fill); Slot->SetVerticalAlignment(VAlign_Fill); }
    BossLine = Text(TEXT(""),12); BossLine->SetJustification(ETextJustify::Center); Boss->AddChildToVerticalBox(BossLine);
    BossPanel->SetVisibility(ESlateVisibility::Collapsed);
}

void UNexoKeyRow::Clicked() { if (Owner.IsValid()) Owner->CaptureKey(Action); }

void UNexoHUDWidget::BuildKeys(UVerticalBox* Parent)
{
    // The "Tasten" section: one row per rebindable action; click it, then press the new key.
    Label(Parent,TEXT("TASTEN"),17);
    Label(Parent,TEXT("Zeile wählen, dann die neue Taste drücken. Eine doppelt belegte Taste wechselt zur neuen Aktion. Esc bleibt das Menü."),12);
    KeyRows.Reset();
    for (const NexoControls::Action& A : NexoControls::Actions())
    {
        UNexoKeyRow* Row = NewObject<UNexoKeyRow>(this);
        Row->Action = UTF8_TO_TCHAR(A.Id); Row->Owner = this;
        Row->Button = Button(UTF8_TO_TCHAR(A.Name),Parent);
        Row->Button->OnClicked.AddDynamic(Row,&UNexoKeyRow::Clicked);
        KeyRows.Add(Row);
    }
    UButton* Reset = Button(TEXT("Standardbelegung"),Parent);
    Reset->OnClicked.AddDynamic(this,&UNexoHUDWidget::ResetKeysClicked);
}

void UNexoHUDWidget::SetCaption(UButton* Target, const FString& Value)
{
    if (Target) SetTextIfChanged(Cast<UTextBlock>(Target->GetContent()),Value);
}

void UNexoHUDWidget::CaptureKey(const FString& Action)
{
    if (ANexoPlayerController* PC = Controller()) PC->BeginCapture(Action);
    RefreshKeys();
}

void UNexoHUDWidget::RefreshKeys()
{
    ANexoPlayerController* PC = Controller(); if (!PC) return;
    for (UNexoKeyRow* Row : KeyRows)
    {
        if (!Row) continue;
        const NexoControls::Action* A = NexoControls::Find(TCHAR_TO_UTF8(*Row->Action)); if (!A) continue;
        FString Keys;
        for (const std::string& Key : PC->Bindings.KeysOf(A->Id)) Keys += (Keys.IsEmpty() ? TEXT("") : TEXT(" / ")) + FString(UTF8_TO_TCHAR(NexoControls::KeyLabel(Key).c_str()));
        const FString Value = PC->CaptureAction == Row->Action ? TEXT("Taste drücken …") : (Keys.IsEmpty() ? TEXT("–") : Keys);
        SetCaption(Row->Button,FString(UTF8_TO_TCHAR(A->Name)) + TEXT("   ·   ") + Value + TEXT("   ·   ") + UTF8_TO_TCHAR(A->Pad));
    }
    // Action pad captions name the key or button of the device in use (just the action on touch).
    const bool bTouch = PC->InputDevice == NexoControls::Device::Touch;
    const auto Caption = [&](const TCHAR* Action, const TCHAR* Name) { return bTouch ? FString(Name) : PC->Glyph(Action) + TEXT("\n") + Name; };
    SetCaption(InteractPad,Caption(TEXT("interact"),TEXT("Anker")));
    SetCaption(CastPad,Caption(TEXT("cast"),TEXT("Wirken")));
    SetCaption(StepPad,Caption(TEXT("dash"),TEXT("Schritt")));
    SetCaption(ShieldPad,Caption(TEXT("shield"),TEXT("Schild")));
}

void UNexoHUDWidget::RefreshBossBar(float Delta)
{
    ANexoPlayerController* PC = Controller();
    ANexoWorldDirector* Director = PC ? PC->GetDirector() : nullptr;
    const APawn* Pawn = PC ? PC->GetPawn() : nullptr;
    ANexoEnemy* Foe = Director && Pawn && !PC->bPhoto ? Director->EngagedFoe(Pawn->GetActorLocation()) : nullptr;
    if (!Foe) { BossPanel->SetVisibility(ESlateVisibility::Collapsed); BossSubject.Reset(); return; }
    const double Ratio = FMath::Clamp(double(Foe->Health / FMath::Max(1.f,Foe->MaxHealth)),0.,1.);
    if (BossSubject.Get() != Foe) { BossSubject = Foe; BossGhostRatio = Ratio; }
    BossGhostRatio = NexoControls::Ghost(BossGhostRatio,Ratio,Delta);
    const bool bRage = Foe->bBoss && Ratio < .5;
    const FNexoWorldInfo* World = Director->GetWorldInfo();
    SetTextIfChanged(BossName,Foe->bBoss ? TEXT("Nexus-Wächter") : TEXT("Ankerwächter"));
    SetTextIfChanged(BossLine,(World ? World->Name : FString()) + (Foe->bBoss ? (bRage ? TEXT("  ·  ZORN · Visier glüht") : TEXT("  ·  Zorn unter 50 %")) : TEXT("  ·  Anker-Hüter")));
    BossLine->SetColorAndOpacity(FSlateColor(bRage ? FLinearColor(1.f,.6f,.65f) : FLinearColor(.6f,.68f,.72f)));
    BossHealth->SetPercent(float(Ratio)); BossGhost->SetPercent(float(BossGhostRatio));
    BossHealth->SetFillColorAndOpacity(bRage ? FLinearColor(1.f,.02f,.06f) : (World && !Foe->bBoss ? World->Accent : FLinearColor(1.f,.1f,.14f)));
    BossPanel->SetVisibility(ESlateVisibility::HitTestInvisible);
}

void UNexoHUDWidget::ResetKeysClicked() { if (ANexoPlayerController* PC = Controller()) PC->ResetBindings(); RefreshKeys(); }

void UNexoHUDWidget::NativeConstruct()
{
    Super::NativeConstruct();
    PopulateOptions(); Refresh();
}

void UNexoHUDWidget::NativeDestruct()
{
    ClearHeldInput(); LookPointer = INDEX_NONE;
    Super::NativeDestruct();
}

void UNexoHUDWidget::PopulateOptions()
{
    ANexoPlayerController* PC = Controller(); UNexoGameInstance* Catalog = PC ? PC->GetCatalog() : nullptr;
    if (!Catalog || bOptionsReady || !Worlds) return;
    TGuardValue<bool> Guard(bUpdating,true);
    Worlds->ClearOptions(); Avatars->ClearOptions(); Palettes->ClearOptions(); Abilities->ClearOptions();
    AvatarIds.Reset(); PaletteIds.Reset(); ItemIds.Reset();
    for (const FNexoWorldInfo& World : Catalog->Worlds) Worlds->AddOption(World.Name);
    for (const FNexoModelInfo& Model : Catalog->Models)
    {
        if (Model.Category == TEXT("avatar")) { AvatarIds.Add(Model.Id); Avatars->AddOption(ModelLabel(Model.Id)); }
        if (Model.Category == TEXT("item")) ItemIds.Add(Model.Id);
    }
    PaletteIds.Add(TEXT("")); Palettes->AddOption(TEXT("Originalfarben"));
    for (const FNexoSkinInfo& Skin : Catalog->Skins) { PaletteIds.Add(Skin.Id); Palettes->AddOption(Skin.Name); }
    for (const FNexoAbilityInfo& Ability : Catalog->Abilities) Abilities->AddOption(Ability.Name);
    Heroes->ClearOptions(); HeroIds.Reset();
    for (const NexoHeroes::HeroClass& Hero : Catalog->Heroes)
    {
        HeroIds.Add(UTF8_TO_TCHAR(Hero.Id.c_str()));
        Heroes->AddOption(FString(UTF8_TO_TCHAR(Hero.Name.c_str())) + (Hero.New ? TEXT(" · NEU") : TEXT("")));
    }
    bOptionsReady = true; InventorySignature.Reset(); UpdateItemOptions();
}

void UNexoHUDWidget::RefreshLayout()
{
    FVector2D Size = GetCachedGeometry().GetLocalSize();
    if (Size.X < 1 || Size.Y < 1)
    {
        const float Scale = FMath::Max(.1f,UWidgetLayoutLibrary::GetViewportScale(this));
        Size = UWidgetLayoutLibrary::GetViewportSize(this) / Scale;
    }
    if (Size.Equals(LastLayoutSize,1.f) || Size.X < 1 || !HUDPanel) return;
    LastLayoutSize = Size;
    const bool bCompact = Size.X < 760.f || Size.Y < 500.f;
    const float ButtonSize = bCompact ? 42.f : 58.f;
    ObjectiveText->SetVisibility(Size.Y<430.f ? ESlateVisibility::Collapsed : ESlateVisibility::Visible);
    SkillText->SetVisibility(Size.Y<360.f ? ESlateVisibility::Collapsed : ESlateVisibility::Visible);
    for (USizeBox* Box : PadSizes) { Box->SetWidthOverride(ButtonSize); Box->SetHeightOverride(ButtonSize); }
    const float PadHeight = 3.f * (ButtonSize + 6.f);
    const float HUDWidth = FMath::Max(160.f,FMath::Min(420.f,Size.X - 140.f));
    Place(HUDPanel,FAnchors(0,0),FVector2D(0,0),FVector2D(16,16),FVector2D(HUDWidth,0),2);
    if (UCanvasPanelSlot* Slot = Cast<UCanvasPanelSlot>(HUDPanel->Slot)) Slot->SetAutoSize(true);
    // Auto-size controls use a wrapping width instead of a fixed text line length.
    WorldText->SetWrapTextAt(HUDWidth - 28.f); ObjectiveText->SetWrapTextAt(HUDWidth - 28.f);
    VitalsText->SetWrapTextAt(HUDWidth - 28.f); SkillText->SetWrapTextAt(HUDWidth - 28.f); Notice->SetWrapTextAt(HUDWidth - 28.f);
    Place(MenuButton,FAnchors(1,0),FVector2D(1,0),FVector2D(-16,16),FVector2D(108,44),5);
    Place(RestoreButton,FAnchors(1,0),FVector2D(1,0),FVector2D(-16,16),FVector2D(108,44),6);
    Place(MovePad,FAnchors(0,1),FVector2D(0,1),FVector2D(12,-12),FVector2D(3*(ButtonSize+6),PadHeight),3);
    Place(ActionPad,FAnchors(1,1),FVector2D(1,1),FVector2D(-12,-12),FVector2D(2*(ButtonSize+6),PadHeight+ButtonSize+6),3);
    const float BossWidth = FMath::Clamp(Size.X - HUDWidth - 180.f,220.f,560.f);
    Place(BossPanel,FAnchors(.5f,0),FVector2D(.5f,0),FVector2D(bCompact ? 0.f : (HUDWidth + 16.f - 124.f) * .5f,16),FVector2D(BossWidth,0),4);
    if (UCanvasPanelSlot* Slot = Cast<UCanvasPanelSlot>(BossPanel->Slot)) { Slot->SetAutoSize(false); Slot->SetSize(FVector2D(BossWidth,72)); }
    const float MenuWidth = FMath::Min(440.f,Size.X-32.f);
    Place(MenuPanel,FAnchors(1,0),FVector2D(1,0),FVector2D(-16,70),FVector2D(MenuWidth,FMath::Max(140.f,Size.Y-86.f)),8);
}

void UNexoHUDWidget::UpdateItemOptions()
{
    ANexoPlayerController* PC = Controller(); ANexoPlayerState* State = PC ? PC->GetNexoState() : nullptr;
    FString Signature;
    for (const FString& Id : ItemIds) Signature += Id + TEXT(":") + FString::FromInt(State ? State->ItemCount(Id) : 0) + TEXT(";");
    if (Signature == InventorySignature || !Items) return;
    InventorySignature = Signature;
    TGuardValue<bool> Guard(bUpdating,true);
    const int32 Keep = FMath::Max(0,Items->GetSelectedIndex()); Items->ClearOptions();
    for (const FString& Id : ItemIds) Items->AddOption(FString::Printf(TEXT("%s · %d"),*ModelLabel(Id),State ? State->ItemCount(Id) : 0));
    if (ItemIds.Num()) Items->SetSelectedIndex(FMath::Min(Keep,ItemIds.Num()-1));
}

void UNexoHUDWidget::Refresh()
{
    PopulateOptions(); RefreshLayout();
    ANexoPlayerController* PC = Controller(); if (!PC || !WorldText) return;
    UNexoGameInstance* Catalog = PC->GetCatalog();
    ANexoWorldDirector* Director = PC->GetDirector();
    const FNexoWorldInfo* World = Director ? Director->GetWorldInfo() : nullptr;
    ANexoPlayerState* State = PC->GetNexoState();
    ANexoCharacter* Character = Cast<ANexoCharacter>(PC->GetPawn());
    SetTextIfChanged(WorldText,World ? World->Name : TEXT("NEXO · Welt wird vorbereitet"));
    if (World && State)
    {
        const FNexoProgress P = State->GetProgress(World->Id);
        const int32 Count = ((P.Anchors&1)!=0)+((P.Anchors&2)!=0)+((P.Anchors&4)!=0);
        FString Objective = World->Objective + TEXT("\n");
        if (P.bClaimed) Objective += TEXT("Abgeschlossen · Belohnung erhalten");
        else if (Count == 3) Objective += (World->Id==TEXT("endworld") && Director->HasLivingBoss()) ? FString(TEXT("Besiege den Nexus-Wächter.")) : FString(TEXT("Kehre zum Portal zurück · ")) + PC->Glyph(TEXT("interact"));
        else Objective += FString::Printf(TEXT("Anker %d / 3 · Wächter besiegen, dann %s"),Count,*PC->Glyph(TEXT("interact")));
        SetTextIfChanged(ObjectiveText,Objective);
        const int32 Level=State->GetLevel();
        const FString Experience=Level>=NexoRules::MaxLevel ? FString(TEXT("max.")) : FString::Printf(TEXT("%d / %d EP"),State->Experience,NexoRules::XpForLevel(Level+1));
        SetTextIfChanged(VitalsText,FString::Printf(TEXT("Stufe %d · %s\nLeben %d / %d · Essenz %d · Anker %d/3"),Level,*Experience,Character ? FMath::RoundToInt(Character->Health) : 0,FMath::RoundToInt(State->GetMaxHealth()),State->Essence,Count));
    }
    if (Catalog && Catalog->Abilities.IsValidIndex(PC->SelectedAbility))
    {
        const FNexoAbilityInfo& Ability = Catalog->Abilities[PC->SelectedAbility];
        const AGameStateBase* GameState = GetWorld() ? GetWorld()->GetGameState() : nullptr;
        const double Now = GameState ? GameState->GetServerWorldTimeSeconds() : 0.;
        const double Remaining = State && State->ReadyTimes.IsValidIndex(PC->SelectedAbility) ? FMath::Max(0.,State->ReadyTimes[PC->SelectedAbility]-Now) : 0.;
        const FString Cooldown = Remaining > 0 ? FString::Printf(TEXT("%.1f s"),Remaining) : TEXT("bereit");
        FString Line = Ability.Name + TEXT(" · ") + Cooldown + TEXT(" · ") + PC->Glyph(TEXT("cast"));
        if (const NexoHeroes::HeroClass* Hero = State ? State->GetHero() : nullptr)
        {
            const double Wait = FMath::Max(0.,State->HeroReadyAt-Now);
            Line += TEXT("\n") + FString(UTF8_TO_TCHAR(Hero->Signature.Name.c_str())) + TEXT(" · ") + (Wait > 0 ? FString::Printf(TEXT("%.0f s"),FMath::CeilToDouble(Wait)) : FString(TEXT("bereit"))) + TEXT(" · ") + PC->Glyph(TEXT("classskill"));
            SetCaption(ClassPad,Wait > 0 ? FString::Printf(TEXT("%d s\nKlasse"),FMath::CeilToInt(Wait)) : (PC->InputDevice == NexoControls::Device::Touch ? FString(TEXT("Klasse")) : PC->Glyph(TEXT("classskill")) + TEXT("\nKlasse")));
        }
        SetTextIfChanged(SkillText,Line);
    }
    FString Message = PC->NoticeText;
    if (Catalog && !Catalog->DataError.IsEmpty()) Message = Catalog->DataError;
    else if (Director && Director->bAssetsMissing) Message = TEXT("3D-Assets fehlen: Unreal-Import ausführen. ") + Message;
    SetTextIfChanged(MenuStatus,ObjectiveText->GetText().ToString()+TEXT("\n")+Message);
    if (LastLayoutSize.Y<430.f && Message.Len()>50) Message=Message.Left(47)+TEXT("…");
    SetTextIfChanged(Notice,Message);
    {
        TGuardValue<bool> Guard(bUpdating,true);
        if (Director && Worlds->GetSelectedIndex()!=Director->WorldIndex) Worlds->SetSelectedIndex(Director->WorldIndex);
        if (State)
        {
            const int32 Avatar = AvatarIds.IndexOfByKey(State->AvatarId), Palette = PaletteIds.IndexOfByKey(State->PaletteId);
            if (Avatar != INDEX_NONE && Avatars->GetSelectedIndex()!=Avatar) Avatars->SetSelectedIndex(Avatar);
            if (Palette != INDEX_NONE && Palettes->GetSelectedIndex()!=Palette) Palettes->SetSelectedIndex(Palette);
        }
        if (Abilities->GetSelectedIndex()!=PC->SelectedAbility) Abilities->SetSelectedIndex(PC->SelectedAbility);
        if (State && Catalog)
        {
            const int32 Hero = HeroIds.IndexOfByKey(State->HeroClass);
            if (Hero != INDEX_NONE && Heroes->GetSelectedIndex()!=Hero) Heroes->SetSelectedIndex(Hero);
            if (const NexoHeroes::HeroClass* C = State->GetHero())
            {
                const NexoHeroes::Stats& S = C->Stat;
                FString Stats;
                const auto Add = [&Stats](const TCHAR* Label, double Value, double Neutral, bool bPercentOfOne)
                {
                    if (FMath::Abs(Value-Neutral) < .001) return;
                    const int32 Percent = FMath::RoundToInt((bPercentOfOne ? Value-1. : Value)*100.);
                    Stats += (Stats.IsEmpty() ? TEXT("") : TEXT(" · ")) + FString::Printf(TEXT("%s %+d %%"),Label,Percent);
                };
                Add(TEXT("Leben"),S.Health,1,true); Add(TEXT("Schaden"),S.Damage,1,true); Add(TEXT("Fähigkeiten"),S.Ability,1,true);
                Add(TEXT("Tempo"),S.Speed,1,true); Add(TEXT("Abklingzeit"),S.Cooldown,1,true); Add(TEXT("Rüstung"),S.Armor,0,false);
                SetTextIfChanged(HeroText,FString::Printf(TEXT("%s\n%s\nPassiv · %s: %s\nKlassenfähigkeit · %s: %s · %d s"),UTF8_TO_TCHAR(C->Summary.c_str()),*Stats,
                    UTF8_TO_TCHAR(C->Trait.Name.c_str()),UTF8_TO_TCHAR(C->Trait.Text.c_str()),UTF8_TO_TCHAR(C->Signature.Name.c_str()),UTF8_TO_TCHAR(C->Signature.Text.c_str()),FMath::RoundToInt(C->Signature.Cooldown)));
            }
        }
        if (Catalog)
        {
            if (Quality->GetSelectedIndex()!=Catalog->Quality) Quality->SetSelectedIndex(Catalog->Quality);
            if (Motion->IsChecked()!=Catalog->bReducedMotion) Motion->SetIsChecked(Catalog->bReducedMotion);
        }
    }
    UpdateItemOptions();
    RefreshKeys();
    const double Now = GetWorld() ? GetWorld()->GetRealTimeSeconds() : 0.;
    RefreshBossBar(float(FMath::Clamp(Now - LastRefreshTime,0.,.25))); LastRefreshTime = Now;
    const ESlateVisibility Regular = PC->bPhoto ? ESlateVisibility::Collapsed : ESlateVisibility::Visible;
    HUDPanel->SetVisibility(Regular); MenuButton->SetVisibility(Regular);
    MovePad->SetVisibility(PC->bPhoto || PC->bMenuOpen ? ESlateVisibility::Collapsed : ESlateVisibility::Visible);
    ActionPad->SetVisibility(PC->bPhoto || PC->bMenuOpen ? ESlateVisibility::Collapsed : ESlateVisibility::Visible);
    RestoreButton->SetVisibility(PC->bPhoto ? ESlateVisibility::Visible : ESlateVisibility::Collapsed);
    MenuPanel->SetVisibility(PC->bMenuOpen && !PC->bPhoto ? ESlateVisibility::Visible : ESlateVisibility::Collapsed);
}

void UNexoHUDWidget::SetMenuVisible(bool bVisible)
{
    ClearHeldInput(); LookPointer = INDEX_NONE;
    if (MenuPanel) MenuPanel->SetVisibility(bVisible ? ESlateVisibility::Visible : ESlateVisibility::Collapsed);
    if (bVisible && Worlds) Worlds->SetUserFocus(GetOwningPlayer());
    Refresh();
}

void UNexoHUDWidget::ResetHeldInput()
{
    ClearHeldInput(); LookPointer = INDEX_NONE;
}

void UNexoHUDWidget::UpdateMove()
{
    if (ANexoPlayerController* PC = Controller()) PC->SetTouchDirection(FVector2D(float(bForward)-float(bBack),float(bRight)-float(bLeft)));
}
void UNexoHUDWidget::ClearHeldInput()
{
    bForward = bBack = bLeft = bRight = false;
    if (ANexoPlayerController* PC = Controller())
    {
        PC->SetTouchDirection(FVector2D::ZeroVector);
        if (bJumpHeld) PC->JumpReleased();
        if (bSprintHeld) PC->SprintReleased();
    }
    bJumpHeld = bSprintHeld = false;
}

FReply UNexoHUDWidget::NativeOnTouchStarted(const FGeometry& Geometry, const FPointerEvent& Event)
{
    if (ANexoPlayerController* PC = Controller()) PC->UseTouch();
    const ANexoPlayerController* PC = Controller();
    if (PC && !PC->bMenuOpen && LookPointer == INDEX_NONE)
    {
        LookPointer = Event.GetPointerIndex(); LastLookPosition = Geometry.AbsoluteToLocal(Event.GetScreenSpacePosition());
        return FReply::Handled().CaptureMouse(TakeWidget());
    }
    return Super::NativeOnTouchStarted(Geometry,Event);
}
FReply UNexoHUDWidget::NativeOnTouchMoved(const FGeometry& Geometry, const FPointerEvent& Event)
{
    if (Event.GetPointerIndex()==LookPointer)
    {
        const FVector2D Position = Geometry.AbsoluteToLocal(Event.GetScreenSpacePosition());
        if (ANexoPlayerController* PC = Controller()) PC->LookDelta(Position-LastLookPosition);
        LastLookPosition = Position; return FReply::Handled();
    }
    return Super::NativeOnTouchMoved(Geometry,Event);
}
FReply UNexoHUDWidget::NativeOnTouchEnded(const FGeometry& Geometry, const FPointerEvent& Event)
{
    if (Event.GetPointerIndex()==LookPointer) { LookPointer = INDEX_NONE; return FReply::Handled().ReleaseMouseCapture(); }
    return Super::NativeOnTouchEnded(Geometry,Event);
}
void UNexoHUDWidget::NativeOnMouseCaptureLost(const FCaptureLostEvent& Event)
{
    LookPointer = INDEX_NONE; Super::NativeOnMouseCaptureLost(Event);
}

void UNexoHUDWidget::MenuClicked() { if (ANexoPlayerController* PC=Controller()) PC->ToggleMenu(); }
void UNexoHUDWidget::PhotoClicked() { ClearHeldInput(); if (ANexoPlayerController* PC=Controller()) PC->TogglePhoto(); }
void UNexoHUDWidget::InteractClicked() { if (ANexoPlayerController* PC=Controller()) PC->Interact(); }
void UNexoHUDWidget::CastClicked() { if (ANexoPlayerController* PC=Controller()) PC->CastSelected(); }
void UNexoHUDWidget::DashClicked() { if (ANexoPlayerController* PC=Controller()) PC->Dash(); }
void UNexoHUDWidget::ShieldClicked() { if (ANexoPlayerController* PC=Controller()) PC->Shield(); }
void UNexoHUDWidget::EquipClicked() { const int32 I=Items->GetSelectedIndex(); if (ItemIds.IsValidIndex(I)) if (ANexoPlayerController* PC=Controller()) PC->Equip(ItemIds[I]); }
void UNexoHUDWidget::UseClicked() { const int32 I=Items->GetSelectedIndex(); if (ItemIds.IsValidIndex(I)) if (ANexoPlayerController* PC=Controller()) PC->UseItem(ItemIds[I]); }
void UNexoHUDWidget::HostClicked() { ClearHeldInput(); if (ANexoPlayerController* PC=Controller()) PC->Host(); }
void UNexoHUDWidget::JoinClicked() { ClearHeldInput(); if (ANexoPlayerController* PC=Controller()) PC->Join(Address->GetText().ToString()); }
void UNexoHUDWidget::WorldChanged(FString Value,ESelectInfo::Type Type) { if (!bUpdating) if (ANexoPlayerController* PC=Controller()) PC->SelectWorld(Worlds->GetSelectedIndex()); }
void UNexoHUDWidget::AvatarChanged(FString Value,ESelectInfo::Type Type)
{
    if (bUpdating) return; const int32 A=Avatars->GetSelectedIndex(),P=Palettes->GetSelectedIndex();
    if (AvatarIds.IsValidIndex(A)&&PaletteIds.IsValidIndex(P)) if (ANexoPlayerController* PC=Controller()) PC->SetAppearance(AvatarIds[A],PaletteIds[P]);
}
void UNexoHUDWidget::PaletteChanged(FString Value,ESelectInfo::Type Type) { AvatarChanged(Value,Type); }
void UNexoHUDWidget::AbilityChanged(FString Value,ESelectInfo::Type Type) { if (!bUpdating) if (ANexoPlayerController* PC=Controller()) PC->SelectAbility(Abilities->GetSelectedIndex()); }
void UNexoHUDWidget::QualityChanged(FString Value,ESelectInfo::Type Type) { if (!bUpdating) if (ANexoPlayerController* PC=Controller()) PC->SetQuality(Quality->GetSelectedIndex()); }
void UNexoHUDWidget::HeroChanged(FString Value,ESelectInfo::Type Type) { const int32 I=Heroes->GetSelectedIndex(); if (!bUpdating && HeroIds.IsValidIndex(I)) if (ANexoPlayerController* PC=Controller()) PC->SelectHero(HeroIds[I]); }
void UNexoHUDWidget::ClassClicked() { if (ANexoPlayerController* PC=Controller()) PC->ClassSkill(); }
void UNexoHUDWidget::MotionChanged(bool bChecked) { if (!bUpdating) if (ANexoPlayerController* PC=Controller()) PC->SetReducedMotion(bChecked); }
void UNexoHUDWidget::ForwardPressed() { bForward=true;UpdateMove(); }
void UNexoHUDWidget::ForwardReleased() { bForward=false;UpdateMove(); }
void UNexoHUDWidget::BackPressed() { bBack=true;UpdateMove(); }
void UNexoHUDWidget::BackReleased() { bBack=false;UpdateMove(); }
void UNexoHUDWidget::LeftPressed() { bLeft=true;UpdateMove(); }
void UNexoHUDWidget::LeftReleased() { bLeft=false;UpdateMove(); }
void UNexoHUDWidget::RightPressed() { bRight=true;UpdateMove(); }
void UNexoHUDWidget::RightReleased() { bRight=false;UpdateMove(); }
void UNexoHUDWidget::JumpPressed() { bJumpHeld=true; if (ANexoPlayerController* PC=Controller()) PC->JumpPressed(); }
void UNexoHUDWidget::JumpReleased() { bJumpHeld=false; if (ANexoPlayerController* PC=Controller()) PC->JumpReleased(); }
void UNexoHUDWidget::SprintPressed() { bSprintHeld=true; if (ANexoPlayerController* PC=Controller()) PC->SprintPressed(); }
void UNexoHUDWidget::SprintReleased() { bSprintHeld=false; if (ANexoPlayerController* PC=Controller()) PC->SprintReleased(); }
