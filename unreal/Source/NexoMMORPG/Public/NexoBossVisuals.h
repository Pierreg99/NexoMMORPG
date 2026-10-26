#pragma once
#include "CoreMinimal.h"
#include "Components/SceneComponent.h"
#include "ProceduralMeshComponent.h"
#include "NexoDreadDragon.h"
#include "NexoWarden.h"
#include "NexoBossVisuals.generated.h"
class UMaterialInstanceDynamic;
struct FNexoDragonSpecies;

// Unreal visuals for the portable procedural bosses (NexoDreadDragon.h, NexoWarden.h). Godot (x, up, z)
// metres facing +Z map to component space facing +X: (z, -x, up) * 100. Materials come from
// Tools/import_assets.py (M_NexoCreature vertex-coloured PBR, M_NexoFlame, M_NexoGlow) with M_NexoPBR and
// the engine's basic shape material as fallbacks.
namespace NexoBossVisuals
{
    FVector ToComponent(const NexoProcedural::V3& P, double Scale = 1.);
    FVector ToComponentDirection(const NexoProcedural::V3& N);
    FQuat ToComponent(const NexoProcedural::Quat& Q);
    NexoProcedural::V3 FromComponent(const FVector& P);
    FLinearColor Hex(const FString& Value, const FLinearColor& Fallback);
    // Vertex-coloured creature material (BaseColor = VertexColor^2.2 * Tint, EmissiveColor * VertexColor.A).
    // Without M_NexoCreature the M_NexoPBR fallback ignores vertex colours and shows Fallback (or Tint).
    UMaterialInstanceDynamic* Creature(UObject* Owner, const FLinearColor& Tint, float Metallic, float Roughness, const FLinearColor& Fallback = FLinearColor::Transparent);
    UMaterialInstanceDynamic* Glow(UObject* Owner, const FLinearColor& Color, float Energy);
}

// The dread dragon: a skinned procedural mesh, CPU-skinned every rendered frame from the portable rig.
// Clips Idle, Walk, Run, Fly, Attack_A, Hit (flinch) and Death; the head watches the local player,
// Breathe() opens the jaws on a cone of fire. Feet at the component origin, about 2.4 m tall at scale 1.
UCLASS(ClassGroup=(Nexo), meta=(BlueprintSpawnableComponent))
class NEXOMMORPG_API UNexoDreadDragonComponent : public UProceduralMeshComponent
{
    GENERATED_BODY()
public:
    UNexoDreadDragonComponent();
    // Tier 0 is the far/mobile mesh, 1 the close one; elder is the boss form (crown, larger horns, torn wings).
    void Setup(const FNexoDragonSpecies& Species, bool bElder, int32 Tier);
    void PlayClip(const FString& Clip);
    void Breathe(float Seconds);
    void Flare(float Seconds);
    void SetRage(bool bOn);
    FVector MouthLocation() const;
    FVector MouthDirection() const;
    virtual void TickComponent(float Delta, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;
    virtual void OnComponentDestroyed(bool bDestroyingHierarchy) override;
private:
    void Refresh();
    void UpdateFlames();
    const NexoDreadDragon::Meshes* Source = nullptr;
    NexoDreadDragon::State Motion;
    NexoDreadDragon::Pose Current;
    UPROPERTY() TObjectPtr<UMaterialInstanceDynamic> HideMaterial;
    UPROPERTY() TObjectPtr<UMaterialInstanceDynamic> MembraneMaterial;
    UPROPERTY() TObjectPtr<UMaterialInstanceDynamic> EyeMaterial;
    UPROPERTY() TArray<TObjectPtr<UMaterialInstanceDynamic>> FlameMaterials;
    UPROPERTY() TObjectPtr<UProceduralMeshComponent> Flames;
    FLinearColor BreathColor = FLinearColor(1.f, .14f, .01f);
    TArray<FVector> Positions, Normals;
    std::vector<NexoProcedural::V3> Skinned, SkinnedNormals;
    double Time = 0., ClipStart = 0., HitAt = -10., FlareUntil = -10., BreathStart = -10., BreathUntil = -10.;
    int32 Frame = 0;
};

// The Nexus Warden: armor parts as procedural meshes on a joint hierarchy (one component per joint),
// posed by the portable clips Idle, Walk, Run, Attack_A, Hit and Death; the helm watches the local player.
// Feet at the component origin, about 2.7 m tall at scale 1.
UCLASS(ClassGroup=(Nexo), meta=(BlueprintSpawnableComponent))
class NEXOMMORPG_API UNexoWardenComponent : public USceneComponent
{
    GENERATED_BODY()
public:
    UNexoWardenComponent();
    // The boss wears horns, spikes, black plate and a crimson cape; guards wear steel with the region accent.
    void Setup(bool bBoss, const FLinearColor& Accent, int32 Tier);
    void PlayClip(const FString& Clip);
    void SetRage(bool bOn);
    virtual void TickComponent(float Delta, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction) override;
    virtual void OnComponentDestroyed(bool bDestroyingHierarchy) override;
private:
    void Refresh();
    UPROPERTY() TArray<TObjectPtr<UProceduralMeshComponent>> JointMeshes;
    UPROPERTY() TObjectPtr<UMaterialInstanceDynamic> VisorMaterial;
    NexoWarden::State Motion;
    FLinearColor Accent = FLinearColor(1.f, .04f, .06f);
    double Time = 0., ClipStart = 0., HitAt = -10.;
};
