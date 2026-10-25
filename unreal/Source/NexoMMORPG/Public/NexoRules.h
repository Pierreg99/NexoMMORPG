#pragma once
// Engine-independent rules in metres/seconds; also compiled by the standalone tests.
#include <algorithm>
#include <cmath>
#include <cstdint>
namespace NexoRules
{
    enum class Biome { Forest, Snow, Volcanic, Coast, Desert, Marsh, Astral, Hyper, Quantum, Haze, Endworld };
    constexpr double WalkRadius = 24.;
    inline bool InWalkArea(double x, double y) { return std::isfinite(x) && std::isfinite(y) && std::hypot(x,y) <= WalkRadius; }
    inline double Hash(double x, double y)
    {
        const double n = std::sin(x * 127.1 + y * 311.7) * 43758.5453;
        return n - std::floor(n);
    }
    inline double Noise(double x, double y)
    {
        const double ix = std::floor(x), iy = std::floor(y), fx = x - ix, fy = y - iy;
        const double u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy);
        const auto lerp = [](double a, double b, double t) { return a + (b - a) * t; };
        return lerp(lerp(Hash(ix, iy), Hash(ix + 1, iy), u), lerp(Hash(ix, iy + 1), Hash(ix + 1, iy + 1), u), v);
    }
    // Height for a given planar radius r. Height() passes the double radius; NexoOpenWorld passes Godot's
    // single-precision Vector2 length so its open-world decisions follow godot/scripts/world_rules.gd exactly.
    inline double HeightAt(Biome type, double x, double y, double r)
    {
        const double n = Noise(x*.055+17,y*.055+9), f = Noise(x*.22,y*.22)*.17;
        switch(type)
        {
        case Biome::Snow: return .6+n*3+std::max(0.,r-29)*(.35+Noise(x*.04,y*.04)*.8)+f;
        case Biome::Volcanic: return .1+n*1.4+std::max(0.,r-28)*.35-std::exp(-std::pow((x-38)/8,2))*4+f;
        case Biome::Coast: return 1.6+n*.65-std::max(0.,r-18)*.15+std::sin(x*.11+y*.08)*.35+f;
        case Biome::Desert: return 1.5+std::sin(x*.065+std::sin(y*.038))*1.5+std::sin(x*.16+y*.025)*.42+n*1.6+f;
        case Biome::Marsh: return -.27+n*.78+std::max(0.,r-38)*.08+f*.3;
        case Biome::Astral: return 1.5+n*1.4-std::max(0.,r-29)*1.7+std::max(0.,r-60)*1.7+f;
        case Biome::Hyper: return 1.3+n*.8+std::sin(x*.14)*std::cos(y*.14)*.45+std::max(0.,r-30)*.35;
        case Biome::Quantum: return 1+n*.65+std::sin(r*.19)*.3+std::max(0.,r-32)*.15;
        case Biome::Haze: return .8+n*1.7+f+std::max(0.,r-28)*.55;
        case Biome::Endworld: return 1.8+n*.5+std::sin(r*.12)*.2+std::max(0.,r-30)*.7;
        default: return .3+n*2+std::max(0.,r-32)*.15+f;
        }
    }
    inline double Height(Biome type, double x, double y) { return HeightAt(type, x, y, std::hypot(x,y)); }
    struct Progress { std::uint8_t Anchors = 0; bool Rewarded = false; };
    inline bool Activate(Progress& p, int index, double distance)
    {
        if(index < 0 || index > 2 || !std::isfinite(distance) || distance < 0 || distance > 2.5 || (p.Anchors & (1 << index))) return false;
        p.Anchors = static_cast<std::uint8_t>(p.Anchors | (1 << index)); return true;
    }
    inline bool Claim(Progress& p, double distance)
    {
        if(p.Anchors != 7 || p.Rewarded || !std::isfinite(distance) || distance < 0 || distance > 3) return false;
        p.Rewarded = true; return true;
    }
    inline double CooldownRemaining(double now, double readyAt) { return std::max(0., readyAt - now); }
    inline bool CanCast(double now, double readyAt) { return std::isfinite(now) && std::isfinite(readyAt) && now >= readyAt; }
    inline bool EndworldUnlocked(const Progress& hyper, const Progress& quantum, const Progress& haze)
    { return hyper.Rewarded && quantum.Rewarded && haze.Rewarded; }
    inline double DamagedHealth(double health, double damage, bool shield, double maximum = 100.)
    {
        if(!std::isfinite(health) || !std::isfinite(damage) || !std::isfinite(maximum)) return 0.;
        return std::clamp(health - (shield ? 0. : std::max(0.,damage)),0.,std::max(1.,maximum));
    }
    // Low-frequency ground variation shared with godot/shaders/terrain.gdshader and the Unity terrain shader.
    inline double MacroNoise(double x, double y)
    {
        return std::sin(x*.031+std::sin(y*.023)*2.)*.5+std::sin(y*.047-x*.017)*.35+std::sin((x+y)*.083)*.15;
    }
    struct GroundLayers { double Rock = 0, Wet = 0, Patch = 0; };
    // Vertex weights for the layered ground: exposed rock on steep slopes (stricter on snowfields),
    // the damp band above the Tideglass/Umbral water line and the patch-tint mask.
    inline GroundLayers Layers(Biome type, double x, double y, double normalUp)
    {
        const auto smooth = [](double a, double b, double v) { const double t = std::clamp((v-a)/(b-a),0.,1.); return t*t*(3-2*t); };
        const bool snow = type == Biome::Snow;
        const double macro = MacroNoise(x,y);
        const double level = type == Biome::Coast || type == Biome::Marsh ? -.7 : -100.;
        GroundLayers layers;
        layers.Rock = smooth(snow ? .3 : .18, snow ? .5 : .36, 1-std::clamp(normalUp,0.,1.)+macro*.05);
        layers.Wet = 1-smooth(level,level+.9,Height(type,x,y));
        layers.Patch = smooth(-.35,.55,macro);
        return layers;
    }
    // Worldscale experience curve; identical to godot/scripts/world_rules.gd and worldscale.json.
    constexpr int MaxLevel = 30;
    inline int XpForLevel(int level)
    {
        const long steps = std::clamp(level,1,MaxLevel)-1;
        return static_cast<int>(80*steps+20*steps*(steps-1));
    }
    inline int LevelForXp(long long xp)
    {
        int level = 1;
        while(level < MaxLevel && xp >= XpForLevel(level+1)) ++level;
        return level;
    }
    inline double MaxHealth(int level) { return 100. + 8. * (std::clamp(level,1,MaxLevel)-1); }
    inline double DamageScale(int level) { return 1. + .04 * (std::clamp(level,1,MaxLevel)-1); }
    inline int PatrolReward(int worldIndex) { return 20 + 6 * std::clamp(worldIndex,0,11); }
    constexpr int GuardianReward = 60, BossReward = 250;
    inline int PatrolCount(int worldIndex) { return worldIndex >= 8 ? 5 : worldIndex >= 4 ? 4 : 3; }
    inline double PatrolHealth(int worldIndex) { return 40. + 12. * std::clamp(worldIndex,0,11); }
    inline double PatrolDamage(int worldIndex) { return 6. + std::clamp(worldIndex,0,11); }
}
