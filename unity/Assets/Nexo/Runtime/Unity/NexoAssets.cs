using System.Collections.Generic;
using System.Threading.Tasks;
using GLTFast;
using UnityEngine;
using UnityEngine.Networking;

namespace Nexo.Unity
{
    /// <summary>Loads the staged shared sources from StreamingAssets/Nexo (UnityWebRequest also reads inside an Android APK)
    /// and instantiates the shared GLBs at runtime with glTFast; each file is parsed once.</summary>
    public static class NexoAssets
    {
        static readonly Dictionary<string, Task<GltfImport>> Models = new Dictionary<string, Task<GltfImport>>();
        static readonly Dictionary<string, Task<Texture2D>> Textures = new Dictionary<string, Task<Texture2D>>();

        static string Url(string relative)
        {
            string path = Application.streamingAssetsPath + "/Nexo/" + relative;
            return path.Contains("://") ? path : "file://" + path;
        }

        static async Task<byte[]> Bytes(string relative)
        {
            using (var request = UnityWebRequest.Get(Url(relative)))
            {
                var operation = request.SendWebRequest();
                while (!operation.isDone) await Task.Yield();
                return request.result == UnityWebRequest.Result.Success ? request.downloadHandler.data : null;
            }
        }

        public static async Task<string> Text(string relative)
        {
            byte[] data = await Bytes(relative);
            return data == null ? null : System.Text.Encoding.UTF8.GetString(data);
        }

        /// <summary>Photographic JPGs; normal/roughness maps are loaded linear so the shader can decode them.</summary>
        public static Task<Texture2D> Texture(string name, bool linear)
        {
            string key = name + (linear ? ":linear" : "");
            if (!Textures.TryGetValue(key, out var task)) Textures[key] = task = LoadTexture(name, linear);
            return task;
        }

        static async Task<Texture2D> LoadTexture(string name, bool linear)
        {
            byte[] data = await Bytes("Textures/" + name);
            if (data == null) return null;
            var texture = new Texture2D(2, 2, TextureFormat.RGBA32, true, linear) { name = name, wrapMode = TextureWrapMode.Repeat, anisoLevel = 4 };
            return texture.LoadImage(data, true) ? texture : null;
        }

        public static async Task<GameObject> Model(string id, Transform parent)
        {
            if (!Models.TryGetValue(id, out var task)) Models[id] = task = LoadModel(id);
            GltfImport gltf = await task;
            if (gltf == null || parent == null) return null;
            var root = new GameObject(id);
            root.transform.SetParent(parent, false);
            if (await gltf.InstantiateMainSceneAsync(root.transform) && root != null) return root;
            if (root != null) Object.Destroy(root);
            return null;
        }

        static async Task<GltfImport> LoadModel(string id)
        {
            var gltf = new GltfImport();
            var settings = new ImportSettings { AnimationMethod = AnimationMethod.Legacy };
            return await gltf.Load(Url("Models/" + id + ".glb"), settings) ? gltf : null;
        }

        /// <summary>Plays an imported clip by name; exported clip names may carry an armature prefix.</summary>
        public static bool Play(GameObject model, string clip, bool loop = true)
        {
            var animation = model != null ? model.GetComponentInChildren<Animation>() : null;
            if (animation == null) return false;
            foreach (AnimationState state in animation)
            {
                if (state.name != clip && !state.name.EndsWith("/" + clip) && !state.name.EndsWith("|" + clip)) continue;
                state.wrapMode = loop ? WrapMode.Loop : WrapMode.ClampForever;
                if (!animation.IsPlaying(state.name)) animation.CrossFade(state.name, .15f);
                return true;
            }
            return false;
        }

        public static void SetAnimationSpeed(GameObject model, float speed)
        {
            if (model == null) return;
            foreach (var animation in model.GetComponentsInChildren<Animation>())
                foreach (AnimationState state in animation) state.speed = speed;
        }
    }
}
