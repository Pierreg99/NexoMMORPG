using System.Collections.Generic;
using Nexo.Core;
using UnityEngine;
using UnityEngine.Rendering;

namespace Nexo.Unity
{
    /// <summary>Runtime meshes: region terrain, rings and the portable Worldscale flora. Unity treats triangles whose
    /// cross(B-A, C-A) follows the normal as front faces, which is exactly how the shared flora core emits them.</summary>
    public static class NexoMeshes
    {
        public const int TerrainSegments = 128;
        public const float TerrainSpan = 160f;

        public static Mesh Terrain(int biome)
        {
            int n = TerrainSegments + 1;
            var vertices = new Vector3[n * n];
            var uv = new Vector2[n * n];
            for (int z = 0; z < n; z++)
                for (int x = 0; x < n; x++)
                {
                    float px = ((float)x / TerrainSegments - .5f) * TerrainSpan, pz = ((float)z / TerrainSegments - .5f) * TerrainSpan;
                    vertices[z * n + x] = new Vector3(px, (float)NexoRules.Height(biome, px, pz), pz);
                    uv[z * n + x] = new Vector2(px, pz) / 6f;
                }
            var triangles = new int[TerrainSegments * TerrainSegments * 6];
            int t = 0;
            for (int z = 0; z < TerrainSegments; z++)
                for (int x = 0; x < TerrainSegments; x++)
                {
                    int k = z * n + x;
                    // (+x, +z) would face down in Unity; this order faces up.
                    triangles[t++] = k; triangles[t++] = k + n; triangles[t++] = k + 1;
                    triangles[t++] = k + 1; triangles[t++] = k + n; triangles[t++] = k + n + 1;
                }
            var mesh = new Mesh { name = "Terrain", indexFormat = IndexFormat.UInt32, vertices = vertices, uv = uv, triangles = triangles };
            mesh.RecalculateNormals();
            mesh.RecalculateTangents();
            mesh.RecalculateBounds();
            return mesh;
        }

        public static Mesh Torus(float radius, float tube, int segments = 64, int sides = 8)
        {
            var vertices = new List<Vector3>();
            var normals = new List<Vector3>();
            var triangles = new List<int>();
            for (int i = 0; i <= segments; i++)
                for (int j = 0; j <= sides; j++)
                {
                    float a = 2 * Mathf.PI * i / segments, b = 2 * Mathf.PI * j / sides;
                    var normal = new Vector3(Mathf.Cos(a) * Mathf.Cos(b), Mathf.Sin(b), Mathf.Sin(a) * Mathf.Cos(b));
                    vertices.Add(new Vector3(Mathf.Cos(a) * radius, 0, Mathf.Sin(a) * radius) + normal * tube);
                    normals.Add(normal);
                }
            for (int i = 0; i < segments; i++)
                for (int j = 0; j < sides; j++)
                {
                    int k = i * (sides + 1) + j;
                    AddOriented(triangles, vertices, normals, k, k + sides + 1, k + 1);
                    AddOriented(triangles, vertices, normals, k + 1, k + sides + 1, k + sides + 2);
                }
            var mesh = new Mesh { name = "Ring" };
            mesh.SetVertices(vertices);
            mesh.SetNormals(normals);
            mesh.SetTriangles(triangles, 0);
            mesh.RecalculateBounds();
            return mesh;
        }

        static void AddOriented(List<int> triangles, List<Vector3> v, List<Vector3> n, int a, int b, int c)
        {
            bool flip = Vector3.Dot(Vector3.Cross(v[b] - v[a], v[c] - v[a]), n[a] + n[b] + n[c]) < 0;
            triangles.Add(a); triangles.Add(flip ? c : b); triangles.Add(flip ? b : c);
        }

        /// <summary>Converts a portable flora model (primary + optional canopy) into one mesh with one submesh per surface.</summary>
        public static Mesh Flora(NexoFlora.Model model, string name)
        {
            var vertices = new List<Vector3>();
            var normals = new List<Vector3>();
            var colors = new List<Color>();
            var uvs = new List<Vector2>();
            var surfaces = new List<List<int>>();
            foreach (var surface in new[] { model.Primary, model.Canopy })
            {
                if (surface.Vertices.Count == 0) continue;
                var indices = new List<int>();
                foreach (var v in surface.Vertices)
                {
                    indices.Add(vertices.Count);
                    vertices.Add(new Vector3((float)v.P.X, (float)v.P.Y, (float)v.P.Z));
                    normals.Add(new Vector3((float)v.N.X, (float)v.N.Y, (float)v.N.Z));
                    colors.Add(new Color((float)v.C.R, (float)v.C.G, (float)v.C.B, 1));
                    uvs.Add(new Vector2((float)v.U, (float)v.V));
                }
                surfaces.Add(indices);
            }
            var mesh = new Mesh { name = name, indexFormat = vertices.Count > 65000 ? IndexFormat.UInt32 : IndexFormat.UInt16 };
            mesh.SetVertices(vertices);
            mesh.SetNormals(normals);
            mesh.SetColors(colors);
            mesh.SetUVs(0, uvs);
            mesh.subMeshCount = surfaces.Count;
            for (int i = 0; i < surfaces.Count; i++) mesh.SetTriangles(surfaces[i], i);
            mesh.RecalculateBounds();
            return mesh;
        }
    }
}
