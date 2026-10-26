using System;

namespace Nexo.Core
{
    /// <summary>Engine-independent rules in metres and seconds; identical to godot/scripts/world_rules.gd
    /// and unreal/Source/NexoMMORPG/Public/NexoRules.h. Height(x, z) uses the catalog's horizontal axes.</summary>
    public static class NexoRules
    {
        public const double WalkRadius = 24.0;
        public const int MaxLevel = 30;
        public const int GuardianReward = 60, BossReward = 250;

        public static double Hash(double x, double y)
        {
            double n = Math.Sin(x * 127.1 + y * 311.7) * 43758.5453;
            return n - Math.Floor(n);
        }

        public static double Noise(double x, double y)
        {
            double ix = Math.Floor(x), iy = Math.Floor(y), fx = x - ix, fy = y - iy;
            double u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy);
            double Lerp(double a, double b, double t) => a + (b - a) * t;
            return Lerp(Lerp(Hash(ix, iy), Hash(ix + 1, iy), u), Lerp(Hash(ix, iy + 1), Hash(ix + 1, iy + 1), u), v);
        }

        public static double Height(int biome, double x, double y)
        {
            double r = Math.Sqrt(x * x + y * y), n = Noise(x * .055 + 17, y * .055 + 9), f = Noise(x * .22, y * .22) * .17;
            switch (biome)
            {
                case 1: return .6 + n * 3 + Math.Max(0, r - 29) * (.35 + Noise(x * .04, y * .04) * .8) + f;
                case 2: return .1 + n * 1.4 + Math.Max(0, r - 28) * .35 - Math.Exp(-Math.Pow((x - 38) / 8, 2)) * 4 + f;
                case 3: return 1.6 + n * .65 - Math.Max(0, r - 18) * .15 + Math.Sin(x * .11 + y * .08) * .35 + f;
                case 4: return 1.5 + Math.Sin(x * .065 + Math.Sin(y * .038)) * 1.5 + Math.Sin(x * .16 + y * .025) * .42 + n * 1.6 + f;
                case 5: return -.27 + n * .78 + Math.Max(0, r - 38) * .08 + f * .3;
                case 6: return 1.5 + n * 1.4 - Math.Max(0, r - 29) * 1.7 + Math.Max(0, r - 60) * 1.7 + f;
                case 7: return 1.3 + n * .8 + Math.Sin(x * .14) * Math.Cos(y * .14) * .45 + Math.Max(0, r - 30) * .35;
                case 8: return 1 + n * .65 + Math.Sin(r * .19) * .3 + Math.Max(0, r - 32) * .15;
                case 9: return .8 + n * 1.7 + f + Math.Max(0, r - 28) * .55;
                case 10: return 1.8 + n * .5 + Math.Sin(r * .12) * .2 + Math.Max(0, r - 30) * .7;
                default: return .3 + n * 2 + Math.Max(0, r - 32) * .15 + f;
            }
        }

        public static bool InWalkArea(double x, double y) => !double.IsNaN(x) && !double.IsNaN(y) && !double.IsInfinity(x) && !double.IsInfinity(y) && Math.Sqrt(x * x + y * y) <= WalkRadius;
        static bool Finite(double v) => !double.IsNaN(v) && !double.IsInfinity(v);

        public static bool Activate(RegionProgress p, int anchor, double distance)
        {
            if (anchor < 0 || anchor > 2 || !Finite(distance) || distance < 0 || distance > 2.5 || (p.Anchors & (1 << anchor)) != 0) return false;
            p.Anchors |= 1 << anchor;
            return true;
        }

        public static bool Claim(RegionProgress p, double distance)
        {
            if (p.Anchors != 7 || p.Claimed || !Finite(distance) || distance < 0 || distance > 3) return false;
            p.Claimed = true;
            return true;
        }

        public static bool CanCast(double now, double readyAt) => Finite(now) && Finite(readyAt) && now >= readyAt;

        public static double DamagedHealth(double health, double damage, bool shield, double maximum = 100)
        {
            if (!Finite(health) || !Finite(damage) || !Finite(maximum)) return 0;
            return Math.Min(Math.Max(health - (shield ? 0 : Math.Max(0, damage)), 0), Math.Max(1, maximum));
        }

        // Worldscale experience curve; identical to the Godot and Unreal clients and worldscale.json.
        public static int XpForLevel(int level)
        {
            long steps = Math.Min(Math.Max(level, 1), MaxLevel) - 1;
            return (int)(80 * steps + 20 * steps * (steps - 1));
        }

        public static int LevelForXp(long xp)
        {
            int level = 1;
            while (level < MaxLevel && xp >= XpForLevel(level + 1)) level++;
            return level;
        }

        static int Clamp(int v, int a, int b) => Math.Min(Math.Max(v, a), b);
        public static double MaxHealth(int level) => 100.0 + 8.0 * (Clamp(level, 1, MaxLevel) - 1);
        public static double DamageScale(int level) => 1.0 + .04 * (Clamp(level, 1, MaxLevel) - 1);
        public static int PatrolReward(int world) => 20 + 6 * Clamp(world, 0, 11);
        public static int PatrolCount(int world) => world >= 8 ? 5 : world >= 4 ? 4 : 3;
        public static double PatrolHealth(int world) => 40.0 + 12.0 * Clamp(world, 0, 11);
        public static double PatrolDamage(int world) => 6.0 + Clamp(world, 0, 11);
        // Ability damage by mode (0-8) and area radius in metres, matching the Godot client (scripts/balance.py).
        public static readonly int[] AbilityDamage = { 24, 22, 10, 26, 0, 32, 36, 18, 48 };
        public static double AbilityRadius(int mode) => mode == 1 || mode == 5 || mode == 7 ? 7.5 : 5.5;
    }
}
