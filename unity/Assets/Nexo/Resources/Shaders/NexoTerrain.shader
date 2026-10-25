// Region ground: world-space PBR tiling, rotated second sample, steep-slope rock, patch tint and a wet
// shoreline band; mirrors godot/shaders/terrain.gdshader. Runtime-loaded "nor_gl" JPGs are unpacked manually.
Shader "Nexo/Terrain"
{
    Properties
    {
        _MainTex ("Ground", 2D) = "white" {}
        _GroundNormal ("Ground normal (GL)", 2D) = "bump" {}
        _RockTex ("Rock", 2D) = "white" {}
        _RockNormal ("Rock normal (GL)", 2D) = "bump" {}
        _RockTint ("Rock tint", Color) = (0.82,0.8,0.78,1)
        _GroundTint ("Patch tint", Color) = (1,1,1,1)
        _TintAmount ("Patch amount", Range(0,1)) = 0
        _SlopeStart ("Slope start", Float) = 0.18
        _SlopeEnd ("Slope end", Float) = 0.36
        _WetLevel ("Wet level", Float) = -100
        _Detail ("Second sample", Float) = 1
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" }
        CGPROGRAM
        #pragma surface surf Standard fullforwardshadows
        #pragma target 3.0
        sampler2D _MainTex, _GroundNormal, _RockTex, _RockNormal;
        fixed4 _RockTint, _GroundTint;
        float _TintAmount, _SlopeStart, _SlopeEnd, _WetLevel, _Detail;
        struct Input { float3 worldPos; float3 worldNormal; INTERNAL_DATA };
        float3 GLNormal(float4 c) { return normalize(c.rgb * 2 - 1); }
        float Macro(float2 p) { return sin(p.x * 0.031 + sin(p.y * 0.023) * 2.0) * 0.5 + sin(p.y * 0.047 - p.x * 0.017) * 0.35 + sin((p.x + p.y) * 0.083) * 0.15; }
        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            float2 uv = IN.worldPos.xz / 6.0;
            float3 color = tex2D(_MainTex, uv).rgb;
            float3 normal = GLNormal(tex2D(_GroundNormal, uv));
            if (_Detail > 0.5)
            {
                float2 rotated = float2(-uv.y, uv.x) + float2(0.37, 0.19);
                float blend = smoothstep(-0.65, 0.65, sin(IN.worldPos.x * 0.11) * cos(IN.worldPos.z * 0.09)) * 0.7;
                color = lerp(color, tex2D(_MainTex, rotated).rgb, blend);
                float3 second = GLNormal(tex2D(_GroundNormal, rotated));
                normal = normalize(lerp(normal, float3(second.y, -second.x, second.z), blend));
            }
            float macro = Macro(IN.worldPos.xz);
            color = lerp(color, color * _GroundTint.rgb * 1.7, _TintAmount * smoothstep(-0.35, 0.55, macro));
            float3 up = WorldNormalVector(IN, float3(0, 0, 1));
            float rock = smoothstep(_SlopeStart, _SlopeEnd, 1 - saturate(up.y) + macro * 0.05);
            float2 rockUv = abs(up.x) > abs(up.z) ? IN.worldPos.zy / 4.8 : IN.worldPos.xy / 4.8;
            rockUv = lerp(rockUv, uv * 0.8, smoothstep(0.55, 0.8, up.y));
            color = lerp(color, tex2D(_RockTex, rockUv).rgb * _RockTint.rgb, rock);
            normal = normalize(lerp(normal, GLNormal(tex2D(_RockNormal, rockUv)), rock));
            float wet = 1 - smoothstep(_WetLevel, _WetLevel + 0.9, IN.worldPos.y);
            o.Albedo = color * (1 - wet * 0.32) * (0.94 + sin(IN.worldPos.x * 0.19 + sin(IN.worldPos.z * 0.13)) * 0.06 + macro * 0.05);
            o.Normal = normalize(float3(normal.xy * 0.72, normal.z));
            o.Smoothness = lerp(0.12, 0.55, wet);
            o.Metallic = 0;
        }
        ENDCG
    }
    FallBack "Diffuse"
}
