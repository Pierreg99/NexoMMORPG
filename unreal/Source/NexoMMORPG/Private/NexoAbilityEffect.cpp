#include "NexoAbilityEffect.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"

ANexoAbilityEffect::ANexoAbilityEffect()
{
    PrimaryActorTick.bCanEverTick = true;
    SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Root")));
    bReplicates = false;
}
void ANexoAbilityEffect::BeginPlay()
{
    Super::BeginPlay();
    SetLifeSpan(FMath::Clamp(Skill.Duration,.1f,5.f));
    UMaterialInterface* Parent = LoadObject<UMaterialInterface>(nullptr,TEXT("/Game/Nexo/Materials/M_NexoGlow.M_NexoGlow"));
    if(!Parent) Parent = LoadObject<UMaterialInterface>(nullptr,TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
    EffectMaterial = UMaterialInstanceDynamic::Create(Parent,this);
    if(EffectMaterial)
    {
        EffectMaterial->SetVectorParameterValue(TEXT("BaseColor"),Skill.Color);
        EffectMaterial->SetVectorParameterValue(TEXT("EmissiveColor"),Skill.Color*2.f);
    }
    UStaticMesh* Sphere = LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Sphere.Sphere"));
    UStaticMesh* Cube = LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Cube.Cube"));
    const int32 Count = bReducedMotion ? 1 : (Skill.Mode == 2 ? 1 : 12);
    for(int32 I=0;I<Count;++I)
    {
        UStaticMeshComponent* Part = NewObject<UStaticMeshComponent>(this);
        Part->SetupAttachment(RootComponent);
        Part->SetStaticMesh((Skill.Mode==3 || Skill.Mode==6) ? Cube : Sphere);
        Part->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Part->SetCastShadow(false);
        if(EffectMaterial) Part->SetMaterial(0,EffectMaterial);
        Part->RegisterComponent();
        Parts.Add(Part);
    }
}
void ANexoAbilityEffect::Tick(float Delta)
{
    Super::Tick(Delta);
    Elapsed += FMath::Max(0.f,Delta);
    const float P = FMath::Clamp(Elapsed/FMath::Max(.1f,Skill.Duration),0.f,1.f);
    if(EffectMaterial) EffectMaterial->SetVectorParameterValue(TEXT("EmissiveColor"),Skill.Color*(.15f+2.5f*(1.f-P)));
    for(int32 I=0;I<Parts.Num();++I)
    {
        if(Skill.Mode==2)
        {
            Parts[I]->SetRelativeLocation(FVector(0,0,80));
            Parts[I]->SetRelativeScale3D(FVector(2.1f));
            continue;
        }
        const float A = I*2.f*PI/FMath::Max(1,Parts.Num()) + (bReducedMotion ? 0.f : P*2.f);
        const float Radius = bReducedMotion ? 90.f : 60.f+P*(Skill.Mode==1 ? 650.f : 460.f);
        const float Height = Skill.Mode==3 ? P*180.f : 35.f+FMath::Sin(P*PI)*100.f;
        Parts[I]->SetRelativeLocation(FVector(FMath::Cos(A)*Radius,FMath::Sin(A)*Radius,Height));
        Parts[I]->SetRelativeRotation(FRotator(P*120.f,I*30.f,P*90.f));
        Parts[I]->SetRelativeScale3D(Skill.Mode==3 ? FVector(.18f,.18f,.5f+P) : FVector(.13f+(1.f-P)*.25f));
    }
}
