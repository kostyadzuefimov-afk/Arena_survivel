Shader "Custom/StochasticLit"
{
    Properties
    {
        _BaseMap ("Base Texture", 2D) = "white" {}
        _BaseColor ("Base Color", Color) = (1,1,1,1)
        _Tiling ("Tiling", Float) = 10.0
        _RotationStrength ("Rotation Strength", Range(0, 1)) = 1.0
        _OffsetStrength ("Offset Strength", Range(0, 1)) = 0.2
        [Normal] _NormalMap ("Normal Map", 2D) = "bump" {}
        _NormalScale ("Normal Scale", Range(0, 2)) = 1.0
    }
    SubShader
    {
        Tags { "RenderType"="Opaque" "RenderPipeline"="UniversalPipeline" }
        LOD 100

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode"="UniversalForward" }

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS
            #pragma multi_compile _ _MAIN_LIGHT_SHADOWS_CASCADE
            #pragma multi_compile _ _SHADOWS_SOFT

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            struct Attributes
            {
                float4 positionOS : POSITION;
                float2 uv : TEXCOORD0;
                float3 normalOS : NORMAL;
                float4 tangentOS : TANGENT;
            };

            struct Varyings
            {
                float4 positionCS : SV_POSITION;
                float2 uv : TEXCOORD0;
                float3 positionWS : TEXCOORD1;
                float3 normalWS : TEXCOORD2;
                float3 tangentWS : TEXCOORD3;
                float3 bitangentWS : TEXCOORD4;
            };

            TEXTURE2D(_BaseMap);
            SAMPLER(sampler_BaseMap);
            TEXTURE2D(_NormalMap);
            SAMPLER(sampler_NormalMap);

            CBUFFER_START(UnityPerMaterial)
                float4 _BaseMap_ST;
                float4 _BaseColor;
                float _Tiling;
                float _RotationStrength;
                float _OffsetStrength;
                float4 _NormalMap_ST;
                float _NormalScale;
            CBUFFER_END

            // ============================================
            // Функция стохастического тайлинга (4-way)
            // ============================================
            float2 StochasticTiling(float2 uv)
            {
                float2 scaledUV = uv * _Tiling;
                float2 cellID = floor(scaledUV);
                float2 localUV = frac(scaledUV);

                float random = frac(sin(dot(cellID, float2(12.9898, 78.233))) * 43758.5453);
                float random2 = frac(sin(dot(cellID, float2(39.3468, 11.135))) * 24634.6345);

                float quarterTurns = floor(random * 4.0);
                float angle = quarterTurns * 1.5707963;

                float s = sin(angle);
                float c = cos(angle);
                float2x2 rotationMatrix = float2x2(c, -s, s, c);

                float2 centeredUV = localUV - 0.5;
                float2 rotatedUV = mul(rotationMatrix, centeredUV);
                rotatedUV += 0.5;
                rotatedUV = frac(rotatedUV + 1.0);

                float2 randomOffset = float2(random, random2) - 0.5;
                rotatedUV += randomOffset * _OffsetStrength;
                rotatedUV = frac(rotatedUV + 1.0);

                return cellID + rotatedUV;
            }

            Varyings vert (Attributes input)
            {
                Varyings output;
                VertexPositionInputs positionInputs = GetVertexPositionInputs(input.positionOS.xyz);
                VertexNormalInputs normalInputs = GetVertexNormalInputs(input.normalOS, input.tangentOS);

                output.positionCS = positionInputs.positionCS;
                output.positionWS = positionInputs.positionWS;
                output.normalWS = normalInputs.normalWS;
                output.tangentWS = normalInputs.tangentWS;
                output.bitangentWS = normalInputs.bitangentWS;
                output.uv = input.uv;
                return output;
            }

            half4 frag (Varyings input) : SV_Target
            {
                float2 stochasticUV = StochasticTiling(input.uv);

                // Альбедо
                half4 baseMap = SAMPLE_TEXTURE2D(_BaseMap, sampler_BaseMap, stochasticUV);
                half3 albedo = baseMap.rgb * _BaseColor.rgb;

                // Нормали (сэмплируем по тем же стохастическим UV, чтобы карта совпадала с текстурой)
                half3 normalSample = UnpackNormalScale(
                    SAMPLE_TEXTURE2D(_NormalMap, sampler_NormalMap, stochasticUV),
                    _NormalScale
                );

                // Переводим нормаль из касательного пространства в мировое
                float3 worldNormal = normalSample.x * normalize(input.tangentWS)
                                   + normalSample.y * normalize(input.bitangentWS)
                                   + normalSample.z * normalize(input.normalWS);
                worldNormal = normalize(worldNormal);

                // ============================================
                // Базовое освещение URP
                // ============================================
                InputData inputData = (InputData)0;
                inputData.positionWS = input.positionWS;
                inputData.normalWS = worldNormal;
                inputData.viewDirectionWS = normalize(GetCameraPositionWS() - input.positionWS);
                inputData.shadowCoord = TransformWorldToShadowCoord(input.positionWS);
                inputData.fogCoord = 0;
                inputData.bakedGI = SampleSH(worldNormal);
                inputData.normalizedScreenSpaceUV = GetNormalizedScreenSpaceUV(input.positionCS);

                SurfaceData surfaceData = (SurfaceData)0;
                surfaceData.albedo = albedo;
                surfaceData.alpha = baseMap.a * _BaseColor.a;
                surfaceData.metallic = 0;
                surfaceData.smoothness = 0.5;
                surfaceData.occlusion = 1;
                surfaceData.emission = 0;
                surfaceData.normalTS = float3(0, 0, 1);
                surfaceData.clearCoatMask = 0;
                surfaceData.clearCoatSmoothness = 0;

                half4 color = UniversalFragmentPBR(inputData, surfaceData);
                return color;
            }
            ENDHLSL
        }

        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode"="ShadowCaster" }

            HLSLPROGRAM
            #pragma vertex ShadowPassVertex
            #pragma fragment ShadowPassFragment
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/Shaders/ShadowCasterPass.hlsl"
            ENDHLSL
        }

        Pass
        {
            Name "DepthOnly"
            Tags { "LightMode"="DepthOnly" }

            HLSLPROGRAM
            #pragma vertex DepthOnlyVertex
            #pragma fragment DepthOnlyFragment
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/Shaders/DepthOnlyPass.hlsl"
            ENDHLSL
        }
    }
}