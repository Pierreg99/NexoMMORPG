#include "NexoEnemy.h"
#include "NexoBossVisuals.h"
#include "NexoCharacter.h"
#include "NexoGameInstance.h"
#include "NexoPlayerState.h"
#include "NexoWorldDirector.h"
#include "Components/CapsuleComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/SkeletalMesh.h"
#include "Engine/StaticMesh.h"
#include "Animation/AnimSequence.h"
#include "EngineUtils.h"
#include "Engine/World.h"
#include "GameFramework/DamageType.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Kismet/GameplayStatics.h"
#include "Net/UnrealNetwork.h"

ANexoEnemy::ANexoEnemy()
{
    PrimaryActorTick.bCanEverTick=true;
    bReplicates=true;
    SetReplicateMovement(true);
    GetCapsuleComponent()->InitCapsuleSize(40.f,88.f);
    GetCharacterMovement()->MaxWalkSpeed=220.f;
    GetCharacterMovement()->bOrientRotationToMovement=true;
    GetCharacterMovement()->bRunPhysicsWithNoController=true;
    GetMesh()->SetRelativeLocation(FVector(0,0,-88.f));
    GetMesh()->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    FallbackBody=CreateDefaultSubobject<UStaticMeshComponent>(TEXT("MissingAssetBody"));
    FallbackBody->SetupAttachment(RootComponent);
    FallbackBody->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    FallbackBody->SetRelativeScale3D(FVector(.7f,.7f,1.2f));
}
void ANexoEnemy::BeginPlay()
{
    Super::BeginPlay();
    if(Home.IsNearlyZero()) Home=GetActorLocation();
    const UNexoGameInstance* Catalog=Cast<UNexoGameInstance>(GetGameInstance());
    if(!bPatrol && GetNetMode()!=NM_DedicatedServer)
    {
        // Anchor guardians and the Nexus-Waechter are Nexus Wardens in full plate, as in the Godot client:
        // guards 2.5 m in the region accent, the boss 1.4x in black plate with ram horns.
        FLinearColor Accent(1.f,.04f,.06f);
        for(TActorIterator<ANexoWorldDirector> It(GetWorld());It;++It){if(const FNexoWorldInfo* Info=It->GetWorldInfo())Accent=Info->Accent;break;}
        Warden=NewObject<UNexoWardenComponent>(this,TEXT("Warden"));
        Warden->SetupAttachment(GetCapsuleComponent());
        Warden->RegisterComponent();
        Warden->Setup(bBoss,Accent,Catalog && Catalog->Quality==0 ? 0 : 1);
        GetMesh()->SetVisibility(false);
        FallbackBody->SetVisibility(false);
    }
    const FString Id=!ModelId.IsEmpty() ? ModelId : FString(bBoss ? TEXT("enemy-bogwraith") : TEXT("enemy-shardling"));
    const FNexoModelInfo* Model=Warden ? nullptr : (Catalog ? Catalog->Model(Id) : nullptr);
    if(Model)
    {
        if(USkeletalMesh* Mesh=LoadObject<USkeletalMesh>(nullptr,*Model->ObjectPath()))
        {
            GetMesh()->SetSkeletalMesh(Mesh);
            const TCHAR* Clips[]={TEXT("Idle"),TEXT("Walk"),TEXT("Attack_A"),TEXT("Hit"),TEXT("Death")};
            for(const TCHAR* Clip:Clips) MotionClips.Add(LoadObject<UAnimSequence>(nullptr,*Model->AnimationPath(Clip)));
            PlayMotion(0);
            FallbackBody->SetVisibility(false);
        }
    }
    if(!GetMesh()->GetSkeletalMeshAsset() && !Warden)
    {
        FallbackBody->SetStaticMesh(LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Sphere.Sphere")));
        UE_LOG(LogTemp,Warning,TEXT("NEXO enemy model missing; run Tools/import_assets.py in Unreal Editor."));
    }
    GetMesh()->SetRelativeScale3D(FVector(ModelScale));
    if(bPatrol) WanderTarget=Home;
    if(bBoss)
    {
        GetCapsuleComponent()->SetCapsuleSize(65.f,130.f);
        GetMesh()->SetRelativeLocation(FVector(0,0,-130.f));
        FallbackBody->SetRelativeScale3D(FVector(1.2f,1.2f,2.f));
    }
    if(!bPatrol)
    {
        // Warden capsules from Godot: guards .45 m x 2.5 m, the boss .7 m x 3.6 m at 1.4x scale.
        GetCapsuleComponent()->SetCapsuleSize(bBoss ? 70.f : 45.f,bBoss ? 180.f : 125.f);
        if(Warden)
        {
            Warden->SetRelativeLocation(FVector(0,0,-GetCapsuleComponent()->GetUnscaledCapsuleHalfHeight()));
            Warden->SetRelativeScale3D(FVector(bBoss ? 1.4f : 1.f));
        }
    }
    OnRep_Health();
}
void ANexoEnemy::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
    Super::GetLifetimeReplicatedProps(OutLifetimeProps);
    DOREPLIFETIME(ANexoEnemy,Health);
    DOREPLIFETIME(ANexoEnemy,MaxHealth);
    DOREPLIFETIME(ANexoEnemy,bBoss);
    DOREPLIFETIME(ANexoEnemy,bPatrol);
    DOREPLIFETIME(ANexoEnemy,ModelId);
    DOREPLIFETIME(ANexoEnemy,ModelScale);
}
void ANexoEnemy::Tick(float Delta)
{
    Super::Tick(Delta);
    const UNexoGameInstance* Catalog=Cast<UNexoGameInstance>(GetGameInstance());
    GetMesh()->GlobalAnimRateScale=Catalog && Catalog->bReducedMotion ? 0.f : 1.f;
    if(IsAlive() && GetWorld()->GetTimeSeconds()>=MotionUntil) PlayMotion(GetVelocity().SizeSquared2D()>100.f ? 1 : 0);
    if(!HasAuthority() || !IsAlive()) return;
    // Collision cooking can finish after a deferred spawn; keep the authoritative pawn above terrain.
    for(TActorIterator<ANexoWorldDirector> It(GetWorld());It;++It)
    {
        FVector P=GetActorLocation();
        const float Floor=It->GroundZ(P.X,P.Y)+GetCapsuleComponent()->GetScaledCapsuleHalfHeight()+1.f;
        if(P.Z<Floor){P.Z=Floor;SetActorLocation(P,false);}
        break;
    }
    const double Now=GetWorld()->GetTimeSeconds();
    if(Now<RootUntil){GetCharacterMovement()->StopMovementImmediately();return;}
    ANexoCharacter* Target=nullptr;
    float Best=AggroRange*AggroRange;
    for(TActorIterator<ANexoCharacter> It(GetWorld());It;++It)
    {
        if(It->Health<=0.f) continue;
        const float D=FVector::DistSquared(It->GetActorLocation(),GetActorLocation());
        if(D<Best){Best=D;Target=*It;}
    }
    if(bPatrol && Target && FVector::DistSquared2D(GetActorLocation(),Home)>LeashRange*LeashRange) Target=nullptr;
    if(bPatrol && !Target && Now>=WanderAt)
    {
        // Patrols idle-wander around their territory between short pauses.
        const float Angle=FMath::FRandRange(0.f,2.f*PI),Radius=FMath::FRandRange(0.f,WanderRange);
        WanderTarget=Home+FVector(FMath::Cos(Angle)*Radius,FMath::Sin(Angle)*Radius,0);
        WanderAt=Now+FMath::FRandRange(3.f,6.f);
    }
    GetCharacterMovement()->MaxWalkSpeed=bPatrol ? (Target ? 260.f : 110.f) : 220.f;
    FVector Destination=Target ? Target->GetActorLocation() : (bPatrol ? WanderTarget : Home);
    if(FVector::DistSquared2D(GetActorLocation(),Home)>LeashRange*LeashRange) Destination=Home;
    FVector Direction=Destination-GetActorLocation();Direction.Z=0;
    if(Direction.SizeSquared()>(Target ? 140.f*140.f : 40.f*40.f)) AddMovementInput(Direction.GetSafeNormal(),1.f,true);
    else GetCharacterMovement()->StopMovementImmediately();
    if(Target && Best<190.f*190.f && Now>=AttackReady)
    {
        AttackReady=Now+(bBoss ? 1.1 : bPatrol ? 1.4 : 1.6);
        MulticastAction(2);
        UGameplayStatics::ApplyDamage(Target,bBoss ? 24.f : AttackDamage,GetController(),this,UDamageType::StaticClass());
    }
    const FVector P=GetActorLocation();
    if(FVector2D(P.X,P.Y).Size()>2350.f)
    {
        const FVector2D XY=FVector2D(P.X,P.Y).GetSafeNormal()*2350.f;
        SetActorLocation(FVector(XY.X,XY.Y,P.Z),false);
    }
}
void ANexoEnemy::ReceiveAbility(AController* InstigatorController,float Damage,float RootSeconds,FVector Impulse)
{
    if(!HasAuthority() || !IsAlive() || !FMath::IsFinite(Damage) || Damage<0.f) return;
    Health=FMath::Max(0.f,Health-FMath::Min(Damage,150.f));
    RootUntil=GetWorld()->GetTimeSeconds()+FMath::Clamp(RootSeconds,0.f,5.f);
    if(!Impulse.ContainsNaN() && Health>0.f) LaunchCharacter(Impulse.GetClampedToMaxSize(650.f),true,true);
    OnRep_Health();ForceNetUpdate();
    if(Health>0.f) MulticastAction(3);
    if(Health<=0.f)
    {
        if(InstigatorController)
        {
            if(ANexoPlayerState* State=InstigatorController->GetPlayerState<ANexoPlayerState>())
            {
                // Patrols grant experience only; inventory and essence stay campaign rewards.
                if(!bPatrol) State->GiveItem(bBoss ? TEXT("item-artifact") : TEXT("item-crystal"));
                State->GrantExperience(RewardExperience);
                State->Persist();
            }
        }
        if(bPatrol)
        {
            FTimerHandle Handle;TWeakObjectPtr<ANexoEnemy> WeakThis(this);
            GetWorldTimerManager().SetTimer(Handle,[WeakThis](){if(WeakThis.IsValid())WeakThis->Revive();},RespawnSeconds,false);
        }
        else SetLifeSpan(30.f);
    }
}
void ANexoEnemy::MulticastAction_Implementation(int32 Action)
{
    if(!IsAlive() || (Action!=2 && Action!=3)) return;
    MotionUntil=GetWorld()->GetTimeSeconds()+(Action==2 ? .65 : .25);
    CurrentMotion=INDEX_NONE;PlayMotion(Action);
}
void ANexoEnemy::PlayMotion(int32 Action)
{
    if(Warden)
    {
        static const TCHAR* Clips[]={TEXT("Idle"),TEXT("Walk"),TEXT("Attack_A"),TEXT("Hit"),TEXT("Death")};
        if(Action<0 || Action>4 || (CurrentMotion==Action && Action!=2 && Action!=3)) return;
        Warden->PlayClip(Clips[Action]);
        if(Action!=3) CurrentMotion=Action;
        return;
    }
    if(CurrentMotion==Action || !MotionClips.IsValidIndex(Action) || !MotionClips[Action]) return;
    GetMesh()->PlayAnimation(MotionClips[Action],Action<2);CurrentMotion=Action;
}
void ANexoEnemy::Revive()
{
    if(!HasAuthority() || IsAlive()) return;
    SetActorLocation(Home,false,nullptr,ETeleportType::TeleportPhysics);
    Health=MaxHealth;WanderTarget=Home;WanderAt=0.;
    OnRep_Health();ForceNetUpdate();
}
void ANexoEnemy::OnRep_Health()
{
    // The boss's visor and slam burn hotter below half health.
    if(Warden) Warden->SetRage(bBoss && Health>0.f && Health<MaxHealth*.5f);
    if(Health>0.f)
    {
        if(!bShownDead) return;
        // A respawned patrol regains movement, collision and its idle loop on every machine.
        bShownDead=false;
        GetCharacterMovement()->SetMovementMode(MOVE_Walking);
        GetCapsuleComponent()->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
        GetMesh()->SetRelativeRotation(FRotator::ZeroRotator);
        FallbackBody->SetRelativeScale3D(FVector(.7f,.7f,1.2f));
        CurrentMotion=INDEX_NONE;PlayMotion(0);
        return;
    }
    bShownDead=true;
    GetCharacterMovement()->DisableMovement();
    GetCapsuleComponent()->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    if(Warden) PlayMotion(4);
    else if(MotionClips.IsValidIndex(4) && MotionClips[4]) PlayMotion(4);
    else GetMesh()->SetRelativeRotation(FRotator(0,0,70));
    FallbackBody->SetRelativeScale3D(FVector(.7f,.7f,.2f));
}
