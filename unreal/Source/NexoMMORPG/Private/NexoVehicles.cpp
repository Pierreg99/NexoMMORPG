#include "NexoVehicles.h"
#include "NexoCharacter.h"
#include "NexoGameInstance.h"
#include "NexoOpenWorld.h"
#include "NexoWorldDirector.h"
#include "Camera/CameraComponent.h"
#include "Components/BoxComponent.h"
#include "Components/InputComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/Controller.h"
#include "GameFramework/SpringArmComponent.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"
#include "Net/UnrealNetwork.h"

FString FNexoVehicleInfo::MeshPath() const
{
    FString Safe=Id;for(TCHAR& Ch:Safe)if(!FChar::IsAlnum(Ch))Ch=TEXT('_');
    return TEXT("/Game/Vehicles/")+Id+TEXT("/SM_")+Safe+TEXT(".SM_")+Safe;
}
namespace
{
    FLinearColor HexColor(const FJsonObject& Row,const TCHAR* Key,const FLinearColor& Fallback)
    { FString Hex; return Row.TryGetStringField(Key,Hex) ? FLinearColor(FColor::FromHex(Hex)) : Fallback; }
    void Number(const FJsonObject& Row,const TCHAR* Key,float& Out,float Low,float High)
    { double V=0; if(Row.TryGetNumberField(Key,V) && FMath::IsFinite(V)) Out=FMath::Clamp(float(V),Low,High); }
    UMaterialInstanceDynamic* Tinted(UObject* Owner,const FLinearColor& Color,float Glow)
    {
        UMaterialInterface* Parent=LoadObject<UMaterialInterface>(nullptr,Glow>0.f ? TEXT("/Game/Nexo/Materials/M_NexoGlow.M_NexoGlow") : TEXT("/Game/Nexo/Materials/M_NexoPBR.M_NexoPBR"));
        if(!Parent) Parent=LoadObject<UMaterialInterface>(nullptr,TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
        UMaterialInstanceDynamic* M=Parent ? UMaterialInstanceDynamic::Create(Parent,Owner) : nullptr;
        if(M){M->SetVectorParameterValue(TEXT("BaseColor"),Color);M->SetVectorParameterValue(TEXT("EmissiveColor"),Color*Glow);M->SetScalarParameterValue(TEXT("Metallic"),.6f);M->SetScalarParameterValue(TEXT("Roughness"),.3f);}
        return M;
    }
    const ANexoWorldDirector* Director(const UWorld* World)
    { if(World) for(TActorIterator<ANexoWorldDirector> It(World);It;++It) return *It; return nullptr; }
}
namespace NexoVehicles
{
    bool ReadCatalog(const FJsonObject& Data,FNexoVehicleCatalog& Out,FString& Error)
    {
        Out=FNexoVehicleCatalog();
        const TArray<TSharedPtr<FJsonValue>>* Rows=nullptr;
        if(!Data.TryGetArrayField(TEXT("vehicles"),Rows)){Error+=TEXT("Katalog fehlt: vehicles. ");return false;}
        for(const TSharedPtr<FJsonValue>& Value:*Rows)
        {
            const TSharedPtr<FJsonObject> Row=Value->AsObject();if(!Row.IsValid())continue;
            FNexoVehicleInfo V;
            if(!Row->TryGetStringField(TEXT("id"),V.Id) || V.Id.IsEmpty())continue;
            Row->TryGetStringField(TEXT("name"),V.Name);Row->TryGetStringField(TEXT("class"),V.Class);
            Number(*Row,TEXT("length"),V.Length,1.f,20.f);Number(*Row,TEXT("width"),V.Width,.5f,8.f);Number(*Row,TEXT("height"),V.Height,.3f,6.f);
            Number(*Row,TEXT("hoverHeight"),V.HoverHeight,.1f,4.f);Number(*Row,TEXT("mass"),V.Mass,50.f,50000.f);
            Number(*Row,TEXT("maxSpeed"),V.MaxSpeed,1.f,200.f);Number(*Row,TEXT("boostFactor"),V.BoostFactor,1.f,4.f);
            Number(*Row,TEXT("acceleration"),V.Acceleration,.5f,100.f);Number(*Row,TEXT("turnRate"),V.TurnRate,.1f,10.f);Number(*Row,TEXT("grip"),V.Grip,0.f,1.f);
            Number(*Row,TEXT("boostSeconds"),V.BoostSeconds,.1f,60.f);Number(*Row,TEXT("boostRecharge"),V.BoostRecharge,.1f,120.f);
            double Seats=2;if(Row->TryGetNumberField(TEXT("seats"),Seats))V.Seats=FMath::Clamp(int32(Seats),1,8);
            V.Paint=HexColor(*Row,TEXT("paint"),V.Paint);V.Accent=HexColor(*Row,TEXT("accent"),V.Accent);V.Glow=HexColor(*Row,TEXT("glow"),V.Glow);
            Out.Vehicles.Add(V);
        }
        const TSharedPtr<FJsonObject>* Parking=nullptr;
        if(Data.TryGetObjectField(TEXT("parking"),Parking))
        {
            double PerRegion=0;if((*Parking)->TryGetNumberField(TEXT("perRegion"),PerRegion))Out.Parking.PerRegion=FMath::Clamp(int32(PerRegion),0,16);
            Number(**Parking,TEXT("clearance"),Out.Parking.Clearance,1.f,30.f);Number(**Parking,TEXT("minDistanceFromCamp"),Out.Parking.MinDistanceFromCamp,0.f,60.f);
        }
        if(Out.Vehicles.IsEmpty()){Error+=TEXT("vehicles.json enthält keine Fahrzeuge. ");return false;}
        return true;
    }
    TArray<FVector2D> ParkingSpots(int32 Biome,int32 WorldIndex,const FNexoVehicleParking& Parking,const TArray<FVector2D>& PatrolHomes)
    {
        using namespace NexoOpenWorld;
        std::vector<Vec2> Homes;for(const FVector2D& H:PatrolHomes)Homes.push_back({float(H.X),float(H.Y)});
        const std::vector<Poi> Pois=Layout(Biome,WorldIndex,Homes,{});
        const double Radius=ExplorableRadius(Biome);
        GodotRandom Random(uint64(6007+WorldIndex*53));
        TArray<FVector2D> Spots;
        for(int32 Attempt=0;Attempt<600 && Spots.Num()<Parking.PerRegion;++Attempt)
        {
            const double R=8.+Random.Randf()*(Radius-11.),A=Random.Randf()*Tau;
            const FVector2D P(FMath::Cos(A)*R,FMath::Sin(A)*R);
            if(!Walkable(Biome,P.X,P.Y) || InLava(Biome,P.X,P.Y) || ((Biome==2 || Biome==9) && P.X>22))continue;
            bool bBlocked=FVector2D::Distance(P,FVector2D(CampAt.X,CampAt.Z))<Parking.Clearance+4.;
            for(const Poi& Item:Pois)
            {
                const double Limit=Item.Kind==PoiKind::Camp ? Parking.MinDistanceFromCamp : Parking.Clearance;
                if(FVector2D::Distance(P,FVector2D(Item.At.X,Item.At.Z))<Limit)bBlocked=true;
            }
            for(const Vec2& Anchor:Anchors)if(FVector2D::Distance(P,FVector2D(Anchor.X,Anchor.Z))<Parking.Clearance)bBlocked=true;
            for(const FVector2D& Other:Spots)if(FVector2D::Distance(P,Other)<Parking.Clearance)bBlocked=true;
            for(const FVector2D& Home:PatrolHomes)if(FVector2D::Distance(P,Home)<Parking.Clearance)bBlocked=true;
            if(!bBlocked)Spots.Add(P);
        }
        return Spots;
    }
}
ANexoHoverCar::ANexoHoverCar()
{
    PrimaryActorTick.bCanEverTick=true;bReplicates=true;SetReplicateMovement(true);
    Chassis=CreateDefaultSubobject<UBoxComponent>(TEXT("Chassis"));SetRootComponent(Chassis);
    Chassis->SetBoxExtent(FVector(220.f,100.f,60.f));
    Chassis->SetCollisionProfileName(TEXT("PhysicsActor"));
    Chassis->SetLinearDamping(.15f);Chassis->SetAngularDamping(2.5f);
    Body=CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Body"));Body->SetupAttachment(Chassis);
    Body->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    Underglow=CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Underglow"));Underglow->SetupAttachment(Chassis);
    Underglow->SetCollisionEnabled(ECollisionEnabled::NoCollision);Underglow->SetCastShadow(false);
    CameraBoom=CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraBoom"));CameraBoom->SetupAttachment(Chassis);
    CameraBoom->TargetArmLength=900.f;CameraBoom->bUsePawnControlRotation=true;CameraBoom->SetRelativeLocation(FVector(0,0,120.f));
    CameraBoom->bEnableCameraLag=true;CameraBoom->CameraLagSpeed=8.f;
    Camera=CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));Camera->SetupAttachment(CameraBoom);
    AutoPossessAI=EAutoPossessAI::Disabled;
}
void ANexoHoverCar::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
    Super::GetLifetimeReplicatedProps(OutLifetimeProps);
    DOREPLIFETIME(ANexoHoverCar,VehicleId);DOREPLIFETIME(ANexoHoverCar,Driver);DOREPLIFETIME(ANexoHoverCar,BoostEnergy);
}
void ANexoHoverCar::BeginPlay()
{
    Super::BeginPlay();ApplyVehicle();
    // Only the authority simulates; clients follow replicated movement.
    Chassis->SetSimulatePhysics(HasAuthority());
}
void ANexoHoverCar::OnRep_VehicleId(){ApplyVehicle();}
void ANexoHoverCar::ApplyVehicle()
{
    const UNexoGameInstance* GI=GetGameInstance<UNexoGameInstance>();
    const FNexoVehicleInfo* Row=GI ? GI->Vehicles.Find(VehicleId) : nullptr;
    Info=Row ? *Row : FNexoVehicleInfo();
    const FVector Half(Info.Length*50.f,Info.Width*50.f,Info.Height*50.f);
    Chassis->SetBoxExtent(Half);Chassis->SetMassOverrideInKg(NAME_None,Info.Mass,true);
    // GLB pivots are assumed at the ground contact centre; orientation must be checked after the first import.
    if(UStaticMesh* Mesh=LoadObject<UStaticMesh>(nullptr,*Info.MeshPath()))
    {Body->SetStaticMesh(Mesh);Body->SetRelativeLocation(FVector(0,0,-Half.Z));Body->SetRelativeScale3D(FVector(1.f));}
    else if(UStaticMesh* Cube=LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Cube.Cube")))
    {
        // Missing import: a painted box with the catalog proportions keeps the car drivable and visible.
        Body->SetStaticMesh(Cube);Body->SetRelativeLocation(FVector::ZeroVector);Body->SetRelativeScale3D(Half/50.f*FVector(1.f,1.f,.7f));
        Body->SetMaterial(0,Tinted(this,Info.Paint,0.f));
        UE_LOG(LogTemp,Warning,TEXT("NEXO vehicle mesh missing (%s); run Tools/import_assets.py."),*Info.MeshPath());
    }
    if(UStaticMesh* Cube=LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Cube.Cube")))
    {
        Underglow->SetStaticMesh(Cube);Underglow->SetRelativeLocation(FVector(0,0,-Half.Z-2.f));
        Underglow->SetRelativeScale3D(FVector(Info.Length*.85f,Info.Width*.7f,.02f));Underglow->SetMaterial(0,Tinted(this,Info.Glow,2.5f));
    }
}
void ANexoHoverCar::SetupPlayerInputComponent(UInputComponent* Input)
{
    Super::SetupPlayerInputComponent(Input);
    Input->BindAxis(TEXT("MoveForward"),this,&ANexoHoverCar::ThrottleAxis);
    Input->BindAxis(TEXT("MoveRight"),this,&ANexoHoverCar::SteerAxis);
    Input->BindAxis(TEXT("Turn"),this,&APawn::AddControllerYawInput);
    Input->BindAxis(TEXT("LookUp"),this,&APawn::AddControllerPitchInput);
}
float ANexoHoverCar::GetSpeed() const{return GetVelocity().Size()/100.f;}
bool ANexoHoverCar::CanEnter(const ANexoCharacter* Character) const
{
    return IsValid(Character) && !Driver && Character->Health>0.f && Character->GetController() &&
        FVector::Dist(Character->GetActorLocation(),GetActorLocation())<=NexoVehicles::EnterDistance+Info.Length*50.f;
}
bool ANexoHoverCar::Enter(ANexoCharacter* Character)
{
    if(!HasAuthority() || !CanEnter(Character))return false;
    AController* Owner=Character->GetController();
    Character->SetSprint(false);Character->GetCharacterMovement()->DisableMovement();
    Character->SetActorEnableCollision(false);Character->SetActorHiddenInGame(true);
    Character->AttachToComponent(Chassis,FAttachmentTransformRules::SnapToTargetNotIncludingScale);
    Driver=Character;
    // ANexoCharacter::PossessedBy refills health on possession; keep the driver's actual health.
    const float Health=Character->Health;Owner->Possess(this);Character->Health=Health;
    ForceNetUpdate();return true;
}
bool ANexoHoverCar::Exit()
{
    if(!HasAuthority() || !Driver)return false;
    ANexoCharacter* Character=Driver;AController* Owner=GetController();Driver=nullptr;
    Character->DetachFromActor(FDetachmentTransformRules::KeepWorldTransform);
    FVector Spot=GetActorLocation()-GetActorRightVector()*(Info.Width*50.f+90.f);
    if(const ANexoWorldDirector* D=Director(GetWorld()))Spot.Z=D->GroundZ(Spot.X,Spot.Y)+95.f;
    Character->SetActorLocationAndRotation(Spot,FRotator(0,GetActorRotation().Yaw,0),false,nullptr,ETeleportType::TeleportPhysics);
    Character->SetActorHiddenInGame(false);Character->SetActorEnableCollision(true);
    Character->GetCharacterMovement()->SetMovementMode(MOVE_Walking);
    if(Owner){const float Health=Character->Health;Owner->Possess(Character);Character->Health=Health;}
    AxisThrottle=AxisSteer=Throttle=Steer=0.f;bBoostHeld=bDrift=false;TouchDrive=FVector2D::ZeroVector;
    ForceNetUpdate();Character->ForceNetUpdate();return true;
}
ANexoHoverCar* ANexoHoverCar::FindNearest(const UWorld* World,const FVector& Location,float MaxDistance)
{
    ANexoHoverCar* Best=nullptr;float BestDistance=MaxDistance;
    if(World)for(TActorIterator<ANexoHoverCar> It(World);It;++It)
    {
        const float D=FVector::Dist(It->GetActorLocation(),Location)-It->Info.Length*50.f;
        if(!It->Driver && D<=BestDistance){BestDistance=D;Best=*It;}
    }
    return Best;
}
void ANexoHoverCar::ServerDrive_Implementation(float InThrottle,float InSteer,bool bInBoost,bool bInDrift)
{
    Throttle=FMath::Clamp(FMath::IsFinite(InThrottle)?InThrottle:0.f,-1.f,1.f);Steer=FMath::Clamp(FMath::IsFinite(InSteer)?InSteer:0.f,-1.f,1.f);
    bBoostHeld=bInBoost;bDrift=bInDrift;
}
void ANexoHoverCar::Tick(float Delta)
{
    Super::Tick(Delta);
    Delta=FMath::Clamp(Delta,0.f,.05f);
    if(IsLocallyControlled())
    {
        Throttle=FMath::Clamp(AxisThrottle+TouchDrive.X,-1.f,1.f);Steer=FMath::Clamp(AxisSteer+TouchDrive.Y,-1.f,1.f);
        SendAt-=Delta;
        if(!HasAuthority() && SendAt<=0.f){ServerDrive(Throttle,Steer,bBoostHeld,bDrift);SendAt=.05f;}
    }
    else if(!Driver){Throttle=Steer=0.f;bBoostHeld=bDrift=false;}
    if(!HasAuthority() || !Chassis->IsSimulatingPhysics())return;
    BoostEnergy=NexoVehicles::StepBoost(BoostEnergy,bBoostHeld && Throttle>0.f,Delta,Info);
    Hover(Delta);Drive(Delta);
}
void ANexoHoverCar::Hover(float Delta)
{
    const FTransform T=Chassis->GetComponentTransform();
    const FVector Up=T.GetUnitAxis(EAxis::Z);
    const float HalfL=Info.Length*50.f*.8f,HalfW=Info.Width*50.f*.8f,HalfH=Info.Height*50.f;
    const float Rest=Info.HoverHeight*100.f,Natural=Rest*2.f;
    const float Mass=Chassis->GetMass(),Gravity=FMath::Abs(GetWorld()->GetGravityZ());
    // Natural length 2 x hover height: four springs carry the weight exactly at the catalog hover height.
    const float Stiffness=Mass*Gravity*.25f/FMath::Max(1.f,Rest);
    const float Damping=2.f*.6f*FMath::Sqrt(Stiffness*Mass*.25f);
    FCollisionQueryParams Params(SCENE_QUERY_STAT(NexoHover),false,this);
    if(Driver)Params.AddIgnoredActor(Driver);
    Contacts=0;
    const FVector Corners[4]={{HalfL,HalfW,0},{HalfL,-HalfW,0},{-HalfL,HalfW,0},{-HalfL,-HalfW,0}};
    for(const FVector& Local:Corners)
    {
        const FVector Start=T.TransformPosition(Local);
        FHitResult Hit;
        if(!GetWorld()->LineTraceSingleByChannel(Hit,Start,Start-Up*(HalfH+Natural),ECC_Visibility,Params))continue;
        ++Contacts;
        const float Compression=Natural-(Hit.Distance-HalfH);
        const float Along=FVector::DotProduct(Chassis->GetPhysicsLinearVelocityAtPoint(Start),Up);
        const float Force=FMath::Max(0.f,Stiffness*Compression-Damping*Along);
        Chassis->AddForceAtLocation(Up*Force,Start);
    }
    // Self-righting toward world up, stronger when airborne.
    const FVector Correction=FVector::CrossProduct(Up,FVector::UpVector);
    Chassis->AddTorqueInRadians(Correction*(Contacts>0 ? 6.f : 12.f),NAME_None,true);
    (void)Delta;
}
void ANexoHoverCar::Drive(float Delta)
{
    const FVector Velocity=Chassis->GetPhysicsLinearVelocity();
    const FVector Forward=FVector::VectorPlaneProject(GetActorForwardVector(),FVector::UpVector).GetSafeNormal();
    const FVector Right=FVector::CrossProduct(FVector::UpVector,Forward);
    const float Speed=FVector::DotProduct(Velocity,Forward),Lateral=FVector::DotProduct(Velocity,Right);
    const bool bBoost=bBoostHeld && BoostEnergy>0.f && Throttle>0.f;
    const float Boost=bBoost ? Info.BoostFactor : 1.f,Top=Info.MaxSpeed*100.f*Boost;
    const float Control=Contacts>0 ? 1.f : .15f;
    if(Throttle>.05f && Speed<Top) Chassis->AddForce(Forward*Info.Acceleration*100.f*Boost*Throttle*Control,NAME_None,true);
    else if(Throttle<-.05f && Speed>-Top*.35f) Chassis->AddForce(Forward*Info.Acceleration*100.f*.6f*Throttle*Control,NAME_None,true);
    else Chassis->AddForce(-Forward*Speed*.6f*Control,NAME_None,true);
    // Grip removes sideways slip; drifting keeps most of it.
    const float Rate=FMath::Min(Info.Grip*NexoVehicles::GripRate*(bDrift ? NexoVehicles::DriftGrip : 1.f),1.f/FMath::Max(Delta,.001f));
    Chassis->AddForce(-Right*Lateral*Rate*Control,NAME_None,true);
    // Steering follows speed and reverses when backing up.
    const float SpeedShare=FMath::Clamp(FMath::Abs(Speed)/FMath::Max(1.f,Info.MaxSpeed*25.f),0.f,1.f)*(Speed<0.f ? -1.f : 1.f);
    const float Desired=Steer*Info.TurnRate*(bDrift ? 1.35f : 1.f)*SpeedShare;
    const FVector Spin=Chassis->GetPhysicsAngularVelocityInRadians();
    Chassis->SetPhysicsAngularVelocityInRadians(FVector(Spin.X,Spin.Y,FMath::FInterpTo(Spin.Z,Desired,Delta,6.f*Control)));
    // Soft region edge at the explorable radius.
    if(const ANexoWorldDirector* D=Director(GetWorld()))
        if(const FNexoWorldInfo* W=D->GetWorldInfo())
        {
            const float Limit=float(NexoOpenWorld::ExplorableRadius(W->Biome))*100.f;
            const FVector2D Planar(GetActorLocation().X,GetActorLocation().Y);
            if(Planar.Size()>Limit)
            {
                const FVector Out=FVector(Planar.GetSafeNormal(),0.f);
                Chassis->AddForce(-Out*((Planar.Size()-Limit)*4.f+FMath::Max(0.f,float(FVector::DotProduct(Velocity,Out)))*3.f),NAME_None,true);
            }
        }
}
