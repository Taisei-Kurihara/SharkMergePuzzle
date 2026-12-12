// ===========================================================================
// SpriteOutline.shader
//
// 2D スプライトにアウトラインを描画するシェーダー
//
// 【特徴】
//   - 外側・内側の両エッジにアウトラインを描画
//   - ドーナッツ形状（内側に穴）・蹄鉄形状（凹型）どちらにも対応
//   - 透明ピクセルのうち、隣接する不透明ピクセルがあれば全てアウトライン対象
//     → 外側エッジ・内側の穴エッジ・凹部エッジを自動的にカバー
//
// 【重要な前提条件】
//   内側の穴（ドーナッツの中央など）にアウトラインを引くには、
//   SpriteRenderer の "Mesh Type" を "Full Rect" に設定すること。
//   "Tight" メッシュでは穴の内部ピクセルがレンダリングされないためアウトラインが出ない。
//   Inspector: SpriteRenderer > Sprite > 元スプライトの Texture Importer >
//              Sprite Mode > Mesh Type = Full Rect
//
// 【使い方】
//   1. SpriteRenderer の Material にこのシェーダーを使ったマテリアルをアサイン
//   2. 各パラメータを Inspector から調整
//
// 【スプライトアトラス使用時の注意】
//   _MainTex_TexelSize はアトラス全体のサイズを参照するため、
//   アウトラインの幅がアトラス解像度に依存します。
//   単体テクスチャ使用時と見た目が変わる場合は OutlineWidth を調整してください。
// ===========================================================================
Shader "Custom/SpriteOutline"
{
    Properties
    {
        [PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
        _Color ("Tint", Color) = (1,1,1,1)

        // --- アウトライン設定 ---
        _OutlineColor ("Outline Color", Color) = (0,0,0,1)
        _OutlineWidth ("Outline Width (px)", Range(0, 16)) = 2
        _AlphaThreshold ("Alpha Threshold", Range(0.001, 0.999)) = 0.1

        // --- Unity Sprite 標準プロパティ（変更不要） ---
        [MaterialToggle] PixelSnap ("Pixel snap", Float) = 0
        [HideInInspector] _RendererColor ("RendererColor", Color) = (1,1,1,1)
        [HideInInspector] _Flip ("Flip", Vector) = (1,1,1,1)
        [PerRendererData] _AlphaTex ("External Alpha", 2D) = "white" {}
        [PerRendererData] _EnableExternalAlpha ("Enable External Alpha", Float) = 0
    }

    SubShader
    {
        Tags
        {
            "Queue"           = "Transparent"
            "IgnoreProjector" = "True"
            "RenderType"      = "Transparent"
            "PreviewType"     = "Plane"
            "CanUseSpriteAtlas" = "True"
        }

        Cull Off
        Lighting Off
        ZWrite Off
        Blend One OneMinusSrcAlpha

        Pass
        {
            CGPROGRAM
            #pragma vertex SpriteVert
            #pragma fragment frag
            #pragma target 2.0
            #pragma multi_compile_instancing
            #pragma multi_compile_local _ PIXELSNAP_ON
            #pragma multi_compile _ ETC1_EXTERNAL_ALPHA
            #include "UnitySprites.cginc"

            // _MainTex_TexelSize は UnitySprites.cginc に含まれないため明示宣言
            float4  _MainTex_TexelSize;
            fixed4  _OutlineColor;
            float   _OutlineWidth;
            float   _AlphaThreshold;

            fixed4 frag(v2f IN) : SV_Target
            {
                // ---- 本体スプライトのサンプリング ----
                fixed4 c = SampleSpriteTexture(IN.texcoord) * IN.color;
                c.rgb *= c.a;   // プリマルチプライアルファ

                // ---- アウトライン判定 ----
                // 現在ピクセルが透明な場合のみ判定
                // （外側エッジ・内側の穴エッジ・凹部エッジ全て同一ロジックでカバー）
                if (c.a <= _AlphaThreshold)
                {
                    float2 ts = _MainTex_TexelSize.xy * _OutlineWidth;

                    // 8方向サンプリング（上下左右＋斜め4方向）
                    float maxA = 0.0;
                    maxA = max(maxA, SampleSpriteTexture(IN.texcoord + float2( ts.x,  0.0 )).a);
                    maxA = max(maxA, SampleSpriteTexture(IN.texcoord + float2(-ts.x,  0.0 )).a);
                    maxA = max(maxA, SampleSpriteTexture(IN.texcoord + float2( 0.0,   ts.y)).a);
                    maxA = max(maxA, SampleSpriteTexture(IN.texcoord + float2( 0.0,  -ts.y)).a);
                    maxA = max(maxA, SampleSpriteTexture(IN.texcoord + float2( ts.x,  ts.y)).a);
                    maxA = max(maxA, SampleSpriteTexture(IN.texcoord + float2(-ts.x,  ts.y)).a);
                    maxA = max(maxA, SampleSpriteTexture(IN.texcoord + float2( ts.x, -ts.y)).a);
                    maxA = max(maxA, SampleSpriteTexture(IN.texcoord + float2(-ts.x, -ts.y)).a);

                    // 隣接する不透明ピクセルが存在すればアウトライン色を返す
                    if (maxA > _AlphaThreshold)
                    {
                        fixed4 outline = _OutlineColor;
                        outline.rgb *= outline.a;   // プリマルチプライアルファ
                        return outline;
                    }
                }

                return c;
            }
            ENDCG
        }
    }
}
