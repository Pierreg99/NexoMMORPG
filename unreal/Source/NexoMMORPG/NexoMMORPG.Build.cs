using UnrealBuildTool;
public class NexoMMORPG : ModuleRules
{
    public NexoMMORPG(ReadOnlyTargetRules Target) : base(Target)
    {
        PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
        PublicDependencyModuleNames.AddRange(new string[] {
            "Core", "CoreUObject", "Engine", "InputCore", "UMG", "Slate", "SlateCore",
            "ProceduralMeshComponent", "Json", "JsonUtilities", "OnlineSubsystemUtils",
            "MeshDescription", "StaticMeshDescription"
        });
    }
}
