using System;
using System.Collections.Generic;

namespace Nexo.Core
{
    /// <summary>Worldscale flora geometry and scatter, a line-by-line port of
    /// unreal/Source/NexoMMORPG/Public/NexoFlora.h. Y-up metres; cross(B-A, C-A) follows each normal.
    /// The parity test compares this port with the native C++ build vertex by vertex.</summary>
    public static class NexoFlora
    {
        public const double Tau = 6.283185307179586;
        const double Pi = 3.141592653589793;

        public struct Vec3
        {
            public double X, Y, Z;
            public Vec3(double x, double y, double z) { X = x; Y = y; Z = z; }
            public static Vec3 operator +(Vec3 a, Vec3 b) => new Vec3(a.X + b.X, a.Y + b.Y, a.Z + b.Z);
            public static Vec3 operator -(Vec3 a, Vec3 b) => new Vec3(a.X - b.X, a.Y - b.Y, a.Z - b.Z);
            public static Vec3 operator *(Vec3 a, double s) => new Vec3(a.X * s, a.Y * s, a.Z * s);
            public static Vec3 operator *(Vec3 a, Vec3 b) => new Vec3(a.X * b.X, a.Y * b.Y, a.Z * b.Z);
            public double Dot(Vec3 o) => X * o.X + Y * o.Y + Z * o.Z;
            public Vec3 Cross(Vec3 o) => new Vec3(Y * o.Z - Z * o.Y, Z * o.X - X * o.Z, X * o.Y - Y * o.X);
            public double Length() => Math.Sqrt(Dot(this));
            public Vec3 Normalized() { double l = Length(); return l > 1e-12 ? this * (1.0 / l) : new Vec3(0, 1, 0); }
            public bool Finite() => !double.IsNaN(X + Y + Z) && !double.IsInfinity(X + Y + Z);
        }

        public struct Color
        {
            public double R, G, B;
            public Color(double r, double g, double b) { R = r; G = g; B = b; }
            public static readonly Color White = new Color(1, 1, 1);
            public Color Shade(double a) => new Color(R * a, G * a, B * a);
            public Color Lerp(Color o, double t) => new Color(R + (o.R - R) * t, G + (o.G - G) * t, B + (o.B - B) * t);
            public Color Lightened(double a) => new Color(R + (1 - R) * a, G + (1 - G) * a, B + (1 - B) * a);
        }

        public static Color Hex(string text)
        {
            if (text == null || text.Length != 7 || text[0] != '#') return Color.White;
            double Byte(int i) => Convert.ToInt32(text.Substring(i, 2), 16) / 255.0;
            return new Color(Byte(1), Byte(3), Byte(5));
        }

        public struct Vertex { public Vec3 P, N; public Color C; public double U, V; }

        /// <summary>Triangle list: every three vertices form one triangle.</summary>
        public sealed class Mesh
        {
            public readonly List<Vertex> Vertices = new List<Vertex>();
            public int Triangles => Vertices.Count / 3;
        }

        /// <summary>Primary surface (bark, stone, foliage) and an optional canopy surface.</summary>
        public sealed class Model
        {
            public readonly Mesh Primary = new Mesh(), Canopy = new Mesh();
            public int Triangles => Primary.Triangles + Canopy.Triangles;
        }

        /// <summary>PCG32, bit-identical to the C++ Random.</summary>
        public sealed class Random
        {
            ulong state;
            public Random(ulong seed) { Next(); state += seed; Next(); }
            public uint Next()
            {
                ulong old = state;
                state = unchecked(old * 6364136223846793005UL + 1442695040888963407UL);
                uint xor = (uint)(((old >> 18) ^ old) >> 27);
                int rot = (int)(old >> 59);
                return (xor >> rot) | (xor << ((32 - rot) & 31));
            }
            public double Unit() => Next() / 4294967296.0;
            public double Range(double a, double b) => a + (b - a) * Unit();
            public int Int(int a, int b) => a + (int)(Next() % (uint)(b - a + 1));
        }

        public static double Noise3(Vec3 p, uint seed)
        {
            double H(double x, double y, double z)
            {
                double n = Math.Sin(x * 127.1 + y * 311.7 + z * 74.7 + seed * .013) * 43758.5453;
                return (n - Math.Floor(n)) * 2 - 1;
            }
            double X = Math.Floor(p.X), Y = Math.Floor(p.Y), Z = Math.Floor(p.Z);
            double S(double t) => t * t * (3 - 2 * t);
            double U = S(p.X - X), V = S(p.Y - Y), W = S(p.Z - Z);
            double L(double a, double b, double t) => a + (b - a) * t;
            return L(L(L(H(X, Y, Z), H(X + 1, Y, Z), U), L(H(X, Y + 1, Z), H(X + 1, Y + 1, Z), U), V),
                     L(L(H(X, Y, Z + 1), H(X + 1, Y, Z + 1), U), L(H(X, Y + 1, Z + 1), H(X + 1, Y + 1, Z + 1), U), V), W);
        }

        static void Emit(Mesh m, Vertex a, Vertex b, Vertex c)
        {
            Vec3 facing = (b.P - a.P).Cross(c.P - a.P);
            bool flip = facing.Dot(a.N + b.N + c.N) < 0;
            m.Vertices.Add(a);
            m.Vertices.Add(flip ? c : b);
            m.Vertices.Add(flip ? b : c);
        }
        static Vertex Vx(Vec3 p, Vec3 n, Color c, double u = 0, double v = 0) => new Vertex { P = p, N = n.Normalized(), C = c, U = u, V = v };
        static Vec3 V3(double x, double y, double z) => new Vec3(x, y, z);
        static readonly Vec3 Up = new Vec3(0, 1, 0);

        static void Flat(Mesh m, Vec3 a, Vec3 b, Vec3 c, Color ca, Color cb, Color cc, Vec3? interior = null)
        {
            Vec3 n = (b - a).Cross(c - a).Normalized();
            if (interior.HasValue && n.Dot((a + b + c) * (1.0 / 3) - interior.Value) < 0) n = n * -1.0;
            Emit(m, Vx(a, n, ca), Vx(b, n, cb), Vx(c, n, cc));
        }

        static void Tube(Mesh m, List<Vec3> points, List<double> radii, int sides, Color bottom, Color top, double rib = 1, double vScale = .5)
        {
            int count = points.Count;
            Vec3 t = (points[1] - points[0]).Normalized();
            Vec3 u = t.Cross(Math.Abs(t.Y) > .9 ? V3(1, 0, 0) : V3(0, 1, 0)).Normalized();
            var rings = new List<(Vec3 p, Vec3 n)[]>();
            var lengths = new List<double>();
            double length = 0;
            for (int i = 0; i < count; ++i)
            {
                if (i > 0) length += (points[i] - points[i - 1]).Length();
                lengths.Add(length);
                Vec3 tan = (points[Math.Min(i + 1, count - 1)] - points[i > 0 ? i - 1 : 0]).Normalized();
                u = (u - tan * u.Dot(tan)).Normalized();
                Vec3 w = tan.Cross(u);
                var ring = new (Vec3, Vec3)[sides + 1];
                for (int s = 0; s <= sides; ++s)
                {
                    double a = Tau * s / sides;
                    Vec3 dir = u * Math.Cos(a) + w * Math.Sin(a);
                    ring[s] = (points[i] + dir * (radii[i] * (s % 2 == 1 ? rib : 1.0)), dir);
                }
                rings.Add(ring);
            }
            for (int i = 0; i + 1 < count; ++i)
            {
                Color c0 = bottom.Lerp(top, (double)i / (count - 1)), c1 = bottom.Lerp(top, (double)(i + 1) / (count - 1));
                for (int s = 0; s < sides; ++s)
                {
                    var a0 = rings[i][s]; var a1 = rings[i][s + 1]; var b0 = rings[i + 1][s]; var b1 = rings[i + 1][s + 1];
                    double u0 = (double)s / sides, u1 = (double)(s + 1) / sides;
                    Emit(m, Vx(a0.p, a0.n, c0, u0, lengths[i] * vScale), Vx(b0.p, b0.n, c1, u0, lengths[i + 1] * vScale), Vx(a1.p, a1.n, c0, u1, lengths[i] * vScale));
                    Emit(m, Vx(a1.p, a1.n, c0, u1, lengths[i] * vScale), Vx(b0.p, b0.n, c1, u0, lengths[i + 1] * vScale), Vx(b1.p, b1.n, c1, u1, lengths[i + 1] * vScale));
                }
            }
        }

        static List<Vec3> Branch(Random r, Vec3 start, Vec3 direction, double length, int segments, double curl)
        {
            var points = new List<Vec3> { start };
            Vec3 dir = direction.Normalized(), at = start;
            for (int i = 0; i < segments; ++i)
            {
                dir = (dir + V3(r.Range(-curl, curl), r.Range(-curl * .3, curl * .5), r.Range(-curl, curl))).Normalized();
                at = at + dir * (length / segments);
                points.Add(at);
            }
            return points;
        }

        static List<double> Taper(int count, double b, double top)
        {
            var radii = new List<double>();
            for (int i = 0; i < count; ++i) radii.Add(b + (top - b) * Math.Pow((double)i / (count - 1), .85));
            return radii;
        }

        static void Blob(Mesh m, Vec3 center, Vec3 size, uint seed, Color b, int cards = 0, double cardSize = .4)
        {
            const int Rings = 6, Radial = 10;
            var grid = new Vertex[Rings + 1, Radial + 1];
            for (int ri = 0; ri <= Rings; ++ri) for (int s = 0; s <= Radial; ++s)
            {
                double phi = Pi * ri / Rings, theta = Tau * s / Radial;
                Vec3 n = V3(Math.Sin(phi) * Math.Cos(theta), Math.Cos(phi), Math.Sin(phi) * Math.Sin(theta));
                Vec3 p = n * (1 + Noise3(n * 1.7 + V3(3.1, 1.7, 5.3), seed) * .35);
                p.Y = Math.Max(p.Y, -.55);
                grid[ri, s] = Vx(center + p * size, n, b.Shade(.5 + .62 * (n.Y + 1) * .5));
            }
            for (int ri = 0; ri < Rings; ++ri) for (int s = 0; s < Radial; ++s)
            {
                Emit(m, grid[ri, s], grid[ri + 1, s], grid[ri, s + 1]);
                Emit(m, grid[ri, s + 1], grid[ri + 1, s], grid[ri + 1, s + 1]);
            }
            var r = new Random(seed);
            for (int i = 0; i < cards; ++i)
            {
                Vec3 n = V3(r.Range(-1, 1), r.Range(-.35, 1), r.Range(-1, 1)).Normalized();
                Vec3 at = center + n * size * r.Range(.88, 1.12);
                Vec3 side = n.Cross(Math.Abs(n.Y) < .95 ? V3(0, 1, 0) : V3(1, 0, 0)).Normalized() * cardSize;
                Vec3 up = n.Cross(side).Normalized() * cardSize;
                Color shade = b.Shade((.62 + .6 * (n.Y + 1) * .5) * r.Range(.85, 1.1));
                Vec3 nn = (n + V3(0, .6, 0)).Normalized();
                Emit(m, Vx(at - side - up * .3, nn, shade), Vx(at + side - up * .3, nn, shade), Vx(at + up * 1.1, nn, shade.Lightened(.08)));
            }
        }

        static void Blade(Mesh m, Vec3 b, double dx, double dz, double height, double width, double bend, Color bottom, Color top, int segments = 3)
        {
            Vec3 side = V3(-dz, 0, dx) * width;
            Vec3 pl = b - side, pr = b + side;
            Vec3 n = (V3(dx, 0, dz) * -.4 + V3(0, 1, 0)).Normalized();
            for (int i = 1; i <= segments; ++i)
            {
                double t = (double)i / segments;
                Vec3 center = b + V3(dx * bend * t * t, height * t, dz * bend * t * t);
                double w = 1 - t * (i == segments ? .92 : .55);
                Vec3 l = center - side * w, rt = center + side * w;
                Color c0 = bottom.Lerp(top, (double)(i - 1) / segments), c1 = bottom.Lerp(top, t);
                Emit(m, Vx(pl, n, c0), Vx(pr, n, c0), Vx(rt, n, c1));
                Emit(m, Vx(pl, n, c0), Vx(rt, n, c1), Vx(l, n, c1));
                pl = l; pr = rt;
            }
        }

        static void Prism(Mesh m, Vec3 b, Vec3 axis, double radius, double height, double tip, int sides, Color bottom, Color top)
        {
            axis = axis.Normalized();
            Vec3 u = axis.Cross(Math.Abs(axis.Y) < .9 ? V3(1, 0, 0) : V3(0, 0, -1)).Normalized();
            Vec3 w = axis.Cross(u);
            var low = new List<Vec3>(); var high = new List<Vec3>();
            for (int s = 0; s < sides; ++s)
            {
                double a = Tau * s / sides;
                Vec3 d = u * Math.Cos(a) + w * Math.Sin(a);
                low.Add(b + d * radius);
                high.Add(b + d * (radius * .92) + axis * height);
            }
            Vec3 apex = b + axis * (height + tip), core = b + axis * (height * .5), cap = b + axis * height;
            Color mid = bottom.Lerp(top, .7);
            for (int s = 0; s < sides; ++s)
            {
                int n = (s + 1) % sides;
                Flat(m, low[s], high[s], low[n], bottom, mid, bottom, core);
                Flat(m, low[n], high[s], high[n], bottom, mid, mid, core);
                if (tip > .001) Flat(m, high[s], apex, high[n], mid, top, mid, core);
                else Flat(m, high[s], cap, high[n], top, top, top, core);
            }
        }

        // ------------------------------------------------------------------ kinds

        public static Model Grass(uint seed, Color bottom, Color top, int blades = 11, double height = .55, double width = .035, double spread = .28, double bend = .22)
        {
            var o = new Model(); var r = new Random(seed);
            for (int i = 0; i < blades; ++i)
            {
                double a = r.Unit() * Tau, dx = Math.Cos(a), dz = Math.Sin(a), dist = r.Unit() * spread;
                double h = height * r.Range(.6, 1.15), w = width * r.Range(.8, 1.2), b = bend * r.Range(.5, 1.4);
                Color c0 = bottom.Shade(r.Range(.85, 1.1)), c1 = top.Shade(r.Range(.85, 1.12));
                Blade(o.Primary, V3(dx * dist, 0, dz * dist), dx, dz, h, w, b, c0, c1);
            }
            return o;
        }

        public static Model Flower(uint seed, Color petal, Color centerColor, Color stem)
        {
            var o = new Model(); var r = new Random(seed); Mesh m = o.Primary;
            int count = r.Int(3, 5);
            for (int f = 0; f < count; ++f)
            {
                Vec3 b = V3(r.Range(-.18, .18), 0, r.Range(-.18, .18));
                double h = r.Range(.25, .48);
                Vec3 lean = V3(r.Range(-.06, .06), 0, r.Range(-.06, .06));
                Tube(m, new List<Vec3> { b, b + lean * .5 + V3(0, h * .5, 0), b + lean + V3(0, h, 0) }, new List<double> { .012, .01, .008 }, 4, stem.Shade(.6), stem);
                Vec3 head = b + lean + V3(0, h, 0), below = head - V3(0, 1, 0);
                int petals = 5 + r.Int(0, 2);
                Color tint = petal.Shade(r.Range(.88, 1.1));
                for (int p = 0; p < petals; ++p)
                {
                    double a = Tau * p / petals + r.Unit() * .2;
                    Vec3 out1 = V3(Math.Cos(a), .28, Math.Sin(a)) * .075, side = V3(-Math.Sin(a), 0, Math.Cos(a)) * .03;
                    Flat(m, head, head + out1 + side, head + out1 * 1.35, tint.Shade(.85), tint, tint.Lightened(.1), below);
                    Flat(m, head, head + out1 * 1.35, head + out1 - side, tint.Shade(.85), tint.Lightened(.1), tint, below);
                }
                Prism(m, head - V3(0, .01, 0), V3(0, 1, 0), .022, .02, .012, 5, centerColor, centerColor.Lightened(.2));
                for (int leaf = 0; leaf < 2; ++leaf)
                {
                    double a = r.Unit() * Tau;
                    Blade(m, b + V3(0, .02, 0), Math.Cos(a), Math.Sin(a), .14, .02, .08, stem.Shade(.7), stem, 2);
                }
            }
            return o;
        }

        public static Model Shrub(uint seed, Color leaf, int lumps = 4)
        {
            var o = new Model(); var r = new Random(seed);
            for (int i = 0; i < lumps; ++i)
            {
                double a = Tau * i / lumps + r.Unit() * .6, dist = r.Range(.15, .4), size = r.Range(.38, .58);
                Blob(o.Primary, V3(Math.Cos(a) * dist, size * .72, Math.Sin(a) * dist), V3(size, size * .8, size), seed + (uint)i * 31, leaf.Shade(r.Range(.88, 1.1)), 16, .16);
            }
            return o;
        }

        public static Model Broadleaf(uint seed, Color bark, Color leaf, double height = 6.5)
        {
            var o = new Model(); var r = new Random(seed);
            var trunk = Branch(r, V3(0, 0, 0), V3(0, 1, 0), height * .62, 5, .08);
            trunk[0] = V3(0, -.25, 0);
            var radii = Taper(trunk.Count, .42, .17); radii[0] = .55;
            Tube(o.Primary, trunk, radii, 9, bark.Shade(.55), bark);
            var ends = new List<Vec3> { trunk[trunk.Count - 1] + V3(0, .6, 0) };
            for (int b = 0; b < 4; ++b)
            {
                double a = Tau * b / 4 + r.Unit() * .7;
                var limb = Branch(r, trunk[3 + b % 2], V3(Math.Cos(a), .9, Math.Sin(a)), height * r.Range(.26, .36), 3, .14);
                Tube(o.Primary, limb, Taper(limb.Count, .16, .05), 6, bark.Shade(.7), bark);
                ends.Add(limb[limb.Count - 1]);
            }
            for (int i = 0; i < ends.Count; ++i)
            {
                double size = height * r.Range(.2, .26) * (i == 0 ? 1.2 : 1.0);
                Blob(o.Canopy, ends[i], V3(size, size * .78, size), seed + (uint)i * 17, leaf.Shade(r.Range(.86, 1.08)), 44, .34);
            }
            return o;
        }

        public static Model Conifer(uint seed, Color bark, Color needles, bool snow = false, double height = 9)
        {
            var o = new Model(); var r = new Random(seed);
            Tube(o.Primary, new List<Vec3> { V3(0, -.3, 0), V3(0, height * .3, 0), V3(0, height * .95, 0) }, new List<double> { .36, .24, .05 }, 8, bark.Shade(.55), bark);
            const int Tiers = 6, Segments = 12;
            for (int t = 0; t < Tiers; ++t)
            {
                double k = (double)t / Tiers;
                double top = height * (.42 + .62 * k) + .6, bottom = height * (.18 + .6 * k);
                double radius = height * (.3 - .23 * k) * r.Range(.92, 1.08);
                Vec3 apex = V3(r.Range(-.05, .05), top, r.Range(-.05, .05));
                var rim = new List<Vec3>();
                for (int s = 0; s < Segments; ++s)
                {
                    double a = Tau * s / Segments + t * .4, rr = radius * (s % 2 == 1 ? .74 : 1.0) * r.Range(.9, 1.1);
                    rim.Add(V3(Math.Cos(a) * rr, bottom - (s % 2 == 1 ? 0.0 : .35) * radius * .5, Math.Sin(a) * rr));
                }
                Vec3 inner = V3(0, bottom + (top - bottom) * .25, 0), below = V3(0, bottom - radius, 0), above = inner + V3(0, radius, 0);
                for (int s = 0; s < Segments; ++s)
                {
                    int n = (s + 1) % Segments;
                    Color cTop = snow ? Hex("#e9f1f4") : needles.Shade(1.12);
                    Color cRim = snow && s % 2 == 1 ? Hex("#cfdde2") : needles.Shade(.9);
                    Flat(o.Canopy, apex, rim[n], rim[s], cTop, cRim, cRim, below);
                    Flat(o.Canopy, inner, rim[s], rim[n], needles.Shade(.38), needles.Shade(.55), needles.Shade(.55), above);
                }
            }
            return o;
        }

        public static Model DeadTree(uint seed, Color bark, double height = 5.5)
        {
            var o = new Model(); var r = new Random(seed);
            var trunk = Branch(r, V3(0, -.25, 0), V3(r.Range(-.15, .15), 1, r.Range(-.15, .15)), height, 6, .12);
            Tube(o.Primary, trunk, Taper(trunk.Count, .34, .04), 8, bark.Shade(.5), bark);
            for (int b = 0; b < 5; ++b)
            {
                double a = r.Unit() * Tau, rise = r.Range(.3, 1), reach = height * r.Range(.25, .4);
                var limb = Branch(r, trunk[2 + b % 4], V3(Math.Cos(a), rise, Math.Sin(a)), reach, 4, .25);
                Tube(o.Primary, limb, Taper(limb.Count, .11, .015), 5, bark.Shade(.7), bark);
                var twig = Branch(r, limb[2], V3(-Math.Sin(a), .8, Math.Cos(a)), height * .14, 2, .3);
                Tube(o.Primary, twig, Taper(twig.Count, .04, .01), 4, bark, bark);
            }
            return o;
        }

        static double Hypot(double a, double b) => Math.Sqrt(a * a + b * b);

        public static Model Palm(uint seed, Color bark, Color frond, double height = 7)
        {
            var o = new Model(); var r = new Random(seed);
            double la = r.Range(-1, 1), lb = r.Range(-1, 1), ll = Math.Max(1e-6, Hypot(la, lb));
            double leanX = la / ll * height * .22, leanZ = lb / ll * height * .22;
            var trunk = new List<Vec3>(); var radii = new List<double>();
            for (int i = 0; i < 13; ++i)
            {
                double t = i / 12.0;
                trunk.Add(V3(leanX * t * t, t * height - .25, leanZ * t * t));
                radii.Add((.28 + (.17 - .28) * t) * (i % 2 == 1 ? .94 : 1.08));
            }
            Tube(o.Primary, trunk, radii, 8, bark.Shade(.6), bark);
            Vec3 crown = trunk[trunk.Count - 1];
            for (int f = 0; f < 9; ++f)
            {
                double a = Tau * f / 9 + r.Unit() * .3;
                Vec3 dir = V3(Math.Cos(a), 0, Math.Sin(a));
                double length = height * r.Range(.38, .5);
                Vec3 side = dir.Cross(V3(0, 1, 0)).Normalized(), n = (V3(0, 1, 0) + dir * .2).Normalized();
                Vec3 previous = crown;
                for (int s = 1; s < 9; ++s)
                {
                    double t = s / 8.0;
                    Vec3 at = crown + dir * (length * t) + V3(0, length * (.45 * t - .9 * t * t), 0);
                    double w = Math.Sin(t * Pi) * .42 + .04;
                    double w0 = Math.Sin((t - .125) * Pi) * .42 + .04;
                    Vec3 droop = V3(0, -w * .35, 0);
                    Color c0 = frond.Shade(.7 + .35 * (s - 1) / 8.0), c1 = frond.Shade(.7 + .35 * t);
                    for (int sign = -1; sign <= 1; sign += 2)
                    {
                        Vec3 o0 = previous + side * (sign * w0) + droop, o1 = at + side * (sign * w) + droop;
                        Emit(o.Canopy, Vx(previous, n, c0), Vx(at, n, c1), Vx(o1, n, c1.Shade(.92)));
                        Emit(o.Canopy, Vx(previous, n, c0), Vx(o1, n, c1.Shade(.92)), Vx(o0, n, c0.Shade(.92)));
                    }
                    previous = at;
                }
            }
            for (int c = 0; c < 3; ++c)
                Blob(o.Primary, crown + V3(Math.Cos(c * 2.1) * .2, -.25, Math.Sin(c * 2.1) * .2), V3(.14, .14, .14), seed + (uint)c, Hex("#5a4026"));
            return o;
        }

        public static Model Cactus(uint seed, Color skin, double height = 3.2)
        {
            var o = new Model(); var r = new Random(seed);
            var body = new List<Vec3>(); var radii = new List<double>();
            for (int i = 0; i < 9; ++i)
            {
                double t = i / 8.0;
                body.Add(V3(0, t * height - .2, 0));
                radii.Add(.34 * (t < .86 ? 1.0 : Math.Sqrt(Math.Max(.05, 1 - Math.Pow((t - .86) / .15, 2)))));
            }
            Tube(o.Primary, body, radii, 14, skin.Shade(.6), skin, .84);
            int arms = r.Int(1, 3);
            for (int arm = 0; arm < arms; ++arm)
            {
                double a = Tau * arm / 3 + r.Unit() * .8;
                Vec3 dir = V3(Math.Cos(a), 0, Math.Sin(a));
                double y = height * r.Range(.35, .55), reach = r.Range(.55, .8), rise = height * r.Range(.22, .34);
                Tube(o.Primary, new List<Vec3> { V3(0, y, 0), dir * (reach * .6) + V3(0, y + .05, 0), dir * reach + V3(0, y + .3, 0), dir * reach + V3(0, y + rise, 0), dir * reach + V3(0, y + rise + .2, 0) },
                    new List<double> { .2, .2, .19, .17, .04 }, 10, skin.Shade(.7), skin, .84);
            }
            return o;
        }

        public static Model Reeds(uint seed, Color stalk, Color head)
        {
            var o = new Model(); var r = new Random(seed);
            for (int i = 0; i < 14; ++i)
            {
                double a = r.Unit() * Tau, dx = Math.Cos(a), dz = Math.Sin(a), dist = r.Unit() * .35, h = r.Range(.9, 1.6);
                Vec3 b = V3(dx * dist, 0, dz * dist);
                Blade(o.Primary, b, dx, dz, h, .022, .18, stalk.Shade(.55), stalk, 4);
                if (i % 3 == 0)
                {
                    Vec3 top = b + V3(dx * .18, h * .97, dz * .18);
                    Tube(o.Primary, new List<Vec3> { top, top + V3(0, .2, 0) }, new List<double> { .03, .025 }, 6, head, head.Lightened(.08));
                }
            }
            return o;
        }

        public static Model Mushrooms(uint seed, Color cap, Color stem)
        {
            var o = new Model(); var r = new Random(seed); Mesh m = o.Primary;
            int count = r.Int(3, 6);
            for (int i = 0; i < count; ++i)
            {
                Vec3 b = V3(r.Range(-.3, .3), 0, r.Range(-.3, .3));
                double h = r.Range(.14, .42), rad = h * r.Range(.55, .8);
                Vec3 top = b + V3(r.Range(-.04, .04), h, r.Range(-.04, .04));
                Tube(m, new List<Vec3> { b, b + (top - b) * .5, top }, new List<double> { rad * .24, rad * .2, rad * .22 }, 6, stem.Shade(.7), stem);
                Color c = cap.Shade(r.Range(.88, 1.1));
                Vec3 inside = top - V3(0, rad, 0), under = top + V3(0, rad, 0), crownP = top + V3(0, rad * .5, 0);
                for (int s = 0; s < 10; ++s)
                {
                    double a0 = Tau * s / 10, a1 = Tau * (s + 1) / 10;
                    Vec3 e0 = top + V3(Math.Cos(a0) * rad, -rad * .18, Math.Sin(a0) * rad), e1 = top + V3(Math.Cos(a1) * rad, -rad * .18, Math.Sin(a1) * rad);
                    Vec3 m0 = top + V3(Math.Cos(a0) * rad * .7, rad * .32, Math.Sin(a0) * rad * .7), m1 = top + V3(Math.Cos(a1) * rad * .7, rad * .32, Math.Sin(a1) * rad * .7);
                    Flat(m, e0, m1, e1, c.Shade(.9), c, c.Shade(.9), inside);
                    Flat(m, e0, m0, m1, c.Shade(.9), c, c, inside);
                    Flat(m, m0, crownP, m1, c, c.Lightened(.12), c, inside);
                    Flat(m, e1, top, e0, stem.Shade(.55), stem.Shade(.4), stem.Shade(.55), under);
                }
            }
            return o;
        }

        public static Model Crystals(uint seed, Color b, int count = 6, double height = 1.6, double spread = .45, double tip = .35)
        {
            var o = new Model(); var r = new Random(seed);
            for (int i = 0; i < count; ++i)
            {
                double a = r.Unit() * Tau;
                Vec3 lean = V3(Math.Cos(a), 0, Math.Sin(a)) * r.Range(0, spread);
                double h = height * r.Range(.45, 1.0) * (i == 0 ? 1.25 : 1.0);
                Vec3 axis = (V3(0, 1, 0) + lean * (i == 0 ? 0.0 : 1.0)).Normalized();
                Prism(o.Primary, lean * .25 - V3(0, .1, 0), axis, h * .16, h, h * tip, 6, b.Shade(.45), b.Lightened(.25));
            }
            return o;
        }

        public static Model Columns(uint seed, Color b, double height = 3.6)
        {
            var o = new Model(); var r = new Random(seed);
            var cells = new List<(double x, double z)> { (0, 0) };
            for (int i = 0; i < 6; ++i) cells.Add((Math.Cos(i * Pi / 3) * .86, Math.Sin(i * Pi / 3) * .86));
            for (int i = 0; i < 3; ++i) cells.Add((Math.Cos(i * 2.1 + .5) * 1.6, Math.Sin(i * 2.1 + .5) * 1.6));
            foreach (var cell in cells)
            {
                bool center = Hypot(cell.x, cell.z) < .1;
                double h = height * r.Range(.35, 1.0) * (center ? 1.0 : .8);
                Prism(o.Primary, V3(cell.x, -.3, cell.z), V3(r.Range(-.04, .04), 1, r.Range(-.04, .04)), .48, h, 0, 6, b.Shade(.62), b.Shade(1.05));
            }
            return o;
        }

        public static Model FallenLog(uint seed, Color bark, Color moss)
        {
            var o = new Model(); var r = new Random(seed);
            double length = r.Range(3.0, 4.6);
            var path = Branch(r, V3(-length * .5, .2, 0), V3(1, 0, 0), length, 5, .05);
            Tube(o.Primary, path, Taper(path.Count, .32, .24), 9, bark.Shade(.65), bark);
            for (int i = 0; i < 3; ++i) Blob(o.Primary, path[1 + i] + V3(0, .24, 0), V3(.42, .12, .3), seed + (uint)i, moss, 6, .12);
            var stub = Branch(r, path[3], V3(0, 1, .4), .7, 2, .2);
            Tube(o.Primary, stub, new List<double> { .1, .07, .03 }, 5, bark, bark);
            return o;
        }

        public static Model Coral(uint seed, Color b)
        {
            var o = new Model(); var r = new Random(seed);
            for (int i = 0; i < 7; ++i)
            {
                double a = r.Unit() * Tau;
                var arm = Branch(r, V3(0, -.1, 0), V3(Math.Cos(a) * .5, 1, Math.Sin(a) * .5), r.Range(.5, .95), 4, .35);
                Tube(o.Primary, arm, Taper(arm.Count, .07, .025), 6, b.Shade(.6), b.Lightened(.15));
                var fork = Branch(r, arm[2], V3(-Math.Sin(a), 1, Math.Cos(a)), .3, 2, .3);
                Tube(o.Primary, fork, Taper(fork.Count, .04, .02), 5, b, b.Lightened(.2));
            }
            return o;
        }

        public static Model Stone(uint seed, bool boulder)
        {
            var o = new Model();
            Blob(o.Primary, V3(0, 0, 0), V3(.5, .38, .44), seed, Color.White);
            if (boulder) Blob(o.Primary, V3(.12, .08, -.06), V3(.36, .3, .34), seed + 7, Color.White);
            return o;
        }

        // ------------------------------------------------------------------ catalog entries and scatter

        public sealed class Entry
        {
            public string Kind = "";
            public int Count;
            public List<Color> Colors = new List<Color>();
            public double Patch = -1, MinRadius, Height = 1;
            public bool Snow, Solid, SmallCrystal, Moss, HasGlow;
            public Color Glow;
            public string Water = "land";
        }

        public static readonly string[] SolidKinds = { "broadleaf", "conifer", "dead", "palm", "cactus", "columns", "boulder", "spike" };
        public static readonly string[] SmallKinds = { "grass", "fern", "flower", "pebble", "mushroom", "coral", "reeds" };
        static readonly string[] ThreeVariants = { "broadleaf", "conifer", "dead", "palm", "cactus", "crystal", "columns", "spike", "shrub", "coral" };
        public static bool IsSolid(Entry e) => e.Solid || Array.IndexOf(SolidKinds, e.Kind) >= 0;
        public static bool IsSmall(Entry e) => Array.IndexOf(SmallKinds, e.Kind) >= 0;
        public static int VariantCount(string kind) => Array.IndexOf(ThreeVariants, kind) >= 0 ? 3 : 2;
        public static Color Pick(Entry e, int index) => index < e.Colors.Count ? e.Colors[index] : Color.White;

        public static Model Build(Entry e, uint seed, int variant)
        {
            uint s = unchecked(seed + (uint)variant * 7919u);
            switch (e.Kind)
            {
                case "grass": return Grass(s, Pick(e, 0), Pick(e, 1), 11, .55 * e.Height);
                case "fern": return Grass(s, Pick(e, 0), Pick(e, 1), 8, .5, .085, .08, .55);
                case "flower": return Flower(s, Pick(e, 0), Pick(e, 1), Pick(e, 2));
                case "shrub": return Shrub(s, Pick(e, 0), 3 + variant);
                case "broadleaf": return Broadleaf(s, Pick(e, 0), Pick(e, 1), 6.5 + variant * .8);
                case "conifer": return Conifer(s, Pick(e, 0), Pick(e, 1), e.Snow, (8.0 + variant * 1.4) * e.Height);
                case "dead": return DeadTree(s, Pick(e, 0), 5.0 + variant * .9);
                case "palm": return Palm(s, Pick(e, 0), Pick(e, 1), 6.4 + variant * .9);
                case "cactus": return Cactus(s, Pick(e, 0), 2.6 + variant * .6);
                case "reeds": return Reeds(s, Pick(e, 0), Pick(e, 1));
                case "mushroom": return Mushrooms(s, Pick(e, 0), Pick(e, 1));
                case "crystal": return e.SmallCrystal ? Crystals(s, Pick(e, 0), 4, .6, .5, .4) : Crystals(s, Pick(e, 0), 7 + variant, 2.2 + variant * .5, .4, .32);
                case "spike": return Crystals(s, Pick(e, 0), 5 + variant, 2.4 + variant * .5, .3, .8);
                case "columns": return Columns(s, Pick(e, 0), 3.2 + variant * .8);
                case "log": return FallenLog(s, Pick(e, 0), Pick(e, 1));
                case "coral": return Coral(s, Pick(e, 0));
                case "pebble": return Stone(s, false);
                case "boulder": return Stone(s, true);
                default: return new Model();
            }
        }

        public struct Clearing { public double X, Z, Large, Small; }
        public struct Trail { public double AX, AZ, BX, BZ, Large, Small; }
        public struct Box
        {
            public double X, Z, W, D;
            public bool Has(double px, double pz) => px >= X && px < X + W && pz >= Z && pz < Z + D;
        }
        public struct Water { public bool Present; public double Level; public bool LavaBox; public Box Lava; }
        public sealed class Layout
        {
            public double Span = 78;
            public List<Clearing> Clearings = new List<Clearing>();
            public List<Trail> Trails = new List<Trail>();
            public List<Box> Landmarks = new List<Box>();
            public Water Liquid;
        }

        public static bool Clear(double x, double z, Layout l, bool small)
        {
            foreach (var c in l.Clearings)
                if (Hypot(x - c.X, z - c.Z) < (small ? c.Small : c.Large)) return false;
            foreach (var t in l.Trails)
            {
                double dx = t.BX - t.AX, dz = t.BZ - t.AZ, len = dx * dx + dz * dz;
                double k = len > 0 ? Math.Min(Math.Max(((x - t.AX) * dx + (z - t.AZ) * dz) / len, 0.0), 1.0) : 0.0;
                if (Hypot(x - (t.AX + dx * k), z - (t.AZ + dz * k)) < (small ? t.Small : t.Large)) return false;
            }
            return true;
        }

        public struct Instance { public double X, Y, Z, Yaw, TiltAxisX, TiltAxisZ, Tilt, Scale; public int Variant; public double Jitter; }

        public static List<Instance> Scatter(Entry e, Layout l, Func<double, double, double> ground, Random r, int variants)
        {
            var placed = new List<Instance>();
            bool small = IsSmall(e), solid = IsSolid(e);
            double min = e.MinRadius;
            long attempts = 0;
            while (placed.Count < e.Count && attempts < (long)e.Count * 14)
            {
                ++attempts;
                double rad = Math.Sqrt(r.Range(min * min, l.Span * l.Span)), a = r.Unit() * Tau;
                double x = Math.Cos(a) * rad, z = Math.Sin(a) * rad;
                if (!Clear(x, z, l, small)) continue;
                bool blocked = false;
                foreach (var b in l.Landmarks) blocked = blocked || b.Has(x, z);
                if (blocked) continue;
                double y = ground(x, z);
                if (l.Liquid.Present)
                {
                    bool wet = !l.Liquid.LavaBox || l.Liquid.Lava.Has(x, z);
                    double level = l.Liquid.Level;
                    if (wet)
                    {
                        if (e.Water == "land" && y < level + .2) continue;
                        if (e.Water == "shore" && (y < level - .35 || y > level + .95)) continue;
                        if (e.Water == "under" && (y > level - .25 || y < level - 2.6)) continue;
                    }
                }
                else if (e.Water != "land") continue;
                if (e.Patch >= 0)
                {
                    double mask = NexoRules.Noise(x * .045 + 31, z * .045 + 7);
                    if (mask < e.Patch * r.Unit()) continue;
                }
                var i = new Instance { X = x, Z = z, Yaw = r.Unit() * Tau, TiltAxisX = 1 };
                i.Scale = e.Kind == "boulder" ? r.Range(1.2, 2.6) : e.Kind == "pebble" ? r.Range(.18, .55) : r.Range(.75, 1.3);
                i.Y = y - (e.Kind == "boulder" ? .12 : .04);
                if (e.Kind == "pebble" || e.Kind == "boulder" || e.Kind == "log")
                {
                    double tx = r.Range(-1, 1), tz = r.Range(-1, 1), tl = Math.Max(1e-6, Hypot(tx, tz));
                    i.TiltAxisX = tx / tl; i.TiltAxisZ = tz / tl; i.Tilt = r.Range(-.25, .25);
                }
                else if (!solid) i.Tilt = r.Range(-.08, .08);
                i.Variant = (int)(r.Next() % (uint)Math.Max(1, variants));
                i.Jitter = r.Unit();
                placed.Add(i);
            }
            return placed;
        }

        public static int VisibleCount(int total, bool solid, double density) => solid ? total : Math.Max(0, (int)Math.Ceiling(total * density));
    }
}
