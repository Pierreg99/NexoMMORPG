using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;

namespace Nexo.Editor
{
    /// <summary>One-click project setup: main scene, build settings, Android ARM64/IL2CPP and shaders that runtime-created
    /// materials need in player builds. Batch use: Unity -batchmode -projectPath unity -executeMethod Nexo.Editor.NexoSetup.BuildAndroid</summary>
    public static class NexoSetup
    {
        const string ScenePath = "Assets/Nexo/Scenes/Nexo.unity";

        [MenuItem("NEXO/Projekt einrichten")]
        public static void Configure()
        {
            System.IO.Directory.CreateDirectory("Assets/Nexo/Scenes");
            var scene = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
            new GameObject("NEXO").AddComponent<Nexo.Unity.NexoGame>();
            EditorSceneManager.SaveScene(scene, ScenePath);
            EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(ScenePath, true) };
            PlayerSettings.colorSpace = ColorSpace.Linear;
            PlayerSettings.companyName = "Pierreg99";
            PlayerSettings.productName = "NEXO";
            PlayerSettings.SetApplicationIdentifier(NamedBuildTarget.Android, "com.pierreg99.nexo.unity");
            PlayerSettings.SetScriptingBackend(NamedBuildTarget.Android, ScriptingImplementation.IL2CPP);
            PlayerSettings.Android.targetArchitectures = AndroidArchitecture.ARM64;
            PlayerSettings.Android.minSdkVersion = AndroidSdkVersions.AndroidApiLevel24;
            AlwaysInclude("Nexo/Flora", "Nexo/Terrain", "Nexo/Surface", "Nexo/Sky", "glTF/PbrMetallicRoughness", "glTF/PbrSpecularGlossiness", "glTF/Unlit");
            AssetDatabase.SaveAssets();
            Debug.Log("NEXO: scene, build settings and shaders configured. Stage shared assets with scripts/prepare-unity-assets.py.");
        }

        static void AlwaysInclude(params string[] names)
        {
            var settings = AssetDatabase.LoadAssetAtPath<GraphicsSettings>("ProjectSettings/GraphicsSettings.asset");
            if (settings == null) return;
            var serialized = new SerializedObject(settings);
            var list = serialized.FindProperty("m_AlwaysIncludedShaders");
            foreach (string name in names)
            {
                var shader = Shader.Find(name);
                if (shader == null) { Debug.LogWarning("NEXO: shader not found for builds: " + name); continue; }
                bool present = false;
                for (int i = 0; i < list.arraySize; i++) present |= list.GetArrayElementAtIndex(i).objectReferenceValue == shader;
                if (present) continue;
                list.InsertArrayElementAtIndex(list.arraySize);
                list.GetArrayElementAtIndex(list.arraySize - 1).objectReferenceValue = shader;
            }
            serialized.ApplyModifiedProperties();
        }

        [MenuItem("NEXO/Android-APK bauen")]
        public static void BuildAndroid()
        {
            Configure();
            var report = BuildPipeline.BuildPlayer(new BuildPlayerOptions
            {
                scenes = new[] { ScenePath },
                locationPathName = "Builds/Android/Nexo-unity-arm64.apk",
                target = BuildTarget.Android,
                options = BuildOptions.None
            });
            Debug.Log("NEXO Android build: " + report.summary.result + ", " + report.summary.totalSize + " bytes");
            if (Application.isBatchMode) EditorApplication.Exit(report.summary.result == BuildResult.Succeeded ? 0 : 1);
        }
    }
}
