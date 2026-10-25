// Worldscale flora: sRGB-authored vertex colors, height-weighted wind (frozen by _MotionEnabled = 0),
// optional emission for glowing mushrooms, reeds and crystals. GPU instanced; mirrors godot/shaders/foliage.gdshader.
Shader "Nexo/Flora"
{
    Properties
    {
        _Tint ("Tint", Color) = (1,1,1,1)
        _Sway ("Sway (m)", Float) = 0.12
        _SwayHeight ("Sway height (m)", Float) = 3
        _MotionEnabled ("Motion enabled", Float) = 1
        _Glossiness ("Smoothness", Range(0,1)) = 0.18
        _Emission ("Emission", Color) = (0,0,0,1)
        _Cull ("Cull", Float) = 0
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "Queue"="Geometry" }
        Cull [_Cull]
        CGPROGRAM
        #pragma surface surf Standard vertex:vert addshadow fullforwardshadows
        #pragma multi_compile_instancing
        #pragma target 3.0
        fixed4 _Tint, _Emission;
        float _Sway, _SwayHeight, _MotionEnabled, _Glossiness;
        struct Input { float4 color : COLOR; float tip; };
        void vert(inout appdata_full v, out Input o)
        {
            UNITY_INITIALIZE_OUTPUT(Input, o);
            float3 origin = float3(unity_ObjectToWorld._m03, unity_ObjectToWorld._m13, unity_ObjectToWorld._m23);
            float phase = origin.x * 0.13 + origin.z * 0.11;
            o.tip = saturate(v.vertex.y / max(_SwayHeight, 0.01));
            float t = _Time.y * _MotionEnabled;
            float gust = sin(t * 1.3 + phase) * 0.7 + sin(t * 2.9 + phase * 1.7) * 0.3;
            float bend = pow(o.tip, 1.6) * _Sway * gust;
            v.vertex.x += bend;
            v.vertex.z += bend * 0.45 * cos(phase);
            o.color = v.color;
        }
        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            float3 albedo = IN.color.rgb;
            #ifndef UNITY_COLORSPACE_GAMMA
            albedo = GammaToLinearSpace(albedo);
            #endif
            o.Albedo = albedo * _Tint.rgb;
            o.Smoothness = _Glossiness;
            o.Metallic = 0;
            o.Emission = _Emission.rgb * (0.4 + IN.tip * 0.6);
        }
        ENDCG
    }
    FallBack "Diffuse"
}
