using System; using System.Collections.Generic;
// Packs the section .high; unpacked by h_arena in menu.s. Copies of earlier bytes and single bytes, everything written bit by bit with
// probabilities that learn (range coder: 11 bits, step 5). Models: 0 byte (place mod 4, bits so far), 1024 kind (after which kind),
// 1026 same distance again, 1040 length - 1, 1312 distance; a number: four bits how many bits follow the leading one, then those
public static class Pack {
  const int N = 1600; static ushort[] m; static uint range; static ulong low; static byte cache; static long held; static List<byte> o;
  static void Shift() { if (low < 0xFF000000UL || low >= 0x100000000UL) { byte c = cache; do { o.Add((byte)(c + (byte)(low >> 32))); c = 0xFF; } while (--held > 0); cache = (byte)(low >> 24); } held++; low = (low & 0x00FFFFFFUL) << 8; }
  static double Cost(int i, int b) { double p = m[i] / 2048.0; return -Math.Log(b == 0 ? p : 1 - p, 2); }
  static void Bit(int i, int b) { uint p = m[i], bound = (range >> 11) * p; if (b == 0) { range = bound; m[i] = (ushort)(p + ((2048 - p) >> 5)); } else { low += bound; range -= bound; m[i] = (ushort)(p - (p >> 5)); } while (range < (1u << 24)) { range <<= 8; Shift(); } }
  static int Top(int v) { int n = 0; while (v >> n > 1) n++; return n; }
  static void Num(int at, int v) { int n = Top(v), x = 1; for (int i = 3; i >= 0; i--) { int b = n >> i & 1; Bit(at + x, b); x = 2 * x + b; } for (int i = n - 1; i >= 0; i--) Bit(at + 16 + 16 * n + i, v >> i & 1); }
  static double NumCost(int at, int v) { int n = Top(v), x = 1; double c = 0; for (int i = 3; i >= 0; i--) { int b = n >> i & 1; c += Cost(at + x, b); x = 2 * x + b; } for (int i = n - 1; i >= 0; i--) c += Cost(at + 16 + 16 * n + i, v >> i & 1); return c; }
  static double LitCost(int at, int v) { int x = 1; double c = 0; for (int i = 7; i >= 0; i--) { int b = v >> i & 1; c += Cost(((at & 3) << 8) + x, b); x = 2 * x + b; } return c; }
  static void Clear() { m = new ushort[N]; for (int i = 0; i < N; i++) m[i] = 1024; }
  static byte[] Write(byte[] d, List<int[]> way) { Clear(); range = 0xFFFFFFFF; low = 0; cache = 0; held = 1; o = new List<byte>(); int at = 0, last = 0, rep = 0;
    foreach (var s in way) { if (s[0] == 0) { Bit(1024 + last, 0); int x = 1; for (int i = 7; i >= 0; i--) { int b = d[at] >> i & 1; Bit(((at & 3) << 8) + x, b); x = 2 * x + b; } at++; last = 0; }
      else { Bit(1024 + last, 1); if (s[1] == rep) Bit(1026, 1); else { Bit(1026, 0); Num(1312, s[1]); rep = s[1]; } Num(1040, s[0] - 1); at += s[0]; last = 1; } }
    for (int i = 0; i < 5; i++) Shift(); while (o.Count > 5 && o[o.Count - 1] == 0) o.RemoveAt(o.Count - 1); o.AddRange(new byte[4]); return o.ToArray(); }
  public static byte[] Do(byte[] d) { int n = d.Length; byte[] best = null; Clear();
    var cand = new List<int[]>[n]; var head = new Dictionary<int, List<int>>();
    for (int i = 0; i < n; i++) { cand[i] = new List<int[]>(); if (i + 1 >= n) break; int k = d[i] << 8 | d[i + 1]; List<int> l; if (!head.TryGetValue(k, out l)) head[k] = l = new List<int>(); int top = 1;
      for (int j = l.Count - 1; j >= 0 && l.Count - j < 3000 && top < 300; j--) { int f = l[j], q = 2; while (i + q < n && q < 300 && d[f + q] == d[i + q]) q++; if (q > top) { top = q; cand[i].Add(new[] { q, i - f }); } } l.Add(i); }
    for (int pass = 0; pass < 6; pass++) {   // the cheapest way with the probabilities of the pass before
      var c = new double[n + 1]; var from = new int[n + 1][]; var rep = new int[n + 1]; for (int i = 1; i <= n; i++) c[i] = 1e18; var lc = new double[301]; for (int i = 2; i <= 300; i++) lc[i] = NumCost(1040, i - 1);
      for (int i = 0; i < n; i++) { int last = i > 0 && from[i][0] > 0 ? 1 : 0; double z = c[i] + Cost(1024 + last, 0) + LitCost(i, d[i]); if (z < c[i + 1]) { c[i + 1] = z; from[i + 1] = new[] { 0, 0 }; rep[i + 1] = rep[i]; }
        double y = c[i] + Cost(1024 + last, 1); int r = rep[i]; if (r > 0) { int q = 0; while (i + q < n && q < 300 && d[i + q - r] == d[i + q]) { q++; if (q > 1) { z = y + Cost(1026, 1) + lc[q]; if (z < c[i + q]) { c[i + q] = z; from[i + q] = new[] { q, r }; rep[i + q] = r; } } } }
        y += Cost(1026, 0); int a = 2; foreach (var s in cand[i]) { double dc = y + NumCost(1312, s[1]); for (; a <= s[0]; a++) { z = dc + lc[a]; if (z < c[i + a]) { c[i + a] = z; from[i + a] = new[] { a, s[1] }; rep[i + a] = s[1]; } } } }
      var way = new List<int[]>(); for (int i = n; i > 0; i -= Math.Max(1, from[i][0])) way.Add(from[i]); way.Reverse(); byte[] w = Write(d, way); if (best == null || w.Length < best.Length) best = w; }
    if (Convert.ToBase64String(Undo(best, n)) != Convert.ToBase64String(d)) throw new Exception("pack"); return best; }
  static byte[] src; static int at2; static uint code;
  static int Get(int i) { uint p = m[i], bound = (range >> 11) * p; int b; if (code < bound) { range = bound; m[i] = (ushort)(p + ((2048 - p) >> 5)); b = 0; } else { code -= bound; range -= bound; m[i] = (ushort)(p - (p >> 5)); b = 1; } if (range < (1u << 24)) { range <<= 8; code = code << 8 | src[at2++]; } return b; }
  static int GetNum(int at) { int x = 1; while (x < 16) x = 2 * x + Get(at + x); int n = x - 16, v = 1; for (int i = n - 1; i >= 0; i--) v = 2 * v + Get(at + 16 + 16 * n + i); return v; }
  public static byte[] Undo(byte[] p, int n) { Clear(); src = p; at2 = 0; code = 0; range = 0xFFFFFFFF; for (int i = 0; i < 5; i++) code = code << 8 | src[at2++]; var d = new byte[n]; int q = 0, last = 0, r = 0;
    while (q < n) { last = Get(1024 + last); if (last == 0) { int x = 1; while (x < 256) x = 2 * x + Get(((q & 3) << 8) + x); d[q++] = (byte)x; } else { if (Get(1026) == 0) r = GetNum(1312); int l = GetNum(1040) + 1; while (l-- > 0) { d[q] = d[q - r]; q++; } } } return d; }
}
