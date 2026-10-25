#include "NexoSuperpowers.h"

namespace
{
    float Field(const FJsonObject& Row,const TCHAR* Key,float Fallback)
    {
        double V=0;bool bFlag=false;
        if(Row.TryGetNumberField(Key,V) && FMath::IsFinite(V))return float(V);
        if(Row.TryGetBoolField(Key,bFlag))return bFlag ? 1.f : 0.f;
        return Fallback;
    }
}
namespace NexoSuperpowers
{
    bool ReadCatalog(const FJsonObject& Data,FNexoSuperpowers& Out,FString& Error)
    {
        Out=FNexoSuperpowers();
        const TSharedPtr<FJsonObject>* Eye=nullptr;const TSharedPtr<FJsonObject>* Traversal=nullptr;const TSharedPtr<FJsonObject>* Overdrive=nullptr;
        if(Data.TryGetObjectField(TEXT("eye"),Eye))
        {
            FNexoEyeTuning& E=Out.Eye;const FJsonObject& R=**Eye;
            E.Duration=FMath::Max(.1f,Field(R,TEXT("duration"),E.Duration));E.Cooldown=FMath::Max(0.f,Field(R,TEXT("cooldown"),E.Cooldown));
            E.Range=FMath::Max(0.f,Field(R,TEXT("range"),E.Range));E.EnergyPerSecond=FMath::Max(0.f,Field(R,TEXT("energyPerSecond"),E.EnergyPerSecond));
            E.RechargePerSecond=FMath::Max(0.f,Field(R,TEXT("rechargePerSecond"),E.RechargePerSecond));
        }
        else Error+=TEXT("superpowers.json: eye fehlt. ");
        if(Data.TryGetObjectField(TEXT("traversal"),Traversal))
        {
            FNexoTraversalTuning& T=Out.Traversal;const FJsonObject& R=**Traversal;
            T.DoubleJump=Field(R,TEXT("doubleJump"),0.f);T.AirDash=Field(R,TEXT("airDash"),0.f);T.GlideFall=Field(R,TEXT("glideFall"),0.f);
            T.GlideSpeed=Field(R,TEXT("glideSpeed"),0.f);T.FlightSpeed=Field(R,TEXT("flightSpeed"),0.f);
        }
        if(Data.TryGetObjectField(TEXT("overdrive"),Overdrive))
        {
            FNexoOverdriveTuning& O=Out.Overdrive;const FJsonObject& R=**Overdrive;
            O.ChargePerDamage=FMath::Max(0.f,Field(R,TEXT("chargePerDamage"),O.ChargePerDamage));O.ChargePerKill=FMath::Max(0.f,Field(R,TEXT("chargePerKill"),O.ChargePerKill));
            O.Max=FMath::Max(1.f,Field(R,TEXT("max"),O.Max));
        }
        const TArray<TSharedPtr<FJsonValue>>* Rows=nullptr;
        if(Data.TryGetArrayField(TEXT("ultimates"),Rows))for(const TSharedPtr<FJsonValue>& Value:*Rows)
        {
            const TSharedPtr<FJsonObject> Row=Value->AsObject();if(!Row.IsValid())continue;
            FNexoUltimate U;if(!Row->TryGetStringField(TEXT("id"),U.Id))continue;
            Row->TryGetStringField(TEXT("name"),U.Name);Row->TryGetStringField(TEXT("text"),U.Text);
            U.Cost=FMath::Max(0.f,Field(*Row,TEXT("cost"),U.Cost));U.Radius=FMath::Max(0.f,Field(*Row,TEXT("radius"),U.Radius));
            U.Duration=FMath::Max(0.f,Field(*Row,TEXT("duration"),U.Duration));U.Damage=FMath::Max(0.f,Field(*Row,TEXT("damage"),U.Damage));
            FString Hex;if(Row->TryGetStringField(TEXT("color"),Hex))U.Color=FLinearColor(FColor::FromHex(Hex));
            Out.Ultimates.Add(U);
        }
        if(Out.Ultimates.IsEmpty())Error+=TEXT("superpowers.json: keine Ultimates. ");
        Out.bLoaded=Eye!=nullptr && !Out.Ultimates.IsEmpty();
        return Out.bLoaded;
    }
}
