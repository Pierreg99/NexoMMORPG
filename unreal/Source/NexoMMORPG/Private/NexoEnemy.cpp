#include "NexoEnemy.h"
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
    const FNexoModelInfo* Model=Catalog ? Catalog->Model(bBoss ? TEXT("enemy-bogwraith") : TEXT("enemy-shardling")) : nullptr;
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
    if(!GetMesh()->GetSkeletalMeshAsset())
    {
        FallbackBody->SetStaticMesh(LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Sphere.Sphere")));
        UE_LOG(LogTemp,Warning,TEXT("NEXO enemy model missing; run Tools/import_assets.py in Unreal Editor."));
    }
    if(bBoss)
    {
        GetCapsuleComponent()->SetCapsuleSize(65.f,130.f);
        GetMesh()->SetRelativeScale3D(FVector(1.5f));
        GetMesh()->SetRelativeLocation(FVector(0,0,-130.f));
        FallbackBody->SetRelativeScale3D(FVector(1.2f,1.2f,2.f));
    }
    OnRep_Health();
}
void ANexoEnemy::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
    Super::GetLifetimeReplicatedProps(OutLifetimeProps);
    DOREPLIFETIME(ANexoEnemy,Health);
    DOREPLIFETIME(ANexoEnemy,bBoss);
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
    float Best=1200.f*1200.f;
    for(TActorIterator<ANexoCharacter> It(GetWorld());It;++It)
    {
        if(It->Health<=0.f) continue;
        const float D=FVector::DistSquared(It->GetActorLocation(),GetActorLocation());
        if(D<Best){Best=D;Target=*It;}
    }
    FVector Destination=Target ? Target->GetActorLocation() : Home;
    if(FVector::DistSquared2D(GetActorLocation(),Home)>1600.f*1600.f) Destination=Home;
    FVector Direction=Destination-GetActorLocation();Direction.Z=0;
    if(Direction.SizeSquared()>140.f*140.f) AddMovementInput(Direction.GetSafeNormal(),1.f,true);
    else GetCharacterMovement()->StopMovementImmediately();
    if(Target && Best<190.f*190.f && Now>=AttackReady)
    {
        AttackReady=Now+(bBoss ? 1.1 : 1.6);
        MulticastAction(2);
        UGameplayStatics::ApplyDamage(Target,bBoss ? 24.f : 12.f,GetController(),this,UDamageType::StaticClass());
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
    Health=FMath::Max(0.f,Health-FMath::Min(Damage,100.f));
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
                State->GiveItem(bBoss ? TEXT("item-artifact") : TEXT("item-crystal"));
                State->Persist();
            }
        }
        SetLifeSpan(30.f);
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
    if(CurrentMotion==Action || !MotionClips.IsValidIndex(Action) || !MotionClips[Action]) return;
    GetMesh()->PlayAnimation(MotionClips[Action],Action<2);CurrentMotion=Action;
}
void ANexoEnemy::OnRep_Health()
{
    if(Health>0.f) return;
    GetCharacterMovement()->DisableMovement();
    GetCapsuleComponent()->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    if(MotionClips.IsValidIndex(4) && MotionClips[4]) PlayMotion(4);
    else GetMesh()->SetRelativeRotation(FRotator(0,0,70));
    FallbackBody->SetRelativeScale3D(FVector(.7f,.7f,.2f));
}
