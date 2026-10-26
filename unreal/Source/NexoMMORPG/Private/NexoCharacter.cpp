#include "NexoCharacter.h"
#include "NexoGameInstance.h"
#include "NexoPlayerState.h"
#include "NexoPlayerController.h"
#include "NexoWorldDirector.h"
#include "NexoRules.h"
#include "Camera/CameraComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/InputComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "Animation/AnimSequence.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "EngineUtils.h"
#include "Net/UnrealNetwork.h"
#include "Engine/StaticMesh.h"
#include "Engine/SkeletalMesh.h"
#include "Engine/World.h"
#include "GameFramework/GameModeBase.h"
#include "TimerManager.h"
ANexoCharacter::ANexoCharacter()
{
    PrimaryActorTick.bCanEverTick=true;bReplicates=true;bUseControllerRotationYaw=false;
    GetCapsuleComponent()->InitCapsuleSize(36.f,90.f);
    GetCharacterMovement()->bOrientRotationToMovement=true;GetCharacterMovement()->MaxWalkSpeed=420.f;
    GetCharacterMovement()->JumpZVelocity=520.f;GetCharacterMovement()->AirControl=.25f;
    GetCharacterMovement()->SetWalkableFloorAngle(45.f);
    GetMesh()->SetRelativeLocation(FVector(0,0,-90.f));
    CameraBoom=CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));CameraBoom->SetupAttachment(RootComponent);
    CameraBoom->TargetArmLength=480.f;CameraBoom->bUsePawnControlRotation=true;CameraBoom->SetRelativeLocation(FVector(0,0,65.f));
    FollowCamera=CreateDefaultSubobject<UCameraComponent>(TEXT("FollowCamera"));FollowCamera->SetupAttachment(CameraBoom);
    FollowCamera->bUsePawnControlRotation=false;
    Equipment=CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Equipment"));Equipment->SetupAttachment(GetMesh());
    Equipment->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    AnimatedEquipment=CreateDefaultSubobject<USkeletalMeshComponent>(TEXT("AnimatedEquipment"));AnimatedEquipment->SetupAttachment(GetMesh());
    AnimatedEquipment->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    FallbackVisual=CreateDefaultSubobject<UStaticMeshComponent>(TEXT("MissingAssetProxy"));FallbackVisual->SetupAttachment(RootComponent);
    FallbackVisual->SetCollisionEnabled(ECollisionEnabled::NoCollision);FallbackVisual->SetRelativeScale3D(FVector(.65,.65,1.6));
    if(auto* Sphere=LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Sphere.Sphere")))FallbackVisual->SetStaticMesh(Sphere);
}
void ANexoCharacter::BeginPlay(){Super::BeginPlay();ApplyAppearance();}
void ANexoCharacter::PossessedBy(AController* NewController)
{
    Super::PossessedBy(NewController);ApplyAppearance();
    // A (re)spawned pawn starts with the maximum health of its owner's current level.
    if(const auto* PS=GetPlayerState<ANexoPlayerState>())Health=PS->GetMaxHealth();
}
void ANexoCharacter::OnRep_PlayerState(){Super::OnRep_PlayerState();ApplyAppearance();}
void ANexoCharacter::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
    Super::GetLifetimeReplicatedProps(OutLifetimeProps);DOREPLIFETIME(ANexoCharacter,Health);
    DOREPLIFETIME(ANexoCharacter,ShieldUntil);DOREPLIFETIME(ANexoCharacter,HasteUntil);DOREPLIFETIME(ANexoCharacter,EquippedId);DOREPLIFETIME(ANexoCharacter,bSprinting);
}
void ANexoCharacter::ApplyAppearance()
{
    const auto* GI=GetGameInstance<UNexoGameInstance>();const auto* PS=GetPlayerState<ANexoPlayerState>();
    const auto* Model=GI?GI->Model(PS?PS->AvatarId:TEXT("nexus-scout-full-pilot")):nullptr;
    auto* Mesh=Model?LoadObject<USkeletalMesh>(nullptr,*Model->ObjectPath()):nullptr;
    FallbackVisual->SetVisibility(Mesh==nullptr);
    if(!Mesh){if(auto* PC=Cast<ANexoPlayerController>(Controller))PC->ClientNotice(TEXT("Charakter-Assets fehlen: Unreal-Import ausführen."));return;}
    GetMesh()->SetSkeletalMesh(Mesh);GetMesh()->EmptyOverrideMaterials();CurrentClip.Empty();
    const auto* Skin=PS?GI->Skins.FindByPredicate([&](const FNexoSkinInfo& S){return S.Id==PS->PaletteId;}):nullptr;
    if(Skin)
    {
        const auto Names=GetMesh()->GetMaterialSlotNames();
        for(int32 I=0;I<GetMesh()->GetNumMaterials();++I)
        {
            auto* Dynamic=GetMesh()->CreateAndSetMaterialInstanceDynamic(I);if(!Dynamic)continue;
            const FString Slot=Names.IsValidIndex(I)?Names[I].ToString().ToLower():FString();
            FLinearColor Color=Skin->Primary;
            if(Slot.Contains(TEXT("fabric"))||Slot.Contains(TEXT("cloth"))||Slot.Contains(TEXT("mantle"))||Slot.Contains(TEXT("secondary")))Color=Skin->Secondary;
            else if(Slot.Contains(TEXT("trim"))||Slot.Contains(TEXT("gold")))Color=Skin->Trim;
            else if(Slot.Contains(TEXT("skin"))||Slot.Contains(TEXT("leather"))||Slot.Contains(TEXT("boot")))continue;
            Dynamic->SetVectorParameterValue(TEXT("BaseColor"),Color);
            if(Slot.Contains(TEXT("glow"))||Slot.Contains(TEXT("glass"))||Slot.Contains(TEXT("emblem")))Dynamic->SetVectorParameterValue(TEXT("EmissiveColor"),Skin->Emissive*.5f);
        }
    }
    OnRep_Equipment();
}
void ANexoCharacter::SetupPlayerInputComponent(UInputComponent* Input)
{
    Super::SetupPlayerInputComponent(Input);
    Input->BindAxis(TEXT("MoveForward"),this,&ANexoCharacter::MoveForward);
    Input->BindAxis(TEXT("MoveRight"),this,&ANexoCharacter::MoveRight);
    Input->BindAxis(TEXT("Turn"),this,&APawn::AddControllerYawInput);
    Input->BindAxis(TEXT("LookUp"),this,&APawn::AddControllerPitchInput);
    Input->BindAxis(TEXT("TurnRate"),this,&ANexoCharacter::TurnRate);
    Input->BindAxis(TEXT("LookUpRate"),this,&ANexoCharacter::LookRate);
}
void ANexoCharacter::MoveForward(float Value)
{
    const auto* PC=Cast<ANexoPlayerController>(Controller);if(!Controller || Health<=0 || (PC&&(PC->bMenuOpen||PC->bPhoto)))return;
    AddMovementInput(FRotationMatrix(FRotator(0,Controller->GetControlRotation().Yaw,0)).GetUnitAxis(EAxis::X),Value);
}
void ANexoCharacter::MoveRight(float Value)
{
    const auto* PC=Cast<ANexoPlayerController>(Controller);if(!Controller || Health<=0 || (PC&&(PC->bMenuOpen||PC->bPhoto)))return;
    AddMovementInput(FRotationMatrix(FRotator(0,Controller->GetControlRotation().Yaw,0)).GetUnitAxis(EAxis::Y),Value);
}
void ANexoCharacter::TurnRate(float Value){AddControllerYawInput(Value*65.f*GetWorld()->GetDeltaSeconds());}
void ANexoCharacter::LookRate(float Value){AddControllerPitchInput(Value*50.f*GetWorld()->GetDeltaSeconds());}
void ANexoCharacter::SetSprint(bool bEnabled)
{bSprinting=bEnabled&&Health>0;OnRep_Sprinting();if(HasAuthority())ForceNetUpdate();}
void ANexoCharacter::OnRep_Sprinting(){RefreshSpeed();}
void ANexoCharacter::RefreshSpeed()
{
    const auto* PS=GetPlayerState<ANexoPlayerState>();
    const double Factor=NexoHeroes::Speed(PS?PS->GetHero():nullptr,GetWorld() && GetWorld()->GetTimeSeconds()<HasteUntil);
    GetCharacterMovement()->MaxWalkSpeed=float((bSprinting?700.:420.)*Factor);
}
void ANexoCharacter::Tick(float Delta)
{
    Super::Tick(Delta);
    RefreshSpeed();
    // Class regeneration (Feldreparatur, Lebensquell) after a few quiet seconds, on the server.
    if(HasAuthority() && Health>0)
        if(auto* PS=GetPlayerState<ANexoPlayerState>())
        {
            const double Gain=NexoHeroes::Regen(PS->GetHero(),GetWorld()->GetTimeSeconds()-PS->LastHurtAt,Delta);
            if(Gain>0 && Health<PS->GetMaxHealth())Health=FMath::Min(PS->GetMaxHealth(),Health+float(Gain));
        }
    ANexoWorldDirector* Director=nullptr;for(TActorIterator<ANexoWorldDirector> It(GetWorld());It;++It){Director=*It;break;}
    if(Director && (HasAuthority()||IsLocallyControlled()))
    {
        FVector Here=GetActorLocation();const double Radius=FVector2D(Here.X,Here.Y).Size();
        if(Radius>NexoRules::WalkRadius*100.)
        {
            const float Factor=NexoRules::WalkRadius*100.f/Radius;Here.X*=Factor;Here.Y*=Factor;
            Here.Z=FMath::Max(Here.Z,Director->GroundZ(Here.X,Here.Y)+92.f);SetActorLocation(Here,false,nullptr,ETeleportType::TeleportPhysics);
        }
        else if(Here.Z<Director->GroundZ(Here.X,Here.Y)-100.f)
        {Here.Z=Director->GroundZ(Here.X,Here.Y)+100.f;SetActorLocation(Here,false,nullptr,ETeleportType::TeleportPhysics);}
    }
    const auto* GI=GetGameInstance<UNexoGameInstance>();const auto* PS=GetPlayerState<ANexoPlayerState>();
    const auto* Model=GI?GI->Model(PS?PS->AvatarId:TEXT("nexus-scout-full-pilot")):nullptr;
    if(!Model||!GetMesh()->GetSkeletalMeshAsset())return;
    AnimatedEquipment->GlobalAnimRateScale=GI->bReducedMotion?0.f:1.f;
    const float Speed=GetVelocity().Size2D();const FString Desired=Speed>500?TEXT("Run"):Speed>10?TEXT("Walk"):TEXT("Idle");
    if(Desired!=CurrentClip)
    {
        if(auto* Clip=LoadObject<UAnimSequence>(nullptr,*Model->AnimationPath(Desired)))
        {GetMesh()->PlayAnimation(Clip,true);CurrentClip=Desired;}
    }
}
void ANexoCharacter::PhaseStep(float Distance)
{
    if(!HasAuthority() || Health<=0)return;
    FVector Target=GetActorLocation()+GetActorForwardVector()*Distance;
    const float Radius=FVector2D(Target.X,Target.Y).Size();if(Radius>2350.f){Target.X*=2350.f/Radius;Target.Y*=2350.f/Radius;}
    for(TActorIterator<ANexoWorldDirector> It(GetWorld());It;++It){Target.Z=It->GroundZ(Target.X,Target.Y)+GetCapsuleComponent()->GetScaledCapsuleHalfHeight()+3.f;break;}
    FHitResult Hit;SetActorLocation(Target,true,&Hit,ETeleportType::None);
}
float ANexoCharacter::TakeDamage(float Amount,const FDamageEvent& Event,AController* EventInstigator,AActor* Causer)
{
    if(!HasAuthority() || Health<=0 || !FMath::IsFinite(Amount))return 0.f;
    auto* Owner=GetPlayerState<ANexoPlayerState>();
    const double Now=GetWorld()->GetTimeSeconds();
    const bool bShielded=Now<ShieldUntil;
    // Hero class armor, Standhaft and Gottesschild act on unshielded hits.
    bool bLastStand=false;
    if(Owner && !bShielded)
    {
        const NexoHeroes::Incoming Hit=NexoHeroes::Receive(Owner->GetHero(),Amount,Health,Owner->GetMaxHealth(),Now,Owner->LastStandAt);
        Amount=float(Hit.Damage);Owner->LastHurtAt=Now;bLastStand=Hit.LastStand;
    }
    const float Before=Health;Health=NexoRules::DamagedHealth(Health,Amount,bShielded,Owner?Owner->GetMaxHealth():100.);
    if(bLastStand && Health>0)
    {
        Owner->LastStandAt=Now;ShieldUntil=Now+Owner->GetHero()->Trait.Value;
        if(auto* PC=Cast<ANexoPlayerController>(Controller))PC->ClientNotice(TEXT("Gottesschild: Der Tod muss warten."));
    }
    if(Health<=0)
    {
        SetSprint(false);GetCharacterMovement()->DisableMovement();AController* OldController=Controller;
        FTimerHandle Handle;TWeakObjectPtr<ANexoCharacter> WeakThis(this);TWeakObjectPtr<AController> WeakController(OldController);
        GetWorldTimerManager().SetTimer(Handle,[WeakThis,WeakController]()
        {
            if(!WeakThis.IsValid()||!WeakController.IsValid())return;
            if(auto* Mode=WeakThis->GetWorld()->GetAuthGameMode()){WeakController->UnPossess();Mode->RestartPlayer(WeakController.Get());}WeakThis->Destroy();
        },2.f,false);
    }
    ForceNetUpdate();return Before-Health;
}
void ANexoCharacter::EquipItem(const FString& Id)
{if(HasAuthority()){EquippedId=Id;OnRep_Equipment();ForceNetUpdate();}}
void ANexoCharacter::OnRep_Equipment()
{
    const auto* GI=GetGameInstance<UNexoGameInstance>();const auto* M=GI?GI->Model(EquippedId):nullptr;
    Equipment->SetStaticMesh(M&&!M->bSkeletal?LoadObject<UStaticMesh>(nullptr,*M->ObjectPath()):nullptr);
    AnimatedEquipment->SetSkeletalMesh(M&&M->bSkeletal?LoadObject<USkeletalMesh>(nullptr,*M->ObjectPath()):nullptr);
    if(M&&M->bSkeletal&&!M->Clips.IsEmpty())
        if(auto* Clip=LoadObject<UAnimSequence>(nullptr,*M->AnimationPath(M->Clips[0])))AnimatedEquipment->PlayAnimation(Clip,true);
    FString Bone=TEXT("Hand_R");float Offset=0.f;
    if(EquippedId==TEXT("item-shield"))Bone=TEXT("Hand_L");
    else if(EquippedId==TEXT("item-helmet")){Bone=TEXT("Head");Offset=15.f;}
    else if(EquippedId==TEXT("item-chestplate")||EquippedId==TEXT("item-amulet"))Bone=TEXT("Chest");
    else if(EquippedId==TEXT("item-boots"))Bone=TEXT("Foot_R");
    if(GetMesh()->GetBoneIndex(FName(*Bone))==INDEX_NONE)Bone=Bone.ToLower();
    Equipment->AttachToComponent(GetMesh(),FAttachmentTransformRules::SnapToTargetIncludingScale,FName(*Bone));
    Equipment->SetRelativeLocation(FVector(0,0,Offset));
    AnimatedEquipment->AttachToComponent(GetMesh(),FAttachmentTransformRules::SnapToTargetIncludingScale,FName(*Bone));
    AnimatedEquipment->SetRelativeLocation(FVector(0,0,Offset));
}
void ANexoCharacter::MulticastClassSkill_Implementation(int32 Fx,FLinearColor Color,FVector At)
{
    if(GetNetMode()==NM_DedicatedServer)return;
    FNexoAbilityInfo Visual;Visual.Mode=FMath::Clamp(Fx,0,8);Visual.Color=Color;Visual.Duration=1.6f;Visual.Name=TEXT("Klassenfähigkeit");
    for(TActorIterator<ANexoWorldDirector> It(GetWorld());It;++It){It->SpawnAbilityVisual(At-FVector(0,0,80),Visual);break;}
}
void ANexoCharacter::MulticastAbility_Implementation(int32 Index)
{
    if(GetNetMode()==NM_DedicatedServer)return;
    const auto* GI=GetGameInstance<UNexoGameInstance>();if(!GI||!GI->Abilities.IsValidIndex(Index))return;
    for(TActorIterator<ANexoWorldDirector> It(GetWorld());It;++It){It->SpawnAbilityVisual(GetActorLocation()-FVector(0,0,80),GI->Abilities[Index]);break;}
}
