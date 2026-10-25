#include "NexoWorldscale.h"
#include "Engine/StaticMesh.h"
#include "Materials/MaterialInterface.h"
#include "MeshDescription.h"
#include "StaticMeshAttributes.h"

namespace
{
    NexoFlora::Color SrgbColor(const FString& Text, const FLinearColor& Accent)
    {
        // Catalog colors are authored in sRGB like the Godot vertex colors; the accent comes back from linear.
        const FColor Bytes = Text == TEXT("accent") ? Accent.ToFColor(true) : FColor::FromHex(Text);
        return {Bytes.R / 255., Bytes.G / 255., Bytes.B / 255.};
    }
    NexoFlora::Box ReadBox(const TArray<TSharedPtr<FJsonValue>>& Values)
    {
        NexoFlora::Box Box;
        if (Values.Num() == 4) { Box.X = Values[0]->AsNumber(); Box.Z = Values[1]->AsNumber(); Box.W = Values[2]->AsNumber(); Box.D = Values[3]->AsNumber(); }
        return Box;
    }
}
namespace NexoWorldscale
{
    TArray<float> Numbers(const FJsonObject& Data, const FString& Field)
    {
        TArray<float> Out;
        const TArray<TSharedPtr<FJsonValue>>* Values = nullptr;
        if (Data.TryGetArrayField(Field, Values)) for (const TSharedPtr<FJsonValue>& Value : *Values) Out.Add(float(Value->AsNumber()));
        return Out;
    }
    NexoFlora::Layout ReadLayout(const FJsonObject& Data, int32 Biome)
    {
        NexoFlora::Layout Layout;
        Layout.Span = Data.GetNumberField(TEXT("spanMetres"));
        for (const TSharedPtr<FJsonValue>& Value : Data.GetArrayField(TEXT("clearings")))
        {
            const TSharedPtr<FJsonObject> Row = Value->AsObject();
            const TArray<TSharedPtr<FJsonValue>>& At = Row->GetArrayField(TEXT("at"));
            Layout.Clearings.push_back({At[0]->AsNumber(), At[1]->AsNumber(), Row->GetNumberField(TEXT("large")), Row->GetNumberField(TEXT("small"))});
        }
        const TSharedPtr<FJsonObject> Patrol = Data.GetObjectField(TEXT("patrol"));
        for (const TSharedPtr<FJsonValue>& Value : Patrol->GetArrayField(TEXT("homes")))
        {
            const TArray<TSharedPtr<FJsonValue>>& At = Value->AsArray();
            Layout.Clearings.push_back({At[0]->AsNumber(), At[1]->AsNumber(), Patrol->GetNumberField(TEXT("clearing")), 0.});
        }
        const TSharedPtr<FJsonObject> Trails = Data.GetObjectField(TEXT("trails"));
        const TArray<TSharedPtr<FJsonValue>>& From = Trails->GetArrayField(TEXT("from"));
        for (const TSharedPtr<FJsonValue>& Value : Trails->GetArrayField(TEXT("to")))
        {
            const TArray<TSharedPtr<FJsonValue>>& To = Value->AsArray();
            Layout.Trails.push_back({From[0]->AsNumber(), From[1]->AsNumber(), To[0]->AsNumber(), To[1]->AsNumber(), Trails->GetNumberField(TEXT("large")), Trails->GetNumberField(TEXT("small"))});
        }
        const FString Key = FString::FromInt(Biome);
        const TSharedPtr<FJsonObject>* Boxes = nullptr;
        const TArray<TSharedPtr<FJsonValue>>* Box = nullptr;
        if (Data.TryGetObjectField(TEXT("landmarkBoxes"), Boxes) && (*Boxes)->TryGetArrayField(Key, Box)) Layout.Landmarks.push_back(ReadBox(*Box));
        const TSharedPtr<FJsonObject>* Waters = nullptr;
        const TSharedPtr<FJsonObject>* Water = nullptr;
        if (Data.TryGetObjectField(TEXT("water"), Waters) && (*Waters)->TryGetObjectField(Key, Water))
        {
            Layout.Liquid.Present = true;
            Layout.Liquid.Level = (*Water)->GetNumberField(TEXT("level"));
            const TArray<TSharedPtr<FJsonValue>>* Lava = nullptr;
            if ((*Water)->TryGetArrayField(TEXT("lava"), Lava)) { Layout.Liquid.LavaBox = true; Layout.Liquid.Lava = ReadBox(*Lava); }
        }
        return Layout;
    }
    TArray<NexoFlora::Entry> ReadKit(const FJsonObject& Data, const FString& WorldId, const FLinearColor& Accent)
    {
        TArray<NexoFlora::Entry> Entries;
        const TSharedPtr<FJsonObject>* Kits = nullptr;
        const TArray<TSharedPtr<FJsonValue>>* Rows = nullptr;
        if (!Data.TryGetObjectField(TEXT("kits"), Kits) || !(*Kits)->TryGetArrayField(WorldId, Rows)) return Entries;
        for (const TSharedPtr<FJsonValue>& Value : *Rows)
        {
            const TSharedPtr<FJsonObject> Row = Value->AsObject();
            if (!Row.IsValid()) continue;
            NexoFlora::Entry Entry;
            Entry.Kind = TCHAR_TO_UTF8(*Row->GetStringField(TEXT("kind")));
            Entry.Count = FMath::Clamp(int32(Row->GetNumberField(TEXT("count"))), 0, 20000);
            const TArray<TSharedPtr<FJsonValue>>* Colors = nullptr;
            if (Row->TryGetArrayField(TEXT("colors"), Colors)) for (const TSharedPtr<FJsonValue>& Color : *Colors) Entry.Colors.push_back(SrgbColor(Color->AsString(), Accent));
            double Number = 0; bool Flag = false; FString Text;
            if (Row->TryGetNumberField(TEXT("patch"), Number)) Entry.Patch = Number;
            if (Row->TryGetNumberField(TEXT("min"), Number)) Entry.MinRadius = Number;
            if (Row->TryGetNumberField(TEXT("height"), Number)) Entry.Height = Number;
            if (Row->TryGetBoolField(TEXT("snow"), Flag)) Entry.Snow = Flag;
            if (Row->TryGetBoolField(TEXT("solid"), Flag)) Entry.Solid = Flag;
            if (Row->TryGetBoolField(TEXT("small"), Flag)) Entry.SmallCrystal = Flag;
            if (Row->TryGetBoolField(TEXT("moss"), Flag)) Entry.Moss = Flag;
            if (Row->TryGetStringField(TEXT("water"), Text)) Entry.Water = TCHAR_TO_UTF8(*Text);
            if (Row->TryGetStringField(TEXT("glow"), Text)) { Entry.HasGlow = true; Entry.Glow = SrgbColor(Text, Accent); }
            Entries.Add(Entry);
        }
        return Entries;
    }
    FVector ToUnreal(const NexoFlora::Vec3& P)
    {
        // Catalog/Godot (x, up, z) metres -> Unreal (X, Y, Z-up) centimetres, matching GroundZ(X, Y).
        return FVector(P.X * 100., P.Z * 100., P.Y * 100.);
    }
    FTransform InstanceTransform(const NexoFlora::Instance& Instance, const NexoFlora::Entry& Entry)
    {
        const FQuat Yaw(FVector::UpVector, Instance.Yaw);
        const FQuat Tilt(FVector(Instance.TiltAxisX, Instance.TiltAxisZ, 0).GetSafeNormal(), Instance.Tilt);
        const bool Stone = Entry.Kind == "pebble" || Entry.Kind == "boulder";
        const FVector Scale = Stone ? FVector(1., .85, .7) * Instance.Scale : FVector(Instance.Scale);
        return FTransform(Tilt * Yaw, ToUnreal({Instance.X, Instance.Y, Instance.Z}), Scale);
    }
    UStaticMesh* BuildMesh(UObject* Outer, const NexoFlora::Model& Model, UMaterialInterface* Primary, UMaterialInterface* Canopy)
    {
        FMeshDescription Description;
        FStaticMeshAttributes Attributes(Description);
        Attributes.Register();
        TVertexAttributesRef<FVector3f> Positions = Attributes.GetVertexPositions();
        TVertexInstanceAttributesRef<FVector3f> Normals = Attributes.GetVertexInstanceNormals();
        TVertexInstanceAttributesRef<FVector4f> Colors = Attributes.GetVertexInstanceColors();
        TVertexInstanceAttributesRef<FVector2f> UVs = Attributes.GetVertexInstanceUVs();
        TPolygonGroupAttributesRef<FName> SlotNames = Attributes.GetPolygonGroupMaterialSlotNames();
        UStaticMesh* Mesh = NewObject<UStaticMesh>(Outer);
        const NexoFlora::Mesh* Surfaces[] = {&Model.Primary, &Model.Canopy};
        for (int32 Slot = 0; Slot < 2; ++Slot)
        {
            const NexoFlora::Mesh& Surface = *Surfaces[Slot];
            if (Surface.Vertices.empty()) continue;
            const FName SlotName(Slot == 0 ? TEXT("Primary") : TEXT("Canopy"));
            const FPolygonGroupID Group = Description.CreatePolygonGroup();
            SlotNames[Group] = SlotName;
            Mesh->GetStaticMaterials().Add(FStaticMaterial(Slot == 0 ? Primary : Canopy, SlotName));
            for (std::size_t I = 0; I + 2 < Surface.Vertices.size(); I += 3)
            {
                FVector3f P[3], N[3];
                for (int32 C = 0; C < 3; ++C)
                {
                    P[C] = FVector3f(ToUnreal(Surface.Vertices[I + C].P));
                    N[C] = FVector3f(ToUnreal(Surface.Vertices[I + C].N)).GetSafeNormal();
                }
                // The axis swap mirrors handedness. Rewind each triangle so cross(B-A, C-A) follows its normal,
                // the same convention as this project's procedural terrain and ring meshes.
                const bool Flip = FVector3f::DotProduct(FVector3f::CrossProduct(P[1] - P[0], P[2] - P[0]), N[0] + N[1] + N[2]) < 0.f;
                const int32 Order[3] = {0, Flip ? 2 : 1, Flip ? 1 : 2};
                TArray<FVertexInstanceID, TFixedAllocator<3>> Corners;
                for (const int32 C : Order)
                {
                    const NexoFlora::Vertex& Source = Surface.Vertices[I + C];
                    const FVertexID Vertex = Description.CreateVertex();
                    Positions[Vertex] = P[C];
                    const FVertexInstanceID Corner = Description.CreateVertexInstance(Vertex);
                    Normals[Corner] = N[C];
                    const FLinearColor Linear(FColor(uint8(FMath::Clamp(Source.C.R, 0., 1.) * 255.), uint8(FMath::Clamp(Source.C.G, 0., 1.) * 255.), uint8(FMath::Clamp(Source.C.B, 0., 1.) * 255.)));
                    Colors[Corner] = FVector4f(Linear.R, Linear.G, Linear.B, 1.f);
                    UVs.Set(Corner, 0, FVector2f(float(Source.U), float(Source.V)));
                    Corners.Add(Corner);
                }
                Description.CreateTriangle(Group, Corners);
            }
        }
        UStaticMesh::FBuildMeshDescriptionsParams Params;
        Params.bBuildSimpleCollision = false;
        Params.bFastBuild = true;
        TArray<const FMeshDescription*> Descriptions{&Description};
        Mesh->BuildFromMeshDescriptions(Descriptions, Params);
        return Mesh;
    }
}
