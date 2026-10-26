#include "NexoDragonFlight.h"
#include "NexoBossVisuals.h"
#include "NexoGameInstance.h"
#include "Animation/AnimSequence.h"
#include "Components/SceneComponent.h"
#include "Components/SkeletalMeshComponent.h"
#include "GameFramework/Actor.h"

namespace
{
    float Field(const FJsonObject& Row,const TCHAR* Key,float Fallback)
    { double V=0; return Row.TryGetNumberField(Key,V) && FMath::IsFinite(V) ? float(V) : Fallback; }
}
namespace NexoDragonFlight
{
    bool ReadCatalog(const FJsonObject& Data,FNexoDragonCatalog& Out,FString& Error)
    {
        Out=FNexoDragonCatalog();
        const TArray<TSharedPtr<FJsonValue>>* Rows=nullptr;
        if(!Data.TryGetArrayField(TEXT("species"),Rows)){Error+=TEXT("Katalog fehlt: species. ");return false;}
        for(const TSharedPtr<FJsonValue>& Value:*Rows)
        {
            const TSharedPtr<FJsonObject> Row=Value->AsObject();if(!Row.IsValid())continue;
            FNexoDragonSpecies S;if(!Row->TryGetStringField(TEXT("id"),S.Id))continue;
            Row->TryGetStringField(TEXT("name"),S.Name);Row->TryGetStringField(TEXT("element"),S.Element);Row->TryGetStringField(TEXT("breath"),S.Breath);
            S.Scale=FMath::Clamp(Field(*Row,TEXT("scale"),1.f),.1f,20.f);S.FlightSpeed=Field(*Row,TEXT("flightSpeed"),S.FlightSpeed);
            S.CruiseAltitude=Field(*Row,TEXT("cruiseAltitude"),S.CruiseAltitude);
            const TSharedPtr<FJsonObject>* Look=nullptr;
            if(Row->TryGetObjectField(TEXT("look"),Look))
            {
                (*Look)->TryGetStringField(TEXT("hide"),S.Hide);(*Look)->TryGetStringField(TEXT("belly"),S.Belly);
                (*Look)->TryGetStringField(TEXT("membrane"),S.Membrane);S.Ember=FMath::Clamp(Field(**Look,TEXT("ember"),S.Ember),0.f,2.f);
            }
            Out.Species.Add(S);
        }
        const TSharedPtr<FJsonObject>* Flights=nullptr;const TArray<TSharedPtr<FJsonValue>>* PerRegion=nullptr;
        if(Data.TryGetObjectField(TEXT("flights"),Flights) && (*Flights)->TryGetArrayField(TEXT("perRegion"),PerRegion))
            for(const TSharedPtr<FJsonValue>& V:*PerRegion)Out.FlightsPerRegion.Add(FMath::Clamp(int32(V->AsNumber()),0,32));
        const TSharedPtr<FJsonObject>* Tyrant=nullptr;
        if(Data.TryGetObjectField(TEXT("tyrant"),Tyrant))
        {
            FNexoTyrantTuning& T=Out.Tyrant;const FJsonObject& R=**Tyrant;
            T.Scale=Field(R,TEXT("scale"),T.Scale);T.HealthBase=Field(R,TEXT("healthBase"),T.HealthBase);T.HealthPerRegion=Field(R,TEXT("healthPerRegion"),T.HealthPerRegion);
            T.BreathDamage=Field(R,TEXT("breathDamage"),T.BreathDamage);T.SlamDamage=Field(R,TEXT("slamDamage"),T.SlamDamage);T.BiteDamage=Field(R,TEXT("biteDamage"),T.BiteDamage);
            T.EnrageBelow=FMath::Clamp(Field(R,TEXT("enrageBelow"),T.EnrageBelow),0.f,1.f);
            T.RewardGold=int32(Field(R,TEXT("rewardGold"),float(T.RewardGold)));T.RewardXp=int32(Field(R,TEXT("rewardXp"),float(T.RewardXp)));
        }
        const TSharedPtr<FJsonObject>* Riding=nullptr;
        if(Data.TryGetObjectField(TEXT("riding"),Riding))
        {
            FNexoDragonRiding& R=Out.Riding;
            R.Speed=Field(**Riding,TEXT("speed"),R.Speed);R.Boost=Field(**Riding,TEXT("boost"),R.Boost);R.Climb=Field(**Riding,TEXT("climb"),R.Climb);R.Ceiling=Field(**Riding,TEXT("ceiling"),R.Ceiling);
        }
        if(Out.FlightsPerRegion.Num()!=12)Error+=TEXT("dragons.json: flights.perRegion braucht 12 Werte. ");
        Out.bLoaded=Out.Species.Num()>0;
        return Out.bLoaded;
    }
}
UNexoDragonFlightComponent::UNexoDragonFlightComponent(){PrimaryComponentTick.bCanEverTick=true;}
void UNexoDragonFlightComponent::Configure(USceneComponent* InTarget,const FVector& PerchCm,int32 InWorldIndex,float CenterGroundCm,float ExplorableRadiusMetres,UAnimSequence* InFly,UAnimSequence* InIdle)
{
    Target=InTarget ? InTarget : (GetOwner() ? GetOwner()->GetRootComponent() : nullptr);
    Perch={PerchCm.X*.01,PerchCm.Z*.01,PerchCm.Y*.01};WorldIndex=InWorldIndex;CenterGround=CenterGroundCm*.01;Radius=ExplorableRadiusMetres;
    FlyClip=InFly;IdleClip=InIdle;bConfigured=Target!=nullptr;bWasAirborne=false;Roll=0.f;
    if(Target)Yaw=Target->GetRelativeRotation().Yaw;
}
void UNexoDragonFlightComponent::TickComponent(float Delta,ELevelTick TickType,FActorComponentTickFunction* ThisTickFunction)
{
    Super::TickComponent(Delta,TickType,ThisTickFunction);
    if(!bConfigured || !IsValid(Target))return;
    const UNexoGameInstance* GI=GetWorld() ? GetWorld()->GetGameInstance<UNexoGameInstance>() : nullptr;
    Clock+=FMath::Clamp(Delta,0.f,.1f);
    if(GI && GI->bReducedMotion)return;
    const NexoDragonFlight::FSample S=NexoDragonFlight::Sample(Clock,WorldIndex,Perch,CenterGround,Radius);
    const FVector At=NexoDragonFlight::ToUnreal(S.Position),Heading=At-Target->GetRelativeLocation();
    Phase=S.Phase;
    float TurnSign=0.f;
    if(S.bAirborne && Heading.Size2D()>.1f)
    {
        const float Desired=FMath::RadiansToDegrees(FMath::Atan2(Heading.Y,Heading.X));
        const float Step=FMath::FindDeltaAngleDegrees(Yaw,Desired)*.2f;
        TurnSign=FMath::Sign(Step);Yaw+=Step;
    }
    // Banks into the circuit (sign follows the turn); level while perched, taking off and landing.
    Roll=FMath::Lerp(Roll,float(FMath::RadiansToDegrees(S.BankTarget))*TurnSign,.05f);
    Target->SetRelativeLocationAndRotation(At,FRotator(0.f,Yaw,Roll));
    if(S.bAirborne!=bWasAirborne)
    {
        bWasAirborne=S.bAirborne;
        if(USkeletalMeshComponent* Mesh=Cast<USkeletalMeshComponent>(Target))
        {
            if(UAnimSequence* Clip=S.bAirborne ? FlyClip.Get() : IdleClip.Get())Mesh->PlayAnimation(Clip,true);
        }
        else if(UNexoDreadDragonComponent* Dragon=Cast<UNexoDreadDragonComponent>(Target))Dragon->PlayClip(S.bAirborne ? TEXT("Fly") : TEXT("Idle"));
    }
}
