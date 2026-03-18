// curve_neighbor_linestrip.glsl
// Curved Plexus — ベジェカーブ束

// Vectors タブで自動宣言:
//   uBendAmount (.x = カーブの曲がり量)
//   uMaxNebrs   (.x = 最大近傍数)
//   uSamples    (.x = カーブのサンプル数)
//   uStrands    (.x = 1接続あたりの束数)

void main()
{
    uint id = TDIndex();
    if (id >= TDNumElements()) return;

    uint MAX_NEBRS = uint(uMaxNebrs.x);
    uint SAMPLES   = uint(uSamples.x);
    uint SEGMENTS  = SAMPLES - 1u;
    uint STRANDS   = uint(uStrands.x);

    vec3 posA = TDInPoint_P(0, id);
    float numNebrs = TDInPoint_NumNebrs(0, id);

    for (uint n = 0u; n < MAX_NEBRS; n++) {
        if (float(n) < numNebrs) {
            uint nebrId = uint(TDInPoint_Nebr(0, id, n));
            vec3 posB = TDInPoint_P(0, nebrId);

            // XY平面の法線方向（A→BとB→Aで同じ方向にする）
            uint lo = min(id, nebrId);
            uint hi = max(id, nebrId);
            vec3 loPos = id < nebrId ? posA : posB;
            vec3 hiPos = id < nebrId ? posB : posA;
            vec3 dir = hiPos - loPos;  // 常に lo→hi 方向
            float dist = length(dir);
            float dirLen2D = length(vec2(dir.xy));
            vec3 perp = dirLen2D > 0.0001
                ? vec3(-dir.y, dir.x, 0.0) / dirLen2D
                : vec3(0.0, 1.0, 0.0);

            float s = fract(float(lo * 7u + hi * 13u) * 0.1) > 0.5 ? 1.0 : -1.0;

            for (uint strand = 0u; strand < STRANDS; strand++) {
                uint strandConnIdx = (id * MAX_NEBRS + n) * STRANDS + strand;
                uint baseVert = strandConnIdx * SAMPLES;
                uint baseLine = strandConnIdx * SEGMENTS;

                // 接続ごとのランダムなベース曲がり量 + ストランドで微変化
                float connHash = fract(float(lo * 31u + hi * 59u) * 0.0073);
                float baseBend = 0.2 + connHash * 3.0;  // 0.2 ~ 3.2 (接続ごとにランダム)
                float strandSpread = STRANDS > 1u
                    ? (float(strand) / float(STRANDS - 1u) - 0.5) * 0.3  // -0.15 ~ 0.15
                    : 0.0;
                float bendMul = s * (baseBend + strandSpread);
                vec3 offset = perp * dist * uBendAmount.x * bendMul;

                for (uint i = 0u; i < SAMPLES; i++) {
                    float t = float(i) / float(SAMPLES - 1);
                    vec3 pos = mix(posA, posB, t) + 2.0 * (1.0 - t) * t * offset;

                    // U座標 = 端→0, 中央→1, 端→0
                    float u = 1.0 - abs(t * 2.0 - 1.0);
                    vec4 col = texelFetch(sTDColorMap, ivec2(int(u * 255.0), 0), 0);

                    oTDPoint_P[baseVert + i]     = pos;
                    oTDPoint_Color[baseVert + i] = col;
                }

                for (uint i = 0u; i < SEGMENTS; i++) {
                    I[(baseLine + i) * 2u]      = baseVert + i;
                    I[(baseLine + i) * 2u + 1u] = baseVert + i + 1u;
                }
            }
        } else {
            for (uint strand = 0u; strand < STRANDS; strand++) {
                uint strandConnIdx = (id * MAX_NEBRS + n) * STRANDS + strand;
                uint baseVert = strandConnIdx * SAMPLES;
                uint baseLine = strandConnIdx * SEGMENTS;

                for (uint i = 0u; i < SAMPLES; i++) {
                    oTDPoint_P[baseVert + i]     = posA;
                    oTDPoint_Color[baseVert + i] = vec4(0.0);
                }
                for (uint i = 0u; i < SEGMENTS; i++) {
                    I[(baseLine + i) * 2u]      = baseVert;
                    I[(baseLine + i) * 2u + 1u] = baseVert;
                }
            }
        }
    }
}
