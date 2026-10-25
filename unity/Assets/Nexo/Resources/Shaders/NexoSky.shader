// Static layered sky: horizon/zenith gradient, value-noise clouds and a sun disc (no per-frame recapture);
// mirrors godot/shaders/atmosphere.gdshader.
Shader "Nexo/Sky"
{
    Properties
    {
        _Zenith ("Zenith", Color) = (0.12,0.3,0.5,1)
        _Horizon ("Horizon", Color) = (0.65,0.77,0.8,1)
        _CloudTint ("Clouds", Color) = (0.85,0.9,0.96,1)
        _SunDirection ("Sun direction", Vector) = (0.3,0.7,0.6,0)
        _CloudDetail ("Clouds (0/1)", Float) = 1
    }
    SubShader
    {
        Tags { "Queue"="Background" "RenderType"="Background" "PreviewType"="Skybox" }
        Cull Off ZWrite Off
        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"
            fixed4 _Zenith, _Horizon, _CloudTint;
            float4 _SunDirection;
            float _CloudDetail;
            struct v2f { float4 pos : SV_POSITION; float3 dir : TEXCOORD0; };
            v2f vert(appdata_base v) { v2f o; o.pos = UnityObjectToClipPos(v.vertex); o.dir = v.vertex.xyz; return o; }
            float hash21(float2 p) { p = frac(p * float2(123.34, 456.21)); p += dot(p, p + 45.32); return frac(p.x * p.y); }
            float noise2(float2 p)
            {
                float2 i = floor(p), f = frac(p); f = f * f * (3 - 2 * f);
                return lerp(lerp(hash21(i), hash21(i + float2(1, 0)), f.x), lerp(hash21(i + float2(0, 1)), hash21(i + 1), f.x), f.y);
            }
            fixed4 frag(v2f i) : SV_Target
            {
                float3 d = normalize(i.dir);
                float3 color = lerp(_Horizon.rgb, _Zenith.rgb, pow(max(d.y, 0), 0.48));
                if (_CloudDetail > 0.5 && d.y > 0.02)
                {
                    float2 p = d.xz / (d.y + 0.24) * 2.2;
                    float shape = noise2(p) * 0.57 + noise2(p * 2.03 + 13.2) * 0.28 + noise2(p * 4.07) * 0.15;
                    float coverage = smoothstep(0.52, 0.73, shape) * smoothstep(0.02, 0.18, d.y);
                    color = lerp(color, _CloudTint.rgb * (0.72 + shape * 0.3), coverage * 0.84);
                }
                float sun = max(dot(d, normalize(_SunDirection.xyz)), 0);
                color += _CloudTint.rgb * (pow(sun, 64) * 0.08 + smoothstep(0.9994, 0.9998, sun) * 0.35);
                if (d.y < 0) color = lerp(_Horizon.rgb * 0.65, _Zenith.rgb * 0.35, saturate(-d.y * 3));
                return fixed4(color, 1);
            }
            ENDCG
        }
    }
}
