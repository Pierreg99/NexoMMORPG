#pragma once
#include "CoreMinimal.h"
#include "Dom/JsonObject.h"
#include "NexoFlora.h"
class UMaterialInterface;
class UStaticMesh;
// Unreal adapter for the portable Worldscale flora: shared catalog parsing, runtime static mesh
// builds and the Y-up metre -> Z-up centimetre conversion.
namespace NexoWorldscale
{
    NexoFlora::Layout ReadLayout(const FJsonObject& Data, int32 Biome);
    TArray<NexoFlora::Entry> ReadKit(const FJsonObject& Data, const FString& WorldId, const FLinearColor& Accent);
    FVector ToUnreal(const NexoFlora::Vec3& P);
    FTransform InstanceTransform(const NexoFlora::Instance& Instance, const NexoFlora::Entry& Entry);
    UStaticMesh* BuildMesh(UObject* Outer, const NexoFlora::Model& Model, UMaterialInterface* Primary, UMaterialInterface* Canopy);
    TArray<float> Numbers(const FJsonObject& Data, const FString& Field);
}
