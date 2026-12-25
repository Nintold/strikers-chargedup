using System.Collections.Generic;
using System; using System.IO; using System.Drawing; using System.Drawing.Drawing2D;
// Pictures of the mod, all drawn here: controllers, hands, board. Nothing comes from the game; the file format is its own (CMPR)
public static class PadPics {
  // what stands before a picture in the files of the game: one picture, format CMPR, size
  public static byte[] Head(int w,int h){ var t=new byte[32+w*h/2]; t[3]=1; t[7]=2; t[8]=5; t[9]=6; t[10]=5; t[11]=1; t[14]=(byte)(w>>8); t[15]=(byte)w; t[16]=(byte)(h>>8); t[17]=(byte)h; return t; }
  static int[] C5(int v){ return new int[]{(v>>11)*255/31,((v>>5)&63)*255/63,(v&31)*255/31}; }
  static int To5(Color c){ return (c.R*31+127)/255<<11|(c.G*63+127)/255<<5|(c.B*31+127)/255; }
  static int[][] Pal(int a,int c){ int[] p=C5(a),q=C5(c); var k=new int[4][]; k[0]=p; k[1]=q; if(a>c){ k[2]=new int[3]; k[3]=new int[3]; for(int i=0;i<3;i++){ k[2][i]=(2*p[i]+q[i])/3; k[3][i]=(p[i]+2*q[i])/3; } } else { k[2]=new int[3]; for(int i=0;i<3;i++) k[2][i]=(p[i]+q[i])/2; k[3]=null; } return k; }
  public static byte[] Encode(Bitmap m){ var t=Head(m.Width,m.Height); int o=32;
    for(int y=0;y<m.Height;y+=8) for(int x=0;x<m.Width;x+=8) for(int s=0;s<4;s++,o+=8){ var px=new Color[16]; bool hole=false; for(int n=0;n<16;n++){ px[n]=m.GetPixel(x+(s&1)*4+n%4,y+(s>>1)*4+n/4); if(px[n].A<128) hole=true; }
      long best=long.MaxValue; int ba=0,bc=0; for(int a=0;a<16;a++) for(int c=a;c<16;c++){ if(px[a].A<128||px[c].A<128) continue; int u=To5(px[a]),v=To5(px[c]); if(hole?u>v:u<v){ int q=u;u=v;v=q; } if(!hole&&u==v) continue; long e=Err(px,Pal(u,v)); if(e<best){best=e;ba=u;bc=v;} }
      if(best==long.MaxValue&&!hole){ ba=bc=To5(px[0]); if(ba>0) bc=ba-1; else ba=1; } if(best==long.MaxValue&&hole){ ba=0;bc=0; }
      var k=Pal(ba,bc); t[o]=(byte)(ba>>8);t[o+1]=(byte)ba;t[o+2]=(byte)(bc>>8);t[o+3]=(byte)bc; for(int n=0;n<16;n++) t[o+4+n/4]|=(byte)(Near(px[n],k)<<(6-2*(n%4))); } return t; }
  static int Near(Color c,int[][] k){ if(c.A<128) return 3; int b=0; long be=long.MaxValue; for(int i=0;i<4;i++){ if(k[i]==null) continue; long e=D(c,k[i]); if(e<be){be=e;b=i;} } return b; }
  static long D(Color c,int[] k){ long r=c.R-k[0],g=c.G-k[1],b=c.B-k[2]; return r*r+2*g*g+b*b; }
  static long Err(Color[] p,int[][] k){ long s=0; foreach(var c in p){ if(c.A<128) continue; long b=long.MaxValue; for(int i=0;i<4;i++) if(k[i]!=null) b=Math.Min(b,D(c,k[i])); s+=b; } return s; }
  static void Dot(Graphics g,Color c,float x,float y,float r){ using(var b=new SolidBrush(c)) g.FillEllipse(b,x-r,y-r,2*r,2*r); }
  static void Cross(Graphics g,Color c,float x,float y,float r,float t){ using(var b=new SolidBrush(c)){ g.FillRectangle(b,x-r,y-t,2*r,2*t); g.FillRectangle(b,x-t,y-r,2*t,2*r); } }
  static GraphicsPath Round(float x,float y,float w,float h,float r){ var p=new GraphicsPath(); p.AddArc(x,y,2*r,2*r,180,90); p.AddArc(x+w-2*r,y,2*r,2*r,270,90); p.AddArc(x+w-2*r,y+h-2*r,2*r,2*r,0,90); p.AddArc(x,y+h-2*r,2*r,2*r,90,90); p.CloseFigure(); return p; }
  static void Body(Graphics g,GraphicsPath p,Color f,float line){ p.FillMode=FillMode.Winding; using(var pen=new Pen(Color.FromArgb(38,38,42),line*2)){ pen.LineJoin=LineJoin.Round; g.DrawPath(pen,p); } using(var b=new SolidBrush(f)) g.FillPath(b,p); }
  // drawn around 0,0, about 44 x 28
  static void Classic(Graphics g){ Color k=Color.FromArgb(24,24,28), s=Color.FromArgb(150,152,158);
    using(var b=Round(-20,-14.5f,13,6,2.5f)) Body(g,b,s,2); using(var b=Round(7,-14.5f,13,6,2.5f)) Body(g,b,s,2);
    using(var b=Round(-21,-12,42,24,8)) Body(g,b,Color.FromArgb(246,246,248),2);
    Cross(g,k,-14,-3.5f,4.6f,1.6f); foreach(var d in new float[][]{new float[]{0,-3.8f},new float[]{0,3.8f},new float[]{-3.8f,0},new float[]{3.8f,0}}) Dot(g,k,14+d[0],-3.5f+d[1],1.75f);
    Dot(g,k,-8.5f,6.2f,4); Dot(g,s,-8.5f,6.2f,2.6f); Dot(g,k,8.5f,6.2f,4); Dot(g,s,8.5f,6.2f,2.6f); }
  static void Cube(Graphics g){ Color k=Color.FromArgb(24,24,28), s=Color.FromArgb(196,196,204), f=Color.FromArgb(104,92,178);
    var p=new GraphicsPath(); p.AddEllipse(-22,-13,20,20); p.AddEllipse(2,-13,20,20); p.AddPath(Round(-13,-12,26,17,5),false);
    p.AddPolygon(new PointF[]{new PointF(-22,-3),new PointF(-12,5),new PointF(-14,15),new PointF(-18,17),new PointF(-21.5f,14)}); p.AddPolygon(new PointF[]{new PointF(21.5f,14),new PointF(18,17),new PointF(14,15),new PointF(12,5),new PointF(22,-3)}); p.AddEllipse(-13,-1,11,11); p.AddEllipse(2,-1,11,11);
    Body(g,p,f,2); Dot(g,k,-13,-4,5.2f); Dot(g,s,-13,-4,3.8f); Dot(g,Color.FromArgb(40,178,112),13,-4,4); Dot(g,Color.FromArgb(222,48,48),8.3f,0.2f,1.9f); Dot(g,s,18.3f,-5.5f,1.6f); Dot(g,s,12,-9.6f,1.6f);
    Cross(g,s,-7.5f,4.5f,3.6f,1.3f); Dot(g,Color.FromArgb(244,200,40),7.5f,4.5f,3.3f); }
  static Bitmap Draw(int w,int h,float cx,float cy,float z,float zy,bool cube){ const int Q=8; var b=new Bitmap(w*Q,h*Q); using(var g=Graphics.FromImage(b)){ g.SmoothingMode=SmoothingMode.None; g.ScaleTransform(Q,Q); g.TranslateTransform(cx,cy); g.ScaleTransform(z,zy); if(cube) Cube(g); else if(rem) Remote(g); else Classic(g); }
    var m=new Bitmap(w,h); for(int y=0;y<h;y++) for(int x=0;x<w;x++){ int r=0,gr=0,bl=0,n=0; for(int j=0;j<Q;j++) for(int i=0;i<Q;i++){ var c=b.GetPixel(x*Q+i,y*Q+j); if(c.A>0){ r+=c.R;gr+=c.G;bl+=c.B;n++; } } if(n>=Q*Q/2) m.SetPixel(x,y,Color.FromArgb(255,r/n,gr/n,bl/n)); } b.Dispose(); return m; }
  static void Remote(Graphics g){ Color k=Color.FromArgb(24,24,28), s=Color.FromArgb(150,152,158);
    using(var b=Round(-21,-6.5f,42,13,2.5f)) Body(g,b,Color.FromArgb(246,246,248),2);
    Cross(g,k,-14.5f,0,3.8f,1.35f); Dot(g,k,-5.5f,0,3.2f); Dot(g,s,-5.5f,0,2); foreach(float y in new float[]{-3.2f,0,3.2f}) Dot(g,s,2,y,1.1f); Dot(g,k,10,0,2.2f); Dot(g,s,10,0,1.1f); Dot(g,k,16,0,2.2f); Dot(g,s,16,0,1.1f); }
  // the three controllers for the loading screen: 15 colours as Y U V 0 (first = nothing there), then four bits a pixel
  public static string Sprite(int kind,string name,int w,int h){ Bitmap m; if(kind>0) m=Draw(w,h,w/2f,kind==2?16.5f:19.5f,1.02f,1.05f,kind==2); else { rem=true; try{ m=Draw(w,h,w/2f,h/2f,1.02f,1.05f,false); } finally{ rem=false; } }
    var px=new System.Collections.Generic.List<int[]>(); for(int y=0;y<h;y++) for(int x=0;x<w;x++){ var c=m.GetPixel(x,y); if(c.A>0) px.Add(new int[]{c.R,c.G,c.B}); }
    var k=new System.Collections.Generic.List<double[]>(); k.Add(new double[]{px[0][0],px[0][1],px[0][2]}); while(k.Count<15){ double bd=-1; int[] bp=null; foreach(var p in px){ double d=1e9; foreach(var q in k) d=Math.Min(d,Q2(p,q)); if(d>bd){bd=d;bp=p;} } k.Add(new double[]{bp[0],bp[1],bp[2]}); }
    for(int r=0;r<12;r++){ var s=new double[15,4]; foreach(var p in px){ int i=Best(p,k); s[i,0]+=p[0];s[i,1]+=p[1];s[i,2]+=p[2];s[i,3]++; } for(int i=0;i<15;i++) if(s[i,3]>0) k[i]=new double[]{s[i,0]/s[i,3],s[i,1]/s[i,3],s[i,2]/s[i,3]}; }
    var o=new System.Text.StringBuilder(name+"p: .long 0"); foreach(var c in k) o.AppendFormat(",0x{0:X2}{1:X2}{2:X2}00",(int)(16+.257*c[0]+.504*c[1]+.098*c[2]),(int)(128-.148*c[0]-.291*c[1]+.439*c[2]),(int)(128+.439*c[0]-.368*c[1]-.071*c[2])); o.Append("\n"+name+":");
    for(int y=0;y<h;y++){ o.Append(" .byte "); for(int x=0;x<w;x+=2){ int v=0; for(int j=0;j<2;j++){ var c=m.GetPixel(x+j,y); v=v*16+(c.A>0?1+Best(new int[]{c.R,c.G,c.B},k):0); } o.Append((x>0?",":"")+v); } o.Append('\n'); } return o.ToString(); }
  static bool rem; static double Q2(int[] p,double[] q){ double r=p[0]-q[0],g=p[1]-q[1],b=p[2]-q[2]; return r*r+2*g*g+b*b; }
  static int Best(int[] p,System.Collections.Generic.List<double[]> k){ int b=0; for(int i=1;i<k.Count;i++) if(Q2(p,k[i])<Q2(p,k[b])) b=i; return b; }
  public static Bitmap Icon(bool cube){ return Draw(64,64,32,cube?31:32,0.76f,0.92f,cube); }
  static void Lay(Bitmap m,Bitmap b,int Q){ for(int y=0;y<128;y++) for(int x=0;x<64;x++){ int r=0,gr=0,bl=0,n=0; for(int j=0;j<Q;j++) for(int i=0;i<Q;i++){ var c=b.GetPixel(x*Q+i,y*Q+j); if(c.A>0){ r+=c.R;gr+=c.G;bl+=c.B;n++; } } if(n>=Q*Q/2) m.SetPixel(x,y,Color.FromArgb(255,r/n,gr/n,bl/n)); } b.Dispose(); }
  static void Glove(Graphics g,GraphicsPath p,Color glove,float dark,float light){ using(var n=new Pen(Color.Black,2*(dark+light))){ n.LineJoin=LineJoin.Round; g.DrawPath(n,p); } using(var n=new Pen(Color.FromArgb(240,238,224),2*light)){ n.LineJoin=LineJoin.Round; g.DrawPath(n,p); } using(var s=new SolidBrush(glove)) g.FillPath(s,p); }
  // the player's own hand (glove colour) behind the controller, the thumb lies over its lower edge
  static readonly Color[] Gloves={Color.FromArgb(40,122,160),Color.FromArgb(200,52,54),Color.FromArgb(118,182,40),Color.FromArgb(234,208,80)};
  public static Bitmap Hand(int player,bool cube){ const int Q=8; Color glove=Gloves[player]; var m=new Bitmap(64,128);
    var edge=new PointF[]{new PointF(24.3f,62.8f),new PointF(20.8f,64.8f),new PointF(18.4f,70.5f),new PointF(16.4f,77),new PointF(14.3f,83),new PointF(12.2f,88.5f),new PointF(11.4f,94),new PointF(13.2f,100),new PointF(19,105.8f),new PointF(26,109.5f)};
    var palm=new List<PointF>(edge); palm.AddRange(new PointF[]{new PointF(34,107),new PointF(42,101.5f),new PointF(47.3f,96),new PointF(47.3f,88),new PointF(45.2f,80),new PointF(45,68),new PointF(42,62)});
    var a=new Bitmap(64*Q,128*Q); using(var g=Graphics.FromImage(a)){ g.ScaleTransform(Q,Q); using(var p=new GraphicsPath()){ p.AddClosedCurve(palm.ToArray(),.5f); Glove(g,p,glove,4,1.5f); } } Lay(m,a,Q);
    var k=Draw(64,128,31.5f,cube?54:55,1.16f,1.16f,cube); for(int y=0;y<128;y++) for(int x=0;x<64;x++) if(k.GetPixel(x,y).A>0) m.SetPixel(x,y,k.GetPixel(x,y));
    // thumb over the controller: line from its crease over the tip down the left edge of the hand
    var t=new List<PointF>{new PointF(25.6f,79.5f),new PointF(27.8f,71),new PointF(27.6f,65.6f)}; for(int i=0;i<7;i++) t.Add(edge[i]);
    a=new Bitmap(64*Q,128*Q); using(var g=Graphics.FromImage(a)) using(var p=new GraphicsPath()){ g.ScaleTransform(Q,Q); p.AddCurve(t.ToArray(),.5f);
      using(var n=new Pen(Color.Black,6)){ n.LineJoin=LineJoin.Round; n.StartCap=LineCap.Round; g.DrawPath(n,p); } using(var n=new Pen(Color.FromArgb(240,238,224),3)){ n.LineJoin=LineJoin.Round; n.StartCap=LineCap.Round; g.DrawPath(n,p); }
      using(var f=new GraphicsPath()) using(var s=new SolidBrush(glove)){ f.AddCurve(t.ToArray(),.5f); f.AddLine(edge[6],new PointF(24,94)); f.CloseFigure(); g.FillPath(s,f); } } Lay(m,a,Q); return m; }
  static Bitmap Size(Bitmap s,int w,int h){ var b=new Bitmap(w,h); using(var g=Graphics.FromImage(b)){ g.InterpolationMode=InterpolationMode.HighQualityBicubic; g.PixelOffsetMode=PixelOffsetMode.HighQuality; using(var a=new System.Drawing.Imaging.ImageAttributes()){ a.SetWrapMode(WrapMode.TileFlipXY); g.DrawImage(s,new Rectangle(0,0,w,h),0,0,s.Width,s.Height,GraphicsUnit.Pixel,a); } } return b; }
  // the board of the controller map with its title: steel frame, blue field, worn orange band. Units of a 640 x 448 screen, stored as 512 x 512
  static void Fill(Graphics g,RectangleF r,Color a,Color b){ using(var s=new LinearGradientBrush(new RectangleF(r.X,r.Y-1,r.Width,r.Height+2),a,b,90f)) g.FillRectangle(s,r); }
  static GraphicsPath Cutout(float x,float y,float w,float h,float c){ var p=new GraphicsPath(); p.AddPolygon(new PointF[]{new PointF(x+c,y),new PointF(x+w-c,y),new PointF(x+w,y+c),new PointF(x+w,y+h-c),new PointF(x+w-c,y+h),new PointF(x+c,y+h),new PointF(x,y+h-c),new PointF(x,y+c)}); return p; }
  public static Bitmap Board(string title){ var c=new Bitmap(1280,896); var n=new Random(11); using(var g=Graphics.FromImage(c)){ g.SmoothingMode=SmoothingMode.AntiAlias; g.ScaleTransform(2,2);
      using(var p=Cutout(36,10,568,388,7)) using(var b=new LinearGradientBrush(new RectangleF(36,9,568,390),Color.FromArgb(74,76,80),Color.FromArgb(40,41,44),90f)){ g.FillPath(b,p); using(var q=new Pen(Color.FromArgb(18,18,20),3)) g.DrawPath(q,p); }
      using(var p=Cutout(40,14,560,380,6)) using(var q=new Pen(Color.FromArgb(104,107,112),1.4f)) g.DrawPath(q,p);
      foreach(float x in new float[]{37.5f,594.5f}){ using(var b=new SolidBrush(Color.FromArgb(28,29,31))) g.FillRectangle(b,x,130,8,140); using(var q=new Pen(Color.FromArgb(96,98,102),1)) for(int i=0;i<9;i++) g.DrawLine(q,x+1,138+i*15,x+7,144+i*15); }
      foreach(float x in new float[]{44,596}) foreach(float y in new float[]{19,389}){ Dot(g,Color.FromArgb(22,22,24),x,y,2.6f); Dot(g,Color.FromArgb(128,131,136),x-.4f,y-.4f,1.5f); }
      for(int i=0;i<150;i++){ float x=36+(float)n.NextDouble()*566,y=n.Next(2)==0?12+(float)n.NextDouble()*10:386+(float)n.NextDouble()*10; using(var q=new Pen(Color.FromArgb(60,n.Next(2)==0?Color.White:Color.Black),.6f)) g.DrawLine(q,x,y,x+2+(float)n.NextDouble()*9,y+(float)n.NextDouble()*3-1.5f); }
      Fill(g,new RectangleF(50,24,540,362),Color.FromArgb(14,18,22),Color.FromArgb(14,18,22)); var fd=new RectangleF(52,26,536,358); Fill(g,fd,Color.FromArgb(52,92,106),Color.FromArgb(116,196,218));
      for(int y=68;y<384;y+=3) using(var q=new Pen(Color.FromArgb(14,0,20,30),1)) g.DrawLine(q,52,y,588,y); for(int i=0;i<18;i++) using(var q=new Pen(Color.FromArgb(4*(18-i),0,12,20),1.2f)) g.DrawRectangle(q,52+i,26+i,536-2*i,358-2*i);
      var st=g.Save(); g.SetClip(new RectangleF(52,26,536,42)); Fill(g,new RectangleF(52,26,536,42),Color.FromArgb(226,78,36),Color.FromArgb(252,196,92));
      for(int i=0;i<46;i++){ float x=52+(float)n.NextDouble()*536,y=26+(float)n.NextDouble()*40; using(var q=new Pen(Color.FromArgb(n.Next(40,120),n.Next(3)==0?Color.White:Color.FromArgb(150,40,16)),(float)n.NextDouble()*2+.4f)) g.DrawLine(q,x,y,x+20+(float)n.NextDouble()*60,y-(float)n.NextDouble()*9); }
      var low=new List<PointF>{new PointF(52,70),new PointF(52,62)}; for(float x=52;x<590;x+=5) low.Add(new PointF(x,64.5f-(float)n.NextDouble()*4-(x>470?(x-470)*.03f:0))); low.Add(new PointF(590,70)); g.FillPolygon(Brushes.Black,low.ToArray());
      ModFont.Big(g,title,320,45.5f,24.5f,2.4f,9,true); g.Restore(st); }
    var r=Size(c,512,512); c.Dispose(); for(int y=0;y<512;y++) for(int x=0;x<512;x++){ var p=r.GetPixel(x,y); r.SetPixel(x,y,p.A<128?Color.FromArgb(0,0,0,0):Color.FromArgb(255,p.R,p.G,p.B)); } return r; }
  // all sizes of a picture, down to 8 x 8
  public static byte[] EncodeAll(Bitmap m){ var t=new byte[174784]; Array.Copy(Head(512,512),t,32); t[3]=7; int o=32; for(int s=512;s>=8;s/=2){ using(var b=Size(m,s,s)){ var e=Encode(b); Array.Copy(e,32,t,o,e.Length-32); o+=e.Length-32; } } if(o!=t.Length) throw new Exception("size"); return t; }
}