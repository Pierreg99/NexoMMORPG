#include "NexoBossVisuals.h"
#include "NexoDragonFlight.h"
#include "Camera/PlayerCameraManager.h"
#include "Engine/World.h"
#include "GameFramework/Pawn.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"

namespace NexoBossVisuals
{
    FVector ToComponent(const NexoProcedural::V3& P, double Scale)
    {
        // Godot (x, up, z) metres facing +Z -> Unreal (forward X, right Y, up Z) centimetres facing +X.
        return FVector(P.Z, -P.X, P.Y) * (100. * Scale);
    }
    FVector ToComponentDirection(const NexoProcedural::V3& N) { return FVector(N.Z, -N.X, N.Y); }
    FQuat ToComponent(const NexoProcedural::Quat& Q)
    {
        // The axis map mirrors handedness, so the rotation axis maps along and the angle flips sign.
        return FQuat(-Q.Z, Q.X, -Q.Y, Q.W);
    }
    NexoProcedural::V3 FromComponent(const FVector& P) { return {-P.Y * .01, P.Z * .01, P.X * .01}; }
    FLinearColor Hex(const FString& Value, const FLinearColor& Fallback)
    {
        return Value.IsEmpty() ? Fallback : FLinearColor(FColor::FromHex(Value));
    }
    UMaterialInstanceDynamic* Creature(UObject* Owner, const FLinearColor& Tint, float Metallic, float Roughness, const FLinearColor& Fallback)
    {
        UMaterialInterface* Parent = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Nexo/Materials/M_NexoCreature.M_NexoCreature"));
        const bool bVertexColored = Parent != nullptr;
        if (!Parent) Parent = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Nexo/Materials/M_NexoPBR.M_NexoPBR"));
        if (!Parent) Parent = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
        UMaterialInstanceDynamic* Material = Parent ? UMaterialInstanceDynamic::Create(Parent, Owner) : nullptr;
        if (!Material) return nullptr;
        Material->SetVectorParameterValue(TEXT("Tint"), Tint);
        Material->SetVectorParameterValue(TEXT("BaseColor"), bVertexColored || Fallback.A <= 0.f ? Tint : Fallback);
        Material->SetVectorParameterValue(TEXT("EmissiveColor"), FLinearColor::Black);
        Material->SetScalarParameterValue(TEXT("Metallic"), Metallic);
        Material->SetScalarParameterValue(TEXT("Roughness"), Roughness);
        return Material;
    }
    UMaterialInstanceDynamic* Glow(UObject* Owner, const FLinearColor& Color, float Energy)
    {
        UMaterialInterface* Parent = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Nexo/Materials/M_NexoGlow.M_NexoGlow"));
        if (!Parent) Parent = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
        UMaterialInstanceDynamic* Material = Parent ? UMaterialInstanceDynamic::Create(Parent, Owner) : nullptr;
        if (!Material) return nullptr;
        Material->SetVectorParameterValue(TEXT("BaseColor"), Color);
        Material->SetVectorParameterValue(TEXT("EmissiveColor"), Color * Energy);
        return Material;
    }
    // Linear colours are stored gamma-encoded (8-bit vertex colours band in the darks); M_NexoCreature decodes.
    FLinearColor Encode(const NexoProcedural::Rgba& C, double Alpha)
    {
        const auto G = [](double V) { return float(FMath::Pow(FMath::Clamp(V, 0., 1.), 1. / 2.2)); };
        return FLinearColor(G(C.R), G(C.G), G(C.B), float(FMath::Clamp(Alpha, 0., 1.)));
    }
    void Section(UProceduralMeshComponent* Mesh, int32 Index, const NexoProcedural::Surface& Surface, double Scale, TFunctionRef<FLinearColor(const NexoProcedural::Vertex&)> Color)
    {
        TArray<FVector> Positions, Normals;
        TArray<FVector2D> UV;
        TArray<FLinearColor> Colors;
        TArray<int32> Triangles;
        Positions.Reserve(Surface.Vertices.size());
        for (const NexoProcedural::Vertex& V : Surface.Vertices)
        {
            Positions.Add(ToComponent(V.P, Scale));
            Normals.Add(ToComponentDirection(V.N));
            UV.Add(FVector2D(V.U, V.V));
            Colors.Add(Color(V));
        }
        // Godot's winding under the mirrored axis map already gives cross(B - A, C - A) along the normal.
        Triangles.Append(Surface.Indices.data(), int32(Surface.Indices.size()));
        Mesh->CreateMeshSection_LinearColor(Index, Positions, Triangles, Normals, UV, Colors, TArray<FProcMeshTangent>(), false);
    }
}

using namespace NexoBossVisuals;

// ---------------------------------------------------------------- dread dragon

UNexoDreadDragonComponent::UNexoDreadDragonComponent()
{
    PrimaryComponentTick.bCanEverTick = true;
    SetCollisionEnabled(ECollisionEnabled::NoCollision);
    // Wings and the tail sweep well outside the posed bounds between refreshes.
    BoundsScale = 1.6f;
}

void UNexoDreadDragonComponent::Setup(const FNexoDragonSpecies& Species, bool bElder, int32 Tier)
{
    Source = &NexoDreadDragon::Shared(Tier, bElder);
    BreathColor = Hex(Species.Breath, FLinearColor(1.f, .14f, .01f));
    const FLinearColor HideColor = Hex(Species.Hide, FLinearColor(.01f, .007f, .007f));
    const FLinearColor BellyColor = Hex(Species.Belly, FLinearColor(.07f, .04f, .03f));
    const FLinearColor MembraneColor = Hex(Species.Membrane, FLinearColor(.04f, .006f, .005f));
    NexoDreadDragon::Look Palette;
    Palette.Hide = {HideColor.R, HideColor.G, HideColor.B, 1};
    Palette.Belly = {BellyColor.R, BellyColor.G, BellyColor.B, 1};
    Palette.Membrane = {MembraneColor.R, MembraneColor.G, MembraneColor.B, 1};
    Palette.Mouth = {.07, .003, .004, 1};
    Motion = NexoDreadDragon::State();
    Motion.BaseEmber = Species.Ember + (bElder ? .15 : 0.);
    ClearAllMeshSections();
    const double Size = NexoDreadDragon::Size;
    NexoBossVisuals::Section(this, 0, Source->Hide, Size, [&Palette](const NexoProcedural::Vertex& V) { const NexoProcedural::Rgba C = NexoDreadDragon::BakeHide(V.C, Palette); return Encode(C, C.A); });
    NexoBossVisuals::Section(this, 1, Source->Horn, Size, [](const NexoProcedural::Vertex& V) { return Encode(V.C, 0.); });
    NexoBossVisuals::Section(this, 2, Source->Membrane, Size, [&Palette](const NexoProcedural::Vertex&) { return Encode(Palette.Membrane, .25); });
    NexoBossVisuals::Section(this, 3, Source->Eye, Size, [](const NexoProcedural::Vertex&) { return FLinearColor::White; });
    HideMaterial = Creature(this, FLinearColor::White, .05f, .55f, HideColor);
    MembraneMaterial = Creature(this, FLinearColor::White, 0.f, .62f, MembraneColor);
    EyeMaterial = Glow(this, BreathColor, 2.6f);
    SetMaterial(0, HideMaterial);
    SetMaterial(1, Creature(this, FLinearColor::White, .1f, .42f, FLinearColor(.11f, .09f, .08f)));
    SetMaterial(2, MembraneMaterial);
    SetMaterial(3, EyeMaterial);
    // Two cones of fire for Breathe(), hidden until then.
    if (!Flames)
    {
        Flames = NewObject<UProceduralMeshComponent>(GetOwner() ? static_cast<UObject*>(GetOwner()) : static_cast<UObject*>(this));
        Flames->SetupAttachment(this);
        Flames->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        Flames->SetCastShadow(false);
        Flames->RegisterComponent();
    }
    FlameMaterials.Reset();
    UMaterialInterface* Fire = LoadObject<UMaterialInterface>(nullptr, TEXT("/Game/Nexo/Materials/M_NexoFlame.M_NexoFlame"));
    for (int32 Layer = 0; Layer < 2; ++Layer)
    {
        const NexoProcedural::Surface Cone = Layer == 0 ? NexoDreadDragon::Flame(7., .14, 1.6) : NexoDreadDragon::Flame(5.5, .07, .75);
        NexoBossVisuals::Section(Flames, Layer, Cone, Size, [](const NexoProcedural::Vertex& V) { return FLinearColor(1.f, 1.f, 1.f, float(V.C.A)); });
        UMaterialInstanceDynamic* Material = Fire ? UMaterialInstanceDynamic::Create(Fire, this) : Glow(this, BreathColor, 1.f);
        if (Material)
        {
            Material->SetVectorParameterValue(TEXT("EmissiveColor"), BreathColor * (Layer == 0 ? 2.5f : 4.f));
            Material->SetScalarParameterValue(TEXT("Speed"), Layer == 0 ? 5.f : 7.5f);
            Material->SetScalarParameterValue(TEXT("Life"), 0.f);
            FlameMaterials.Add(Material);
        }
        Flames->SetMaterial(Layer, Material);
    }
    Flames->SetVisibility(false);
    Time = 0.;
    ClipStart = 0.;
    Refresh();
}

void UNexoDreadDragonComponent::PlayClip(const FString& Clip)
{
    if (Clip == TEXT("Hit")) { HitAt = Time; return; }
    const NexoDreadDragon::Clip Next = NexoDreadDragon::ClipFromName(std::string(TCHAR_TO_UTF8(*Clip)));
    if (Next == Motion.Current) return;
    Motion.Current = Next;
    ClipStart = Time;
}

void UNexoDreadDragonComponent::Breathe(float Seconds)
{
    if (Time > BreathUntil) BreathStart = Time;
    BreathUntil = FMath::Max(BreathUntil, Time + Seconds);
    Flare(Seconds);
}

void UNexoDreadDragonComponent::Flare(float Seconds) { FlareUntil = Time + Seconds; }

void UNexoDreadDragonComponent::SetRage(bool bOn) { Motion.Rage = bOn; }

FVector UNexoDreadDragonComponent::MouthLocation() const
{
    if (Current.GlobalP.empty()) return GetComponentLocation();
    return GetComponentTransform().TransformPosition(ToComponent(NexoDreadDragon::MouthPosition(Current), NexoDreadDragon::Size));
}

FVector UNexoDreadDragonComponent::MouthDirection() const
{
    if (Current.GlobalQ.empty()) return GetForwardVector();
    return GetComponentTransform().TransformVectorNoScale(ToComponentDirection(NexoDreadDragon::MouthDirection(Current))).GetSafeNormal();
}

void UNexoDreadDragonComponent::TickComponent(float Delta, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
    Super::TickComponent(Delta, TickType, ThisTickFunction);
    if (!Source) return;
    const double Step = FMath::Clamp(double(Delta), 0., .1);
    Time += Step;
    // The head tracks the local traveler within 55 m: the turn spreads down the neck.
    double Yaw = 0., Pitch = 0.;
    const APawn* Traveler = UGameplayStatics::GetPlayerPawn(this, 0);
    if (Traveler && Motion.Current != NexoDreadDragon::Clip::Death)
    {
        const FVector Eye = Traveler->GetActorLocation() + FVector(0, 0, 60);
        if (FVector::Dist(Eye, GetComponentLocation()) < 5500.f)
        {
            const std::pair<double, double> Want = NexoDreadDragon::LookWant(FromComponent(GetComponentTransform().InverseTransformPosition(Eye)));
            Yaw = Want.first;
            Pitch = Want.second;
        }
    }
    const double Follow = FMath::Clamp(Step * 2.5, 0., 1.);
    Motion.LookYaw = FMath::Lerp(Motion.LookYaw, Yaw, Follow);
    Motion.LookPitch = FMath::Lerp(Motion.LookPitch, Pitch, Follow);
    // Far dragons pose every third frame; unseen ones twice a second.
    ++Frame;
    const APlayerController* Viewer = GetWorld() ? GetWorld()->GetFirstPlayerController() : nullptr;
    const bool bFar = Viewer && Viewer->PlayerCameraManager && FVector::Dist(Viewer->PlayerCameraManager->GetCameraLocation(), GetComponentLocation()) > 7000.f;
    if ((bFar && Frame % 3 != 0) || (!WasRecentlyRendered(.25f) && Frame % 30 != 0)) { UpdateFlames(); return; }
    Refresh();
    UpdateFlames();
}

void UNexoDreadDragonComponent::Refresh()
{
    Motion.Time = Time;
    Motion.ClipTime = Time - ClipStart;
    Motion.HitAge = Time - HitAt;
    Motion.Flaring = Time < FlareUntil;
    Current = NexoDreadDragon::Evaluate(Motion);
    const NexoProcedural::Surface* Surfaces[] = {&Source->Hide, &Source->Horn, &Source->Membrane, &Source->Eye};
    for (int32 Index = 0; Index < 4; ++Index)
    {
        NexoDreadDragon::Skin(*Surfaces[Index], Current, Skinned, SkinnedNormals);
        Positions.SetNumUninitialized(int32(Skinned.size()));
        Normals.SetNumUninitialized(int32(Skinned.size()));
        for (int32 I = 0; I < Positions.Num(); ++I)
        {
            Positions[I] = ToComponent(Skinned[I], NexoDreadDragon::Size);
            Normals[I] = ToComponentDirection(SkinnedNormals[I]);
        }
        UpdateMeshSection_LinearColor(Index, Positions, Normals, TArray<FVector2D>(), TArray<FLinearColor>(), TArray<FProcMeshTangent>());
    }
    const float Ember = float(Current.Ember);
    if (HideMaterial) HideMaterial->SetVectorParameterValue(TEXT("EmissiveColor"), BreathColor * (.05f + Ember * .45f));
    if (MembraneMaterial) MembraneMaterial->SetVectorParameterValue(TEXT("EmissiveColor"), BreathColor * (Ember * .3f));
    if (EyeMaterial) EyeMaterial->SetVectorParameterValue(TEXT("EmissiveColor"), BreathColor * float(Current.EyeGlow));
}

void UNexoDreadDragonComponent::UpdateFlames()
{
    if (!Flames || Current.GlobalQ.empty()) return;
    const double Life = Time < BreathUntil ? FMath::Clamp((Time - BreathStart) / .12, 0., 1.) : FMath::Clamp(1. - (Time - BreathUntil) / .25, 0., 1.);
    Flames->SetVisibility(Life > .001);
    if (Life <= .001) return;
    // Out of the open jaws and a little downward; the cone grows to full length over .3 s.
    const int32 Head = NexoDreadDragon::GetRig()["head"];
    const NexoProcedural::Quat Turn = Current.GlobalQ[Head] * NexoProcedural::Quat::Euler(.3);
    Flames->SetRelativeLocationAndRotation(ToComponent(NexoDreadDragon::MouthPosition(Current), NexoDreadDragon::Size), ToComponent(Turn));
    Flames->SetRelativeScale3D(FVector(FMath::Lerp(.3, 1., NexoProcedural::Ease(FMath::Clamp((Time - BreathStart) / .3, 0., 1.), .5)), 1., 1.));
    for (UMaterialInstanceDynamic* Material : FlameMaterials)
        if (Material) Material->SetScalarParameterValue(TEXT("Life"), float(Life));
}

void UNexoDreadDragonComponent::OnComponentDestroyed(bool bDestroyingHierarchy)
{
    if (IsValid(Flames)) Flames->DestroyComponent();
    Flames = nullptr;
    Super::OnComponentDestroyed(bDestroyingHierarchy);
}

// ---------------------------------------------------------------- Nexus Warden

UNexoWardenComponent::UNexoWardenComponent() { PrimaryComponentTick.bCanEverTick = true; }

void UNexoWardenComponent::Setup(bool bBoss, const FLinearColor& InAccent, int32 Tier)
{
    for (UProceduralMeshComponent* Mesh : JointMeshes)
        if (IsValid(Mesh)) Mesh->DestroyComponent();
    JointMeshes.Reset();
    Accent = bBoss ? Hex(TEXT("#ff3a4a"), InAccent) : InAccent;
    const FLinearColor Metal = Hex(bBoss ? TEXT("#2b2c33") : TEXT("#7d8691"), FLinearColor::Gray);
    const FLinearColor Trim = Hex(bBoss ? TEXT("#c9a24e") : TEXT("#a8874a"), FLinearColor::Yellow);
    // Godot's darkened(.15) and darkened(.6) act on sRGB channels: x .85 and x .4, i.e. about x .7 and x .13 linear.
    const FLinearColor Cape = bBoss ? Hex(TEXT("#4a0d14"), FLinearColor::Red) : Accent * .13f;
    UMaterialInstanceDynamic* Materials[int32(NexoWarden::Role::Count)] = {
        Creature(this, Metal, .9f, bBoss ? .26f : .32f),
        Creature(this, Metal * .7f, .85f, .38f),
        Creature(this, Trim, 1.f, .24f),
        Glow(this, Accent, 3.f),
        Creature(this, Cape, 0.f, .8f),
        Creature(this, Hex(TEXT("#b9c2cc"), FLinearColor::White), 1.f, .15f)};
    VisorMaterial = Materials[int32(NexoWarden::Role::Visor)];
    const NexoWarden::Model& Model = NexoWarden::Shared(bBoss, Tier);
    const std::vector<NexoWarden::Joint>& Joints = NexoWarden::Joints();
    UObject* Outer = GetOwner() ? static_cast<UObject*>(GetOwner()) : static_cast<UObject*>(this);
    for (int32 I = 0; I < int32(Joints.size()); ++I)
    {
        UProceduralMeshComponent* Mesh = NewObject<UProceduralMeshComponent>(Outer);
        Mesh->SetupAttachment(Joints[I].Parent < 0 ? static_cast<USceneComponent*>(this) : JointMeshes[Joints[I].Parent].Get());
        Mesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        for (int32 Role = 0; Role < int32(NexoWarden::Role::Count); ++Role)
        {
            const NexoProcedural::Surface& Part = Model.Parts[I].Sections[Role];
            if (Part.Vertices.empty()) continue;
            NexoBossVisuals::Section(Mesh, Role, Part, 1., [](const NexoProcedural::Vertex&) { return FLinearColor(1.f, 1.f, 1.f, 0.f); });
            Mesh->SetMaterial(Role, Materials[Role]);
        }
        Mesh->SetRelativeLocation(ToComponent(Joints[I].At));
        Mesh->RegisterComponent();
        JointMeshes.Add(Mesh);
    }
    Motion = NexoWarden::State();
    Time = 0.;
    ClipStart = 0.;
    Refresh();
}

void UNexoWardenComponent::PlayClip(const FString& Clip)
{
    if (Clip == TEXT("Hit")) { HitAt = Time; return; }
    const NexoWarden::Clip Next = NexoWarden::ClipFromName(std::string(TCHAR_TO_UTF8(*Clip)));
    const bool bAttack = Next == NexoWarden::Clip::Attack;
    if (Next == Motion.Current && !bAttack) return;
    if (bAttack && Motion.Current == NexoWarden::Clip::Attack && Time - ClipStart < .9) return;
    Motion.Current = Next;
    ClipStart = Time;
}

void UNexoWardenComponent::SetRage(bool bOn) { Motion.Glow = bOn ? 5. : 3.; }

void UNexoWardenComponent::TickComponent(float Delta, ELevelTick TickType, FActorComponentTickFunction* ThisTickFunction)
{
    Super::TickComponent(Delta, TickType, ThisTickFunction);
    if (JointMeshes.IsEmpty()) return;
    const double Step = FMath::Clamp(double(Delta), 0., .1);
    Time += Step;
    // The helm turns toward the traveler within 25 m.
    double Yaw = 0., Pitch = 0.;
    const APawn* Traveler = UGameplayStatics::GetPlayerPawn(this, 0);
    if (Traveler && Motion.Current != NexoWarden::Clip::Death)
    {
        const FVector Eye = Traveler->GetActorLocation() + FVector(0, 0, 60);
        if (FVector::Dist(Eye, GetComponentLocation()) < 2500.f)
        {
            const std::pair<double, double> Want = NexoWarden::LookWant(FromComponent(GetComponentTransform().InverseTransformPosition(Eye)));
            Yaw = Want.first;
            Pitch = Want.second;
        }
    }
    const double Follow = FMath::Clamp(Step * 3., 0., 1.);
    Motion.LookYaw = FMath::Lerp(Motion.LookYaw, Yaw, Follow);
    Motion.LookPitch = FMath::Lerp(Motion.LookPitch, Pitch, Follow);
    Refresh();
}

void UNexoWardenComponent::Refresh()
{
    Motion.Time = Time;
    Motion.ClipTime = Time - ClipStart;
    Motion.HitAge = Time - HitAt;
    const NexoWarden::Pose Pose = NexoWarden::Evaluate(Motion);
    const std::vector<NexoWarden::Joint>& Joints = NexoWarden::Joints();
    for (int32 I = 0; I < JointMeshes.Num() && I < int32(Joints.size()); ++I)
    {
        UProceduralMeshComponent* Mesh = JointMeshes[I];
        if (!IsValid(Mesh)) continue;
        const NexoProcedural::V3 At = I == 0 ? NexoProcedural::V3{Joints[0].At.X, Pose.HipsY, Joints[0].At.Z} : Joints[I].At;
        Mesh->SetRelativeLocationAndRotation(ToComponent(At), ToComponent(Pose.Local[I]));
    }
    if (VisorMaterial) VisorMaterial->SetVectorParameterValue(TEXT("EmissiveColor"), Accent * float(Pose.VisorGlow));
}

void UNexoWardenComponent::OnComponentDestroyed(bool bDestroyingHierarchy)
{
    for (UProceduralMeshComponent* Mesh : JointMeshes)
        if (IsValid(Mesh)) Mesh->DestroyComponent();
    JointMeshes.Reset();
    Super::OnComponentDestroyed(bDestroyingHierarchy);
}
