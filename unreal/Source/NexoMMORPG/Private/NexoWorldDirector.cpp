#include "NexoWorldDirector.h"
#include "NexoAbilityEffect.h"
#include "NexoCharacter.h"
#include "NexoEnemy.h"
#include "NexoGameInstance.h"
#include "NexoPlayerState.h"
#include "NexoRules.h"
#include "Animation/AnimSequence.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/PostProcessComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "Components/SkyAtmosphereComponent.h"
#include "Components/SkyLightComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/SkeletalMesh.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"
#include "Net/UnrealNetwork.h"
#include "ProceduralMeshComponent.h"

namespace
{
    UMaterialInstanceDynamic* ColorMaterial(UObject* Owner,const FLinearColor& Color,float Glow=0.f)
    {
        const TCHAR* Path=Glow>0.f ? TEXT("/Game/Nexo/Materials/M_NexoGlow.M_NexoGlow") : TEXT("/Game/Nexo/Materials/M_NexoPBR.M_NexoPBR");
        UMaterialInterface* Parent=LoadObject<UMaterialInterface>(nullptr,Path);
        if(!Parent) Parent=LoadObject<UMaterialInterface>(nullptr,TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
        UMaterialInstanceDynamic* Material=UMaterialInstanceDynamic::Create(Parent,Owner);
        if(Material)
        {
            Material->SetVectorParameterValue(TEXT("BaseColor"),Color);
            Material->SetVectorParameterValue(TEXT("EmissiveColor"),Color*Glow);
            Material->SetScalarParameterValue(TEXT("Metallic"),.2f);
            Material->SetScalarParameterValue(TEXT("Roughness"),.65f);
        }
        return Material;
    }
    // A closed torus avoids reliance on editor-only shape assets.
    void RingGeometry(UProceduralMeshComponent* Mesh,float Radius,float Tube,UMaterialInterface* Material)
    {
        constexpr int32 Sides=64, Cross=6;
        TArray<FVector> V,N;TArray<FVector2D> UV;TArray<int32> Tri;
        TArray<FLinearColor> Colors;TArray<FProcMeshTangent> Tangents;
        for(int32 I=0;I<=Sides;++I) for(int32 J=0;J<=Cross;++J)
        {
            const float A=2.f*PI*I/Sides,B=2.f*PI*J/Cross;
            const FVector Normal(FMath::Cos(A)*FMath::Cos(B),FMath::Sin(A)*FMath::Cos(B),FMath::Sin(B));
            V.Add(FVector(FMath::Cos(A)*Radius,FMath::Sin(A)*Radius,0)+Normal*Tube);
            N.Add(Normal);UV.Add(FVector2D(float(I)/Sides,float(J)/Cross));Colors.Add(FLinearColor::White);
            Tangents.Add(FProcMeshTangent(-FMath::Sin(A),FMath::Cos(A),0));
            if(I<Sides && J<Cross)
            {
                const int32 K=I*(Cross+1)+J;
                Tri.Append({K,K+Cross+1,K+1,K+1,K+Cross+1,K+Cross+2});
            }
        }
        Mesh->CreateMeshSection_LinearColor(0,V,Tri,N,UV,Colors,Tangents,false);
        Mesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Mesh->SetCastShadow(false);Mesh->SetMaterial(0,Material);
    }
}
ANexoWorldDirector::ANexoWorldDirector()
{
    PrimaryActorTick.bCanEverTick=true;
    bReplicates=true;
    bAlwaysRelevant=true;
    SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Root")));
    Terrain=CreateDefaultSubobject<UProceduralMeshComponent>(TEXT("Terrain"));
    Terrain->SetupAttachment(RootComponent);
    Terrain->bUseAsyncCooking=true;
    Terrain->bUseComplexAsSimpleCollision=true;
    Terrain->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
    Terrain->SetCollisionObjectType(ECC_WorldStatic);
    Terrain->SetCollisionResponseToAllChannels(ECR_Block);
}
void ANexoWorldDirector::BeginPlay()
{
    Super::BeginPlay();BuildWorld();
}
void ANexoWorldDirector::GetLifetimeReplicatedProps(TArray<FLifetimeProperty>& OutLifetimeProps) const
{
    Super::GetLifetimeReplicatedProps(OutLifetimeProps);
    DOREPLIFETIME(ANexoWorldDirector,WorldIndex);
    DOREPLIFETIME(ANexoWorldDirector,Enemies);
}
void ANexoWorldDirector::OnRep_WorldIndex()
{
    if(HasActorBegunPlay()) BuildWorld();
}
const FNexoWorldInfo* ANexoWorldDirector::GetWorldInfo() const
{
    const UNexoGameInstance* Catalog=Cast<UNexoGameInstance>(GetGameInstance());
    return Catalog && Catalog->Worlds.IsValidIndex(WorldIndex) ? &Catalog->Worlds[WorldIndex] : nullptr;
}
float ANexoWorldDirector::GroundZ(float X,float Y) const
{
    const FNexoWorldInfo* Info=GetWorldInfo();
    return Info ? float(NexoRules::Height(static_cast<NexoRules::Biome>(Info->Biome),X*.01,Y*.01)*100.) : 0.f;
}
FVector ANexoWorldDirector::GetAnchorLocation(int32 Index) const
{
    static const FVector2D Locations[]={{600,500},{1400,-700},{-900,-1000}};
    if(Index<0 || Index>=3) return GetActorLocation();
    const FVector2D P=Locations[Index];return FVector(P.X,P.Y,GroundZ(P.X,P.Y));
}
FVector ANexoWorldDirector::GetPortalLocation() const
{
    return FVector(1600,0,GroundZ(1600,0));
}
bool ANexoWorldDirector::CanActivateAnchor(int32 Index) const
{
    if(Index<0 || Index>=3) return false;
    // Clients see this as a hint; authoritative interaction checks this again on the server.
    return Enemies.IsValidIndex(Index) && (!IsValid(Enemies[Index]) || !Enemies[Index]->IsAlive());
}
bool ANexoWorldDirector::HasLivingBoss() const
{
    for(const ANexoEnemy* Enemy:Enemies) if(IsValid(Enemy) && Enemy->bBoss && Enemy->IsAlive()) return true;
    return false;
}
void ANexoWorldDirector::BuildWorld()
{
    const FNexoWorldInfo* Info=GetWorldInfo();
    if(!Info || BuiltWorldIndex==WorldIndex) return;
    BuiltWorldIndex=WorldIndex;
    for(USceneComponent* C:Generated) if(IsValid(C)) C->DestroyComponent();
    Generated.Reset();Animated.Reset();RestTransforms.Reset();MotionRoots.Reset();MotionRest.Reset();AnchorMeshes.Reset();Companion=nullptr;RewardChest=nullptr;bChestOpened=false;
    if(HasAuthority())
    {
        for(ANexoEnemy* Enemy:Enemies) if(IsValid(Enemy)) Enemy->Destroy();
        Enemies.Reset();
    }
    bAssetsMissing=false;VisualTime=0.f;
    const UNexoGameInstance* Catalog=Cast<UNexoGameInstance>(GetGameInstance());
    FRandomStream Random(8171+WorldIndex*137);
    const bool bDedicated=GetNetMode()==NM_DedicatedServer;
    const FLinearColor Accent=Info->Accent;
    auto Keep=[&](USceneComponent* C,USceneComponent* Parent=nullptr)
    {
        C->SetupAttachment(Parent ? Parent : RootComponent);C->RegisterComponent();Generated.Add(C);
    };
    UStaticMesh* Cube=LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Cube.Cube"));
    UStaticMesh* Sphere=LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Sphere.Sphere"));
    UStaticMesh* Cylinder=LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
    UStaticMesh* Cone=LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Cone.Cone"));
    UStaticMesh* Plane=LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Plane.Plane"));
    UMaterialInstanceDynamic* Stone=ColorMaterial(this,FLinearColor(.22f,.25f,.29f));
    UMaterialInterface* RockSurface=LoadObject<UMaterialInterface>(nullptr,TEXT("/Game/Nexo/Materials/MI_Ground_dark_rock_02.MI_Ground_dark_rock_02"));
    if(!RockSurface){RockSurface=Stone;bAssetsMissing=true;}
    UMaterialInstanceDynamic* Glow=ColorMaterial(this,Accent,2.2f);
    UMaterialInstanceDynamic* Dark=ColorMaterial(this,FLinearColor(.035f,.035f,.055f));
    auto Shape=[&](UStaticMesh* Mesh,const FVector& Location,const FVector& Scale,UMaterialInterface* Material,USceneComponent* Parent=nullptr,bool bCollision=false)
    {
        UStaticMeshComponent* C=NewObject<UStaticMeshComponent>(this);
        C->SetMobility(EComponentMobility::Movable);C->SetStaticMesh(Mesh);
        C->SetCollisionEnabled(bCollision ? ECollisionEnabled::QueryAndPhysics : ECollisionEnabled::NoCollision);
        if(bCollision){C->SetCollisionObjectType(ECC_WorldStatic);C->SetCollisionResponseToAllChannels(ECR_Block);}
        if(Material) C->SetMaterial(0,Material);
        Keep(C,Parent);C->SetRelativeLocation(Location);C->SetRelativeScale3D(Scale);
        return C;
    };
    auto MotionRoot=[&](FVector Location,FRotator Rotation=FRotator::ZeroRotator)
    {
        USceneComponent* Group=NewObject<USceneComponent>(this);Keep(Group);
        Group->SetRelativeLocation(Location);Group->SetRelativeRotation(Rotation);
        MotionRoots.Add(Group);MotionRest.Add(Group->GetRelativeTransform());return Group;
    };
    auto Ring=[&](USceneComponent* Parent,FVector Location,float Radius,FRotator Rotation,float Tube=9.f)
    {
        UProceduralMeshComponent* C=NewObject<UProceduralMeshComponent>(this);Keep(C,Parent);
        RingGeometry(C,Radius,Tube,Glow);C->SetRelativeLocation(Location);C->SetRelativeRotation(Rotation);return C;
    };
    auto PlaceModel=[&](const FString& Id,FVector Position,FRotator Rotation,const FString& Clip=FString()) -> UPrimitiveComponent*
    {
        const FNexoModelInfo* Model=Catalog ? Catalog->Model(Id) : nullptr;
        if(!Model){bAssetsMissing=true;return nullptr;}
        if(Model->bSkeletal)
        {
            USkeletalMesh* Mesh=LoadObject<USkeletalMesh>(nullptr,*Model->ObjectPath());
            if(!Mesh){bAssetsMissing=true;return nullptr;}
            USkeletalMeshComponent* C=NewObject<USkeletalMeshComponent>(this);
            C->SetSkeletalMesh(Mesh);C->SetCollisionEnabled(ECollisionEnabled::NoCollision);Keep(C);
            C->SetRelativeLocation(Position);C->SetRelativeRotation(Rotation);
            if(!Clip.IsEmpty())
            {
                if(UAnimSequence* Animation=LoadObject<UAnimSequence>(nullptr,*Model->AnimationPath(Clip))) C->PlayAnimation(Animation,true);
                else bAssetsMissing=true;
            }
            return C;
        }
        UStaticMesh* Mesh=LoadObject<UStaticMesh>(nullptr,*Model->ObjectPath());
        if(!Mesh){bAssetsMissing=true;return nullptr;}
        UStaticMeshComponent* C=Shape(Mesh,Position,FVector(1.f),nullptr);
        C->SetRelativeRotation(Rotation);return C;
    };
    // Collision and rendering share the same height function, with finite differences for normals.
    constexpr int32 Segments=144;
    constexpr float Span=18000.f;
    TArray<FVector> Vertices,Normals;TArray<FVector2D> UV;TArray<int32> Indices;
    TArray<FLinearColor> Colors;TArray<FProcMeshTangent> Tangents;
    Vertices.Reserve((Segments+1)*(Segments+1));Normals.Reserve(Vertices.Max());
    for(int32 Y=0;Y<=Segments;++Y) for(int32 X=0;X<=Segments;++X)
    {
        const float PX=(float(X)/Segments-.5f)*Span,PY=(float(Y)/Segments-.5f)*Span;
        const float Z=GroundZ(PX,PY);
        const float DX=(GroundZ(PX+10,PY)-GroundZ(PX-10,PY))/20.f;
        const float DY=(GroundZ(PX,PY+10)-GroundZ(PX,PY-10))/20.f;
        Vertices.Add(FVector(PX,PY,Z));Normals.Add(FVector(-DX,-DY,1).GetSafeNormal());
        UV.Add(FVector2D(PX/700.f,PY/700.f));Colors.Add(FLinearColor::White);
        Tangents.Add(FProcMeshTangent(FVector(1,0,DX).GetSafeNormal(),false));
        if(X<Segments && Y<Segments)
        {
            const int32 K=Y*(Segments+1)+X;
            Indices.Append({K,K+1,K+Segments+1,K+1,K+Segments+2,K+Segments+1});
        }
    }
    Terrain->CreateMeshSection_LinearColor(0,Vertices,Indices,Normals,UV,Colors,Tangents,true);
    const FString GroundPath=TEXT("/Game/Nexo/Materials/MI_Ground_")+Info->Ground+TEXT(".MI_Ground_")+Info->Ground;
    UMaterialInterface* Ground=LoadObject<UMaterialInterface>(nullptr,*GroundPath);
    if(!Ground){bAssetsMissing=true;Ground=Stone;}
    Terrain->SetMaterial(0,Ground);
    // Bounded arena obstacles; background rocks are deliberately non-colliding scenery.
    for(int32 I=0;I<76;++I)
    {
        const float A=I*2.399963f,R=I<20 ? 1000.f+FMath::Sqrt(float(I))*240.f : Random.FRandRange(3400,7800);
        const float X=FMath::Cos(A)*R,Y=FMath::Sin(A)*R;
        const float S=I<20 ? Random.FRandRange(.5f,1.1f) : Random.FRandRange(2.f,6.f);
        UStaticMeshComponent* Rock=Shape(Sphere,FVector(X,Y,GroundZ(X,Y)+S*22.f),FVector(S,S*.85f,S*.7f),RockSurface,nullptr,I<20);
        Rock->SetRelativeRotation(FRotator(Random.FRandRange(-20,20),A*180.f/PI,Random.FRandRange(-10,10)));
        if(I>=20) Rock->ComponentTags.Add(TEXT("Detail"));
    }
    if(!bDedicated)
    {
        UDirectionalLightComponent* Sun=NewObject<UDirectionalLightComponent>(this);Keep(Sun);
        Sun->SetMobility(EComponentMobility::Movable);Sun->SetIntensity(Info->Biome>=7 ? 12000.f : 45000.f);
        Sun->SetLightColor(Info->Biome==9 ? FLinearColor(1.f,.48f,.24f) : FLinearColor(1.f,.9f,.72f));
        Sun->SetRelativeRotation(FRotator(-30.f,-35.f,0));Sun->bAtmosphereSunLight=true;
        USkyAtmosphereComponent* Atmosphere=NewObject<USkyAtmosphereComponent>(this);Keep(Atmosphere);
        if(Info->Biome>=7) Atmosphere->RayleighScattering=Info->Fog*.012f;
        USkyLightComponent* Skylight=NewObject<USkyLightComponent>(this);Keep(Skylight);
        Skylight->SetMobility(EComponentMobility::Movable);Skylight->SetIntensity(1.3f);Skylight->bRealTimeCapture=true;
        UExponentialHeightFogComponent* Fog=NewObject<UExponentialHeightFogComponent>(this);Keep(Fog);
        Fog->SetFogDensity(Info->Biome==5 || Info->Biome==9 ? .028f : .008f);
        Fog->SetFogInscatteringColor(Info->Fog);Fog->SetVolumetricFog(true);
        UPostProcessComponent* Post=NewObject<UPostProcessComponent>(this);Keep(Post);Post->bUnbound=true;
        Post->Settings.bOverride_BloomIntensity=true;Post->Settings.BloomIntensity=.28f;
        Post->Settings.bOverride_VignetteIntensity=true;Post->Settings.VignetteIntensity=.18f;
        // Geometric portal and three interactable, grounded resonance obelisks.
        const FVector PortalCenter=GetPortalLocation()+FVector(0,0,150);
        Ring(nullptr,PortalCenter,190.f,FRotator(90,0,0),17.f);
        Ring(nullptr,PortalCenter,222.f,FRotator(90,0,0),6.f);
        Shape(Cube,GetPortalLocation(),FVector(3.8f,1.6f,.22f),Stone);
        for(int32 I=0;I<3;++I)
        {
            const FVector P=GetAnchorLocation(I)+FVector(0,0,85);
            Shape(Cylinder,P-FVector(0,0,65),FVector(1.1f,1.1f,.35f),Stone);
            UStaticMeshComponent* Crystal=Shape(Cone,P,FVector(.55f,.55f,1.45f),Glow);
            AnchorMeshes.Add(Crystal);
            Ring(nullptr,P-FVector(0,0,60),65.f,FRotator::ZeroRotator,4.f);
        }
        // The expedition camp uses the same authored/imported assets as inventory and the web game.
        PlaceModel(TEXT("prop-crate"),FVector(-360,200,GroundZ(-360,200)),FRotator(0,20,0));
        PlaceModel(TEXT("prop-barrel"),FVector(-420,100,GroundZ(-420,100)),FRotator::ZeroRotator);
        PlaceModel(TEXT("prop-signpost"),FVector(-270,360,GroundZ(-270,360)),FRotator(0,90,0));
        PlaceModel(TEXT("prop-lantern"),FVector(-360,200,GroundZ(-360,200)+100),FRotator::ZeroRotator);
        PlaceModel(TEXT("prop-banner"),FVector(-500,310,GroundZ(-500,310)),FRotator(0,-30,0),TEXT("Wave"));
        PlaceModel(TEXT("prop-campfire"),FVector(-420,-250,GroundZ(-420,-250)),FRotator::ZeroRotator,TEXT("Loop"));
        RewardChest=Cast<USkeletalMeshComponent>(PlaceModel(TEXT("prop-chest"),FVector(1400,270,GroundZ(1400,270)),FRotator(0,180,0)));
        const TCHAR* Fauna=Info->Biome==3 || Info->Biome==5 ? TEXT("fauna-frog") : Info->Biome==4 ? TEXT("fauna-beetle") : TEXT("fauna-fox");
        PlaceModel(Fauna,FVector(-1000,-650,GroundZ(-1000,-650)),FRotator(0,60,0),TEXT("Idle"));
        PlaceModel(TEXT("fauna-bird"),FVector(300,950,GroundZ(300,950)+420),FRotator(0,150,0),TEXT("Fly"));
        // All three existing mount meshes appear as animated camp fauna; riding is separate work.
        const TCHAR* Mounts[]={TEXT("mount-tidestrider"),TEXT("mount-emberhound"),TEXT("mount-tidestrider-blocky")};
        PlaceModel(Mounts[WorldIndex%3],FVector(-1100,500,GroundZ(-1100,500)),FRotator(0,-30,0),TEXT("Idle"));
        // The remaining dragon variants join the four dimensional expeditions.
        if(WorldIndex>=8 && WorldIndex<12)
        {
            const TCHAR* Visitors[]={TEXT("terragon"),TEXT("nyxflame"),TEXT("pyrax-blocky"),TEXT("sylvara-blocky")};
            PlaceModel(Visitors[WorldIndex-8],FVector(-1700,600,GroundZ(-1700,600)),FRotator(0,-40,0),TEXT("Idle"));
        }
        if(Info->Biome==0 || Info->Biome==1 || Info->Biome==5)
        {
            UMaterialInterface* Bark=LoadObject<UMaterialInterface>(nullptr,TEXT("/Game/Nexo/Materials/MI_Bark.MI_Bark"));
            UMaterialInterface* Leaf=LoadObject<UMaterialInterface>(nullptr,TEXT("/Game/Nexo/Materials/M_NexoFoliage.M_NexoFoliage"));
            if(!Bark){Bark=ColorMaterial(this,FLinearColor(.15f,.11f,.075f));bAssetsMissing=true;}
            if(!Leaf){Leaf=ColorMaterial(this,FLinearColor(.13f,.26f,.09f));bAssetsMissing=true;}
            // Three instance groups retain a coherent third of the forest in the mobile profile.
            UInstancedStaticMeshComponent* Trunks[3];UInstancedStaticMeshComponent* Leaves[3];
            for(int32 Group=0;Group<3;++Group)
            {
                auto Instances=[&](UStaticMesh* Mesh,UMaterialInterface* Material)
                {
                    UInstancedStaticMeshComponent* C=NewObject<UInstancedStaticMeshComponent>(this);
                    C->SetMobility(EComponentMobility::Movable);C->SetStaticMesh(Mesh);C->SetMaterial(0,Material);
                    C->SetCollisionEnabled(ECollisionEnabled::NoCollision);C->SetCullDistances(0,10000);
                    C->ComponentTags.Add(TEXT("FoliageGroup"));
                    if(Group==0) C->ComponentTags.Add(TEXT("LowDetailKeep"));
                    Keep(C);return C;
                };
                Trunks[Group]=Instances(Cylinder,Bark);Leaves[Group]=Instances(Plane,Leaf);
            }
            for(int32 I=0;I<44;++I)
            {
                const float A=I*2.39996f,R=Random.FRandRange(3300,7800),X=FMath::Cos(A)*R,Y=FMath::Sin(A)*R,H=Random.FRandRange(750,1500),Z=GroundZ(X,Y);
                const int32 Group=I%3;
                Trunks[Group]->AddInstance(FTransform(FRotator::ZeroRotator,FVector(X,Y,Z+H*.5f),FVector(.35f,.35f,H/100.f)));
                // Vertical crossed photo cards give fir needles their silhouette and alpha cutout.
                if(Info->Biome!=5) for(int32 Tier=0;Tier<6;++Tier) for(int32 Cross=0;Cross<3;++Cross)
                {
                    const float Width=H*(.48f-Tier*.06f),CardHeight=Width*.9f;
                    const FVector P(X,Y,Z+H*(.3f+Tier*.115f));
                    const FRotator Rotation(90.f,Cross*60.f+I*31.f,0);
                    Leaves[Group]->AddInstance(FTransform(Rotation,P,FVector(CardHeight/100.f,Width/100.f,1)));
                }
            }
        }
        if(Info->Biome==1 || Info->Biome==6)
        {
            for(int32 I=0;I<22;++I)
            {
                const float A=I*2.39996f,R=Random.FRandRange(3100,6400),X=FMath::Cos(A)*R,Y=FMath::Sin(A)*R;
                Shape(Cone,FVector(X,Y,GroundZ(X,Y)+250),FVector(.8f,.8f,5.f),Glow)->ComponentTags.Add(TEXT("Detail"));
            }
        }
        if(Info->Biome==2 || Info->Biome==3 || Info->Biome==5)
        {
            const bool Lava=Info->Biome==2;
            UMaterialInstanceDynamic* Surface=ColorMaterial(this,Lava ? FLinearColor(1,.08f,.008f) : FLinearColor(.03f,.24f,.29f),Lava ? 1.5f : 0.f);
            Shape(Cube,FVector(Lava ? 5000.f : 0.f,0,Lava ? 0.f : -65.f),FVector(Lava ? 35.f : 180.f,180.f,.05f),Surface);
        }
        if(Info->Biome==7)
        {
            // Nested rotated cube frames form a tesseract-like gate, not a flat billboard.
            for(int32 Layer=0;Layer<4;++Layer)
            {
                USceneComponent* Group=MotionRoot(FVector(3000,0,1300+Layer*190),FRotator(Layer*22,Layer*31,Layer*17));
                const float R=460.f-Layer*65.f;
                for(int32 Axis=0;Axis<3;++Axis) for(int32 A=-1;A<=1;A+=2) for(int32 B=-1;B<=1;B+=2)
                {
                    FVector P(0),Scale(.07f);
                    P[(Axis+1)%3]=A*R;P[(Axis+2)%3]=B*R;Scale[Axis]=R*.02f;
                    Shape(Cube,P,Scale,Glow,Group);
                }
            }
            for(int32 I=0;I<16;++I)
            {
                const float A=I*2.39996f,R=Random.FRandRange(3200,6000);
                USceneComponent* Group=MotionRoot(FVector(FMath::Cos(A)*R,FMath::Sin(A)*R,Random.FRandRange(850,2100)));
                Shape(Cube,FVector::ZeroVector,FVector(1.4f,1.4f,1.4f),Stone,Group);
                Shape(Cube,FVector(0,0,95),FVector(1.45f,1.45f,.07f),Glow,Group);
            }
        }
        else if(Info->Biome==8)
        {
            USceneComponent* Atom=MotionRoot(FVector(2900,0,1500));
            Shape(Sphere,FVector::ZeroVector,FVector(2.f),Glow,Atom);
            for(int32 I=0;I<5;++I)
            {
                USceneComponent* Orbit=MotionRoot(FVector(2900,0,1500),FRotator(I*33,0,I*38));
                Ring(Orbit,FVector::ZeroVector,550.f,FRotator::ZeroRotator,8.f);
                Shape(Sphere,FVector(550,0,0),FVector(.65f),Glow,Orbit);
            }
            for(int32 I=0;I<6;++I) Ring(nullptr,FVector(1500,0,GroundZ(1500,0)+5),400.f+I*210.f,FRotator::ZeroRotator,3.f);
        }
        else if(Info->Biome==9 || Info->Biome==10)
        {
            const bool End=Info->Biome==10;
            USceneComponent* Eclipse=MotionRoot(FVector(3800,0,2400),FRotator(90,0,0));
            Ring(Eclipse,FVector::ZeroVector,End ? 850.f : 620.f,FRotator::ZeroRotator,25.f);
            Shape(Sphere,FVector::ZeroVector,FVector(End ? 15.f : 11.f),Dark,Eclipse);
            for(int32 I=0;I<20;++I)
            {
                const float A=I*2.39996f,R=Random.FRandRange(3000,5900);
                const FVector P(FMath::Cos(A)*R,FMath::Sin(A)*R,Random.FRandRange(650,1600));
                USceneComponent* Group=MotionRoot(P,FRotator(0,I*45.f,0));
                Shape(Cone,FVector::ZeroVector,FVector(2.4f,2.4f,-5.f),Stone,Group);
                Shape(Cube,FVector(0,0,250),FVector(2.4f,2.4f,.12f),Glow,Group);
            }
        }
        // Drifting motes make the dimensional worlds visibly alive, with no Niagara dependency.
        if(Info->Biome>=7) for(int32 I=0;I<26;++I)
        {
            const FVector P(Random.FRandRange(-2400,3600),Random.FRandRange(-2800,2800),Random.FRandRange(150,1600));
            UStaticMeshComponent* Mote=Shape(Sphere,P,FVector(.05f+Random.FRand()*.1f),Glow);
            Mote->SetCastShadow(false);Mote->ComponentTags.Add(TEXT("Detail"));Animated.Add(Mote);RestTransforms.Add(Mote->GetRelativeTransform());
        }
        if(Catalog)
        {
            const FNexoModelInfo* Model=Catalog->Model(Info->Dragon);
            if(Model)
            {
                USkeletalMesh* Mesh=LoadObject<USkeletalMesh>(nullptr,*Model->ObjectPath());
                if(Mesh)
                {
                    Companion=NewObject<USkeletalMeshComponent>(this);Companion->SetSkeletalMesh(Mesh);
                    Companion->SetCollisionEnabled(ECollisionEnabled::NoCollision);Keep(Companion);
                    Companion->SetRelativeLocation(FVector(600,-600,GroundZ(600,-600)));
                    Companion->SetRelativeRotation(FRotator(0,160,0));
                    if(UAnimSequence* Idle=LoadObject<UAnimSequence>(nullptr,*Model->AnimationPath(TEXT("Idle")))) Companion->PlayAnimation(Idle,true);
                }
                else bAssetsMissing=true;
            }
        }
    }
    if(HasAuthority())
    {
        const int32 Count=3+(Info->Biome==10 ? 1 : 0);
        Enemies.SetNum(Count);
        for(int32 I=0;I<Count;++I)
        {
            FVector P=I<3 ? GetAnchorLocation(I)+FVector(0,230,0) : GetPortalLocation()+FVector(-350,0,0);
            P.Z=GroundZ(P.X,P.Y)+(I<3 ? 89.f : 131.f);
            const FTransform Spawn(FRotator::ZeroRotator,P);
            ANexoEnemy* Enemy=GetWorld()->SpawnActorDeferred<ANexoEnemy>(ANexoEnemy::StaticClass(),Spawn,this,nullptr,ESpawnActorCollisionHandlingMethod::AdjustIfPossibleButAlwaysSpawn);
            if(!Enemy) continue;
            Enemy->bBoss=I==3;Enemy->Health=I==3 ? 300.f : 70.f;Enemy->Home=P;
            UGameplayStatics::FinishSpawningActor(Enemy,Spawn);Enemies[I]=Enemy;
        }
    }
    ApplyQuality();
}
void ANexoWorldDirector::ApplyQuality()
{
    const UNexoGameInstance* Catalog=Cast<UNexoGameInstance>(GetGameInstance());
    const int32 Quality=Catalog ? Catalog->Quality : 1;
    for(int32 I=0;I<Generated.Num();++I)
    {
        USceneComponent* Component=Generated[I];if(!IsValid(Component)) continue;
        if(Component->ComponentHasTag(TEXT("FoliageGroup"))) Component->SetVisibility(Quality>0 || Component->ComponentHasTag(TEXT("LowDetailKeep")),true);
        else if(Component->ComponentHasTag(TEXT("Detail"))) Component->SetVisibility(Quality>0 || I%3==0,true);
        if(UInstancedStaticMeshComponent* Instances=Cast<UInstancedStaticMeshComponent>(Component)) Instances->SetCullDistances(0,Quality==0 ? 6000 : 10000);
        if(USkeletalMeshComponent* Mesh=Cast<USkeletalMeshComponent>(Component)) Mesh->GlobalAnimRateScale=Catalog && Catalog->bReducedMotion ? 0.f : 1.f;
        if(UStaticMeshComponent* Mesh=Cast<UStaticMeshComponent>(Component)) Mesh->SetCastShadow(Quality>0 && !Animated.Contains(Mesh));
        if(UDirectionalLightComponent* Light=Cast<UDirectionalLightComponent>(Component)) Light->SetCastShadows(Quality>0);
        if(USkyLightComponent* Sky=Cast<USkyLightComponent>(Component)){Sky->bRealTimeCapture=Quality>0;Sky->MarkRenderStateDirty();}
        if(UExponentialHeightFogComponent* Fog=Cast<UExponentialHeightFogComponent>(Component)) Fog->SetVolumetricFog(Quality>0);
    }
}
void ANexoWorldDirector::Tick(float Delta)
{
    Super::Tick(Delta);
    const UNexoGameInstance* Catalog=Cast<UNexoGameInstance>(GetGameInstance());
    const bool Still=Catalog && Catalog->bReducedMotion;
    if(!Still) VisualTime+=FMath::Clamp(Delta,0.f,.1f);
    for(int32 I=0;I<MotionRoots.Num();++I)
    {
        USceneComponent* Group=MotionRoots[I];if(!IsValid(Group)) continue;
        const FTransform& Rest=MotionRest[I];
        Group->SetRelativeLocation(Rest.GetLocation()+FVector(0,0,Still ? 0.f : FMath::Sin(VisualTime*.6f+I)*65.f));
        Group->SetRelativeRotation(Rest.Rotator()+FRotator(Still ? 0.f : VisualTime*(I%2 ? 8.f : -6.f),Still ? 0.f : VisualTime*13.f,Still ? 0.f : VisualTime*4.f));
    }
    for(int32 I=0;I<Animated.Num();++I)
    {
        if(!IsValid(Animated[I])) continue;
        const FTransform& Rest=RestTransforms[I];
        Animated[I]->SetRelativeLocation(Rest.GetLocation()+FVector(Still ? 0.f : FMath::Sin(VisualTime*.4f+I)*75.f,0,Still ? 0.f : FMath::Sin(VisualTime*.9f+I)*90.f));
    }
    const FNexoWorldInfo* Info=GetWorldInfo();
    const APlayerController* PC=GetWorld()->GetFirstPlayerController();
    const ANexoPlayerState* State=PC ? PC->GetPlayerState<ANexoPlayerState>() : nullptr;
    if(Info && State)
    {
        const FNexoProgress P=State->GetProgress(Info->Id);
        if(P.bClaimed && !bChestOpened && IsValid(RewardChest))
        {
            const FNexoModelInfo* Chest=Catalog ? Catalog->Model(TEXT("prop-chest")) : nullptr;
            if(Chest) if(UAnimSequence* Open=LoadObject<UAnimSequence>(nullptr,*Chest->AnimationPath(TEXT("Open")))) RewardChest->PlayAnimation(Open,false);
            bChestOpened=true;
        }
        for(int32 I=0;I<AnchorMeshes.Num();++I)
        {
            if(!IsValid(AnchorMeshes[I])) continue;
            const float Scale=(P.Anchors&(1<<I)) ? .7f : 1.f;
            AnchorMeshes[I]->SetRelativeScale3D(FVector(.55f,.55f,1.45f)*Scale);
        }
    }
}
void ANexoWorldDirector::ApplyAreaEffect(ANexoCharacter* Caster,const FNexoAbilityInfo& Skill)
{
    if(!HasAuthority() || !IsValid(Caster) || Caster->Health<=0) return;
    float Damage=0,Radius=550,Root=0,Push=0;
    switch(Skill.Mode)
    {
    case 0: Damage=40;break;
    case 1: Damage=28;Radius=700;Push=450;break;
    case 2: return;
    case 3: Damage=20;Root=4;break;
    case 4: return;
    case 5: Damage=32;Radius=700;break;
    case 6: Damage=30;Radius=450;break;
    case 7: Damage=25;Radius=750;Root=1;break;
    case 8: Damage=55;Radius=550;Push=250;break;
    default: return;
    }
    for(ANexoEnemy* Enemy:Enemies)
    {
        if(!IsValid(Enemy) || !Enemy->IsAlive() || FVector::DistSquared(Enemy->GetActorLocation(),Caster->GetActorLocation())>Radius*Radius) continue;
        const FVector Direction=(Enemy->GetActorLocation()-Caster->GetActorLocation()).GetSafeNormal2D();
        Enemy->ReceiveAbility(Caster->GetController(),Damage,Root,Direction*Push+FVector(0,0,Push>0 ? 100.f : 0.f));
    }
}
void ANexoWorldDirector::SpawnAbilityVisual(const FVector& Location,const FNexoAbilityInfo& Skill)
{
    if(GetNetMode()==NM_DedicatedServer) return;
    const FTransform Transform(FRotator::ZeroRotator,Location);
    ANexoAbilityEffect* Effect=GetWorld()->SpawnActorDeferred<ANexoAbilityEffect>(ANexoAbilityEffect::StaticClass(),Transform,this,nullptr,ESpawnActorCollisionHandlingMethod::AlwaysSpawn);
    if(!Effect) return;
    Effect->Skill=Skill;
    const UNexoGameInstance* Catalog=Cast<UNexoGameInstance>(GetGameInstance());
    Effect->bReducedMotion=Catalog && Catalog->bReducedMotion;
    UGameplayStatics::FinishSpawningActor(Effect,Transform);
}
