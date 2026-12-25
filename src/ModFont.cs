using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Drawing2D; using System.Globalization; using System.Text;
// The lettering of the mod, drawn from scratch: every letter is a few strokes (centre lines), nothing is taken from the game or from
// an installed font. Units: 0 = top of a capital, 10 = its base line. "x,y" = point, "~" behind it = rounded corner, "z" = closed
public static class ModFont {
  static readonly Dictionary<char,string> S = new Dictionary<char,string> {
    {'A',"8|0,10 4,0 8,10;1.5,6.9 6.5,6.9"}, {'B',"8|0,0 7.2,0~ 7.2,4.8~ 0,4.8 0,0z;0,4.8 8,4.8~ 8,10~ 0,10 0,4.8z"}, {'C',"8|8,2.4 8,0~ 0,0~ 0,10~ 8,10~ 8,7.6"},
    {'D',"8|0,0 8,0~ 8,10~ 0,10z"}, {'E',"7|7,0 0,0 0,10 7,10;0,5 6.2,5"}, {'F',"7|7,0 0,0 0,10;0,5.2 6.2,5.2"}, {'G',"8|8,2 8,0~ 0,0~ 0,10~ 8,10~ 8,5.4 4.4,5.4"},
    {'H',"8|0,0 0,10;8,0 8,10;0,5 8,5"}, {'I',"0|0,0 0,10"}, {'J',"6.4|6.4,0 6.4,10~ 0,10~ 0,7"}, {'K',"8|0,0 0,10;7.4,0 0.6,5.8;3,4 8,10"}, {'L',"6.6|0,0 0,10 6.6,10"},
    {'M',"9.6|0,10 0,0 4.8,6.6 9.6,0 9.6,10"}, {'N',"8|0,10 0,0 8,10 8,0"}, {'O',"8|0,0~ 8,0~ 8,10~ 0,10~z"}, {'P',"7.8|0,10 0,0 7.8,0~ 7.8,5.8~ 0,5.8"},
    {'Q',"8|0,0~ 8,0~ 8,10~ 0,10~z;4.8,7 8.4,11.2"}, {'R',"8|0,10 0,0 7.8,0~ 7.8,5.6~ 0,5.6;4.4,5.6 8,10"}, {'S',"7.8|7.8,1.9 7.8,0~ 0,0~ 0,5~ 7.8,5~ 7.8,10~ 0,10~ 0,8.1"},
    {'T',"8|0,0 8,0;4,0 4,10"}, {'U',"8|0,0 0,10~ 8,10~ 8,0"}, {'V',"8|0,0 4,10 8,0"}, {'W',"12|0,0 2.8,10 6,2 9.2,10 12,0"}, {'X',"8|0,0 8,10;8,0 0,10"}, {'Y',"8|0,0 4,5.2 8,0;4,5.2 4,10"}, {'Z',"7.6|0,0 7.6,0 0,10 7.6,10"},
    {'0',"7|0,0~ 7,0~ 7,10~ 0,10~z"}, {'1',"2.8|0,2.2 2.8,0 2.8,10"}, {'2',"7|0,2.6 0,0~ 7,0~ 7,5~ 0,5~ 0,10 7,10"}, {'3',"7|0,2.4 0,0~ 7,0~ 7,10~ 0,10~ 0,7.6;2,4.9 7,4.9"}, {'4',"7.6|5.8,10 5.8,0 0,7.2 7.6,7.2"},
    {'5',"7|6.8,0 0,0 0,4.3 7,4.3~ 7,10~ 0,10~ 0,7.8"}, {'6',"7|6,0 0,0~ 0,10~ 7,10~ 7,4.6~ 0,4.6"}, {'7',"7|0,0 7,0 2.6,10"}, {'8',"7|0,0~ 7,0~ 7,10~ 0,10~z;0,4.9 7,4.9"}, {'9',"7|1,10 7,10~ 7,0~ 0,0~ 0,5.4~ 7,5.4"},
    {'.',"0|0,9.9 0,10"}, {',',"1|1,9.6 0,12"}, {'-',"4|0,5.6 4,5.6"}, {'/',"5|0,11 5,-1"}, {':',"0|0,3.2 0,3.3;0,8.9 0,9"}, {'+',"6|0,5.4 6,5.4;3,2.4 3,8.4"}, {'%',"10|8.6,0 1.4,10;0,0.6 2.4,0.6 2.4,3.2 0,3.2z;7.6,6.8 10,6.8 10,9.4 7.6,9.4z"},
    {'(',"2|2,-1 0,2.4 0,7.6 2,11"}, {')',"2|0,-1 2,2.4 2,7.6 0,11"}, {'!',"0|0,0 0,6;0,9.9 0,10"}, {'?',"6.4|0,2.4 0,0~ 6.4,0~ 6.4,4.8~ 3.2,4.8~ 3.2,6.8;3.2,9.9 3.2,10"}, {'\'',"0|0,-0.4 0,2"}, {'\u2019',"0|0,-0.4 0,2"},
    {'\u00DF',"7.6|0,10 0,0~ 7,0~ 7,4.6 3.8,4.6;5,4.6 7.6,4.6~ 7.6,10~ 3.6,10"}, {'\u0152',"13|8,0 0,0~ 0,10~ 8,10;13,0 7,0 7,10 13,10;7,5 12.4,5"}, {'\u00C6',"13|0,10 5,0 13,0;7,0 7,10 13,10;7,5 12.4,5;2,6.9 7,6.9"} };
  // accents over the middle of the letter
  static readonly Dictionary<char,string> M = new Dictionary<char,string> { {'\u0301',"-0.6,-2.6 1.6,-4.4"}, {'\u0300',"0.6,-2.6 -1.6,-4.4"}, {'\u0302',"-2.2,-2.6 0,-4.4 2.2,-2.6"}, {'\u0308',"-2,-3.4 -2,-3.3;2,-3.4 2,-3.3"}, {'\u0303',"-3,-2.7 -1.4,-3.9 1.4,-2.8 3,-4"}, {'\u0327',"0.6,10 0.6,11.6 -1.4,13"} };
  static float F(string s){ return float.Parse(s,CultureInfo.InvariantCulture); }
  static void Add(GraphicsPath p,string poly,float dx){ bool z=poly.EndsWith("z"); if(z) poly=poly.Substring(0,poly.Length-1); var a=poly.Split(' '); int n=a.Length; var q=new PointF[n]; var r=new bool[n]; for(int i=0;i<n;i++){ r[i]=a[i].EndsWith("~"); var c=a[i].TrimEnd('~').Split(','); q[i]=new PointF(F(c[0])+dx,F(c[1])); }
    var o=new List<PointF>(); for(int i=0;i<n;i++){ if(!r[i]||(!z&&(i==0||i==n-1))){ o.Add(q[i]); continue; } PointF u=q[(i+n-1)%n],v=q[(i+1)%n]; double lu=D(u,q[i]),lv=D(v,q[i]),k=Math.Min(2.3,Math.Min(lu,lv)*.5); PointF s=T(q[i],u,k/lu),e=T(q[i],v,k/lv); for(int j=0;j<=6;j++){ double t=j/6.0,m=1-t; o.Add(new PointF((float)(m*m*s.X+2*m*t*q[i].X+t*t*e.X),(float)(m*m*s.Y+2*m*t*q[i].Y+t*t*e.Y))); } }
    p.StartFigure(); p.AddLines(o.ToArray()); if(z) p.CloseFigure(); }
  static double D(PointF a,PointF b){ return Math.Max(.01,Math.Sqrt((a.X-b.X)*(a.X-b.X)+(a.Y-b.Y)*(a.Y-b.Y))); }
  static PointF T(PointF a,PointF b,double t){ return new PointF((float)(a.X+(b.X-a.X)*t),(float)(a.Y+(b.Y-a.Y)*t)); }
  // centre lines of a letter; its width without the thickness of the strokes
  public static GraphicsPath Lines(char c,out float w){ var p=new GraphicsPath(); string d=c.ToString().Normalize(NormalizationForm.FormD); string s; if(!S.TryGetValue(S.ContainsKey(c)?c:d[0],out s)) throw new Exception("letter "+c+" is not in ModFont.cs"); int i=s.IndexOf('|'); w=F(s.Substring(0,i)); foreach(var x in s.Substring(i+1).Split(';')) Add(p,x,0);
    if(!S.ContainsKey(c)) foreach(char k in d.Substring(1)){ if(k!='\u0327'){ using(var m=new Matrix(1,0,0,.86f,0,1.4f)) p.Transform(m); } foreach(var x in M[k].Split(';')) Add(p,x,w/2); } return p; }
  static Pen Pn(Color c,float w,bool round){ var n=new Pen(c,w); n.LineJoin=round?LineJoin.Round:LineJoin.Miter; n.MiterLimit=1.5f; n.StartCap=n.EndCap=round?LineCap.Round:LineCap.Square; return n; }
  // one letter for the menus: white with a dark edge, in a picture of the given height (width even)
  public static Bitmap Small(char c,int height,float scale,float top,float bold){ float w; using(var p=Lines(c,out w)){ using(var m=new Matrix(.84f,0,0,1,0,0)) p.Transform(m); w*=.84f; int W=((int)Math.Ceiling((w+bold)*scale+1.2f)+1)/2*2; const int Q=6; var b=new Bitmap(W*Q,height*Q); using(var g=Graphics.FromImage(b)){ g.Clear(Color.Black); g.SmoothingMode=SmoothingMode.AntiAlias; g.ScaleTransform(Q,Q); g.TranslateTransform(W/2f-w*scale/2,top); g.ScaleTransform(scale,scale);
      using(var n=Pn(Color.FromArgb(0,255,0),bold+3.4f/scale,true)) g.DrawPath(n,p); using(var n=Pn(Color.FromArgb(255,255,0),bold,false)) g.DrawPath(n,p); }
      var r=new Bitmap(W,height); for(int y=0;y<height;y++) for(int x=0;x<W;x++){ int s=0,t=0; for(int j=0;j<Q;j++) for(int i=0;i<Q;i++){ var v=b.GetPixel(x*Q+i,y*Q+j); s+=v.R; t+=v.G; } r.SetPixel(x,y,Color.FromArgb(s/(Q*Q),t/(Q*Q),0)); } b.Dispose(); return r; } }
  // big lettering, black with a white edge and worn: thin scratches run through it. x, y = middle of the line of text
  public static void Big(Graphics g,string text,float cx,float cy,float height,float edge,int seed,bool worn){ const float tall=1.32f; float bold=3.1f,k=height/(10*tall+bold),gap=1.4f,W=0; var l=new List<KeyValuePair<GraphicsPath,float>>(); foreach(char c in text){ if(c==' '){ W+=5; continue; } float w; var p=Lines(c,out w); using(var m=new Matrix(1,0,0,tall,0,0)) p.Transform(m); l.Add(new KeyValuePair<GraphicsPath,float>(p,W+bold/2)); W+=w+bold+gap; } W-=gap;
    var st=g.Save(); g.TranslateTransform(cx-W*k/2,cy-5*tall*k); g.ScaleTransform(k,k); using(var all=new GraphicsPath()){ foreach(var e in l){ using(var m=new Matrix(1,0,0,1,e.Value,0)) e.Key.Transform(m); all.AddPath(e.Key,false); }
      if(edge>0) using(var n=Pn(Color.White,bold+2*edge/k,true)) g.DrawPath(n,all); using(var n=Pn(Color.Black,bold,false)) g.DrawPath(n,all);
      if(worn){ using(var ink=(GraphicsPath)all.Clone()) using(var n=Pn(Color.Black,bold,false)){ ink.Widen(n); ink.FillMode=FillMode.Winding; g.SetClip(ink,CombineMode.Intersect); var r=new Random(seed); int cnt=(int)(W/2.2f)+3; for(int i=0;i<cnt;i++){ float x=(float)r.NextDouble()*W,y=(float)r.NextDouble()*15-1,a=(float)(r.NextDouble()*.5-1.05),len=(float)r.NextDouble()*3.4f+1.2f; using(var q=new Pen(Color.White,(float)r.NextDouble()*.34f+.12f)) g.DrawLine(q,x,y,x+len*(float)Math.Cos(a),y+len*(float)Math.Sin(a)); if(i%3==0){ float d=(float)r.NextDouble()*.5f+.2f; g.FillEllipse(Brushes.White,x,y+1,d*1.6f,d); } } } } }
    g.Restore(st); foreach(var e in l) e.Key.Dispose(); }
}
