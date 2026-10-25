// Compile-check stubs: only the glTFast signatures the NEXO runtime calls (com.unity.cloud.gltfast 6.x).
using System.Threading;
using System.Threading.Tasks;
using UnityEngine;
namespace GLTFast
{
    public enum AnimationMethod { None, Legacy, Mecanim }
    public class ImportSettings { public AnimationMethod AnimationMethod; }
    public class GltfImport
    {
        public Task<bool> Load(string url, ImportSettings importSettings = null, CancellationToken cancellationToken = default) => Task.FromResult(false);
        public Task<bool> InstantiateMainSceneAsync(Transform parent, CancellationToken cancellationToken = default) => Task.FromResult(false);
    }
}
