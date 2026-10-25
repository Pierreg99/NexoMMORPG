// Plain lit color with emission and optional transparency for anchors, portals, effects, water and lava.
Shader "Nexo/Surface"
{
    Properties
    {
        _Color ("Color", Color) = (1,1,1,1)
        _Emission ("Emission", Color) = (0,0,0,1)
        _Glossiness ("Smoothness", Range(0,1)) = 0.4
        _Metallic ("Metallic", Range(0,1)) = 0
        _Wave ("Animated surface (0/1)", Float) = 0
        _MotionEnabled ("Motion enabled", Float) = 1
    }
    SubShader
    {
        Tags { "RenderType"="Transparent" "Queue"="Transparent" }
        ZWrite On
        CGPROGRAM
        #pragma surface surf Standard alpha:fade vertex:vert
        #pragma multi_compile_instancing
        #pragma target 3.0
        fixed4 _Color, _Emission;
        float _Glossiness, _Metallic, _Wave, _MotionEnabled;
        struct Input { float3 worldPos; };
        void vert(inout appdata_full v)
        {
            float3 world = mul(unity_ObjectToWorld, v.vertex).xyz;
            float t = _Time.y * _MotionEnabled;
            v.vertex.y += _Wave * (sin(world.x * 0.45 + t) * 0.06 + cos(world.z * 0.32 + t * 0.7) * 0.04);
        }
        void surf(Input IN, inout SurfaceOutputStandard o)
        {
            float t = _Time.y * _MotionEnabled;
            float ripple = _Wave * (sin(IN.worldPos.x * 1.7 + t * 1.3) + cos(IN.worldPos.z * 1.3 - t)) * 0.08;
            o.Albedo = _Color.rgb;
            o.Alpha = _Color.a;
            o.Normal = normalize(float3(ripple, ripple * 0.5, 1));
            o.Emission = _Emission.rgb;
            o.Smoothness = _Glossiness;
            o.Metallic = _Metallic;
        }
        ENDCG
    }
    FallBack "Transparent/Diffuse"
}
