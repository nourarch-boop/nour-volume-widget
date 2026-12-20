// Rendering port of contents/ui/VolumeKnob.qml and SoundBars.qml (GPL-3.0-or-later).
using System;
using System.Globalization;
using System.Windows;
using System.Windows.Media;
namespace NourVolume {
 internal sealed class Theme {
  public string Name,Glow,Edge,Arc;
  Theme(string n,string g,string e,string a){Name=n;Glow=g;Edge=e;Arc=a;}
  public static readonly Theme[] All={
   new Theme("Copper (Default)","#ff7a59","#cc4c2c","#ffded6"),new Theme("Nour pink","#f45a8f","#fa316e","#ffc1d6"),new Theme("Sunset","#ff7a59","#e8366f","#ffe0c2"),new Theme("Ocean","#3a9bf0","#6a5cf5","#d4f3ff"),new Theme("Aurora","#41c9c9","#a06bff","#dcfff0"),new Theme("Gold","#e8b04a","#d0812b","#fff1cf"),new Theme("Moonlight","#c9c3d6","#ffffff","#ffffff"),new Theme("Ruby","#e0334f","#a8173a","#ffd0d6"),new Theme("Coral","#ff7a66","#e84b5a","#ffe3da"),new Theme("Mint","#4fd6a5","#1fa37f","#e2fff3"),new Theme("Lavender","#a98bff","#7a5cf0","#efe6ff"),new Theme("Ice","#9fdcff","#5aa9e6","#ffffff"),new Theme("Ember","#ff8a3d","#e2402b","#fff0cc"),new Theme("Custom colour","#ff7a59","#cc4c2c","#ffded6")};
  public static Theme Resolve(Settings s){if(s.ThemeIndex<13)return All[Math.Max(0,s.ThemeIndex)];var c=Art.ColorOf(s.CustomColor);var g=System.Drawing.Color.FromArgb(c.R,c.G,c.B);double h=g.GetHue(),mx=Math.Max(c.R,Math.Max(c.G,c.B))/255.0,mn=Math.Min(c.R,Math.Min(c.G,c.B))/255.0,sat=mx==0?0:(mx-mn)/mx;return new Theme("Custom colour",s.CustomColor,Hsv(h,Math.Min(1,sat*1.08+.08),mx*.8),Hsv(h,sat*.25,1));}
  static string Hsv(double h,double s,double v){double c=v*s,x=c*(1-Math.Abs(h/60%2-1)),m=v-c;double r=0,g=0,b=0;switch((int)h/60){case 0:r=c;g=x;break;case 1:r=x;g=c;break;case 2:g=c;b=x;break;case 3:g=x;b=c;break;case 4:r=x;b=c;break;default:r=c;b=x;break;}return String.Format("#{0:X2}{1:X2}{2:X2}",(int)Math.Round((r+m)*255),(int)Math.Round((g+m)*255),(int)Math.Round((b+m)*255));}
 }
 internal static class Art {
  public static Color ColorOf(string s){try{return (Color)ColorConverter.ConvertFromString(s);}catch{return Colors.White;}}
  public static Color A(string s,double a){Color c=ColorOf(s);c.A=(byte)Math.Round(255*Math.Max(0,Math.Min(1,a)));return c;}
  public static Brush B(string s,double a=1){return new SolidColorBrush(A(s,a));}
  public static Pen P(string s,double w,double a=1){return new Pen(B(s,a),w){StartLineCap=PenLineCap.Round,EndLineCap=PenLineCap.Round};}
  static Point Polar(double r,double a){return new Point(r*Math.Cos(a*Math.PI/180),r*Math.Sin(a*Math.PI/180));}
  static void Arc(DrawingContext d,double r,double start,double end,Pen pen){if(end-start<.01)return;var f=new PathFigure{StartPoint=Polar(r,start),IsClosed=false,IsFilled=false};f.Segments.Add(new ArcSegment(Polar(r,end),new Size(r,r),0,end-start>180,SweepDirection.Clockwise,true));d.DrawGeometry(null,pen,new PathGeometry(new[]{f}));}
  static void Circle(DrawingContext d,Brush b,Pen p,double r){d.DrawEllipse(b,p,new Point(),r,r);}
  static RadialGradientBrush Radial(Point center,double r,params GradientStop[] stops){var b=new RadialGradientBrush(new GradientStopCollection(stops)){MappingMode=BrushMappingMode.Absolute,Center=center,GradientOrigin=center,RadiusX=r,RadiusY=r};return b;}
  static GradientStop G(string s,double offset,double alpha=1){return new GradientStop(A(s,alpha),offset);}
  static Typeface Font(string name,FontWeight weight){return new Typeface(new FontFamily(name),FontStyles.Normal,weight,FontStretches.Normal);}
  public static FormattedText Text(string text,double size,Brush b,bool serif=false,bool bold=false){return new FormattedText(text,CultureInfo.CurrentCulture,FlowDirection.LeftToRight,Font(serif?"Noto Serif Display, Georgia":"Noto Sans, Segoe UI",bold?FontWeights.DemiBold:FontWeights.Normal),size,b);}
  public static void Label(DrawingContext d,string text,Point p,double size,string color,bool raised=false,bool serif=false,bool bold=false,double maxWidth=0){var t=Text(text,size,B(color),serif,bold);if(maxWidth>0){t.MaxTextWidth=maxWidth;t.MaxTextHeight=size*3.8;t.Trimming=TextTrimming.CharacterEllipsis;}if(raised){var shadow=Text(text,size,B("#000000",.6),serif,bold);if(maxWidth>0){shadow.MaxTextWidth=maxWidth;shadow.MaxTextHeight=size*3.8;shadow.Trimming=TextTrimming.CharacterEllipsis;}d.DrawText(shadow,new Point(p.X,p.Y+1));}d.DrawText(t,p);}
  public static void Knob(DrawingContext d,Rect rect,double v,bool muted,Settings settings,Theme theme){
   string style=settings.DialStyle;bool none=style=="none"||rect.Width<72,inside=style=="watchInside"||style=="chronoCurved";double logical=none?150:180,scale=rect.Width/logical,k=none?1:inside?.87:.96,arc=none?69:inside?82:73;
   d.PushTransform(new TranslateTransform(rect.X+rect.Width/2,rect.Y+rect.Height/2));d.PushTransform(new ScaleTransform(scale,scale));v=Math.Max(0,Math.Min(1,v));
   if(settings.HaloGlow){double a=muted?.1225:.35+.65*v,r=none?75:Math.Min(90,arc+7);Circle(d,Radial(new Point(),r,G(theme.Glow,.68,0),G(theme.Glow,.8,.95*a),G(theme.Edge,.9,.35*a),G(theme.Edge,1,0)),null,r);}
   Arc(d,arc,135,405,P(settings.HaloGlow?"#3a3143":"#ffffff",3,settings.HaloGlow?1:.2));
   if(!muted&&v>.001){if(settings.HaloGlow)Arc(d,arc,135,135+270*v,P(theme.Glow,9,.22));Arc(d,arc,135,135+270*v,P(theme.Arc,3));}
   if(!none){bool amp=style=="amp10";int n=amp?40:50,step=amp?4:inside?5:10;
    for(int i=0;i<=n;i++){bool major=i%step==0,mid=i%(amp?2:5)==0,lit=!muted&&i/(double)n<=v+.001;double a=135+270*i/(double)n,rout=inside?77.5:68.5,rin=inside?(major?70.5:73.5):(major?59:mid?(amp?62:61.5):(amp?64.5:64));double w=inside?(major?1.3:.75):(major?amp?1.35:1.4:mid?amp?.95:1.1:amp?.7:.75);
     d.DrawLine(P(lit?theme.Arc:"#ffffff",w,lit?(major?.96:.65):(major?.42:.22)),Polar(rin,a),Polar(rout,a));
     if(major){Point p=Polar(inside?60.5:amp?82.5:83,a);var t=Text((amp?i/4:i*2).ToString(),inside?6.2:amp?7.2:6.8,B(lit?theme.Arc:"#ffffff",lit?.96:.48));if(style=="chronoCurved"){d.PushTransform(new RotateTransform(a+90,p.X,p.Y));}d.DrawText(t,new Point(p.X-t.Width/2,p.Y-t.Height/2));if(style=="chronoCurved")d.Pop();}
    }
   }
   Circle(d,B("#070608"),null,57*k);
   var ring=new LinearGradientBrush(new GradientStopCollection(new[]{G("#f4f4f6",0),G("#bcbcc2",.35),G("#626268",.68),G("#d4d4da",1)}),new Point(-50*k,-50*k),new Point(50*k,50*k)){MappingMode=BrushMappingMode.Absolute};Circle(d,null,new Pen(ring,8*k),50*k);Circle(d,null,P("#000000",1,.549),54.2*k);
   Circle(d,Radial(new Point(-8*k,-13*k),70*k,G("#2f2d33",0),G("#17161a",.7),G("#0b0a0c",1)),P("#000000",1.5,.6),46*k);
   Arc(d,38*k,205,290,P("#ffffff",6*k,.0706));
   if(!muted){Circle(d,null,P("#ff2846",4*k,38/255.0),46*k);Circle(d,null,P("#ff2846",.9,175/255.0),46*k);Circle(d,null,P("#ff2846",4*k,13/255.0),54*k);Circle(d,null,P("#ff2846",.9,105/255.0),54*k);}
   Point led=Polar(35*k,135+270*v);double core=4.2*k,level=muted?0:.75+.25*v;
   if(level>.01){d.PushClip(new EllipseGeometry(new Point(),46*k,46*k));d.DrawEllipse(Radial(led,22*k,G("#ff2846",0,.843*level),G("#ff2846",.22,.529*level),G("#ff2846",.5,.216*level),G("#ff2846",1,0)),null,led,22*k,22*k);d.Pop();}
   d.DrawEllipse(Radial(new Point(led.X-core*.3,led.Y-core*.3),core*1.2,new GradientStop(Mix("#6a4a55","#ff8a9a",level),0),new GradientStop(Mix("#4a2c36","#ff2d4a",level),.45),new GradientStop(Mix("#2a1a20","#b3001e",level),1)),null,led,core,core);
   d.Pop();d.Pop();
  }
  static Color Mix(string a,string b,double t){Color x=ColorOf(a),y=ColorOf(b);return Color.FromRgb((byte)(x.R+(y.R-x.R)*t),(byte)(x.G+(y.G-x.G)*t),(byte)(x.B+(y.B-x.B)*t));}
 }
 internal sealed class Bars {
  double[] bar=new double[0],cap=new double[0],hold=new double[0],vel=new double[0];double phase,blend,silence=10;
  public void Frame(Settings s,bool live,double[] src,double dt,int n){if(bar.Length!=n){bar=new double[n];cap=new double[n];hold=new double[n];vel=new double[n];}if(live){silence=0;blend=Math.Min(1,blend+dt*7.5);}else{silence+=dt;if(silence>.85)blend=Math.Max(0,blend-dt*1.15);}phase+=dt*1.85*s.IdleSpeed/45.0;
   double smooth=s.Smoothing/100.0,attack=1-Math.Pow(Math.Max(.02,smooth*.45),dt*60),release=1-Math.Pow(Math.Max(.08,.55+smooth*.40),dt*60),speed=(s.CapFallSpeed-10)/90.0;
   for(int i=0;i<n;i++){double u=i/(double)Math.Max(1,n-1),pos=u*(src.Length-1);int a=(int)pos;double val=src[a]*(1-pos+a)+src[Math.Min(src.Length-1,a+1)]*(pos-a);double idle=(.48*(.5+.5*Math.Sin(u*10.5-phase*1.1))+.30*(.5+.5*Math.Sin(u*17.5+phase*.68+1.2))+.22*(.5+.5*Math.Sin(u*5-phase*.38+2.6)))*(.72+.28*Math.Sin(u*Math.PI))*s.IdleHeight/100.0;
    double target=Math.Min(1,val*s.Sensitivity/100.0)*blend+(s.IdleWave?idle*(1-blend):0);bar[i]+=(target-bar[i])*(target>bar[i]?attack:release);
    if(bar[i]>=cap[i]){cap[i]=bar[i];hold[i]=.22-speed*.14;vel[i]=0;}else if(hold[i]>0)hold[i]-=dt;else{vel[i]+=(.55+speed*2.2)*dt;cap[i]=Math.Max(bar[i],cap[i]-vel[i]*dt);}
   }}
  static Geometry BarShape(Rect r,double top,double bottom){top=Math.Min(top,r.Height/2);bottom=Math.Min(bottom,r.Height/2);var g=new StreamGeometry();using(var c=g.Open()){c.BeginFigure(new Point(r.Left+top,r.Top),true,true);c.LineTo(new Point(r.Right-top,r.Top),true,false);c.QuadraticBezierTo(new Point(r.Right,r.Top),new Point(r.Right,r.Top+top),true,false);c.LineTo(new Point(r.Right,r.Bottom-bottom),true,false);c.QuadraticBezierTo(new Point(r.Right,r.Bottom),new Point(r.Right-bottom,r.Bottom),true,false);c.LineTo(new Point(r.Left+bottom,r.Bottom),true,false);c.QuadraticBezierTo(new Point(r.Left,r.Bottom),new Point(r.Left,r.Bottom-bottom),true,false);c.LineTo(new Point(r.Left,r.Top+top),true,false);c.QuadraticBezierTo(new Point(r.Left,r.Top),new Point(r.Left+top,r.Top),true,false);}return g;}
  public void Draw(DrawingContext d,Settings s,Theme t,Rect r){if(bar.Length==0)return;string col=s.BarsColorMode==1?t.Arc:s.BarsColorMode==2?s.BarsCustomColor:"#ffffff";double slot=r.Width/bar.Length,w=Math.Max(2,Math.Floor(slot*(1-s.BarsSpacing/100.0))),reserve=s.PeakCaps?s.CapHeight+s.CapGap+2:2,usable=Math.Max(6,r.Height-reserve-s.MinBarHeight);double a=s.FillOpacity/100.0,b=s.BorderOpacity/100.0;
   Brush fill=s.Gradient?new LinearGradientBrush(Art.A(col,Math.Min(1,a*1.30)),Art.A(col,a*.48),90):Art.B(col,a);Pen outline=s.BorderWidth>0?Art.P(col,s.BorderWidth,b):null,capPen=s.BorderWidth>0?Art.P(col,s.BorderWidth,Math.Min(1,b*1.06)):null;
   for(int i=0;i<bar.Length;i++){double x=r.X+Math.Round(i*slot+(slot-w)/2),h=Math.Min(r.Height,Math.Round(s.MinBarHeight+bar[i]*usable)),rad=Math.Min(s.BarsRadius,w*.45);Rect br=new Rect(x,r.Bottom-h,w,h);d.DrawGeometry(fill,outline,BarShape(br,rad,Math.Min(1,s.BarsRadius)));
    if(s.PeakCaps){double by=Math.Max(h+s.CapGap,Math.Round(s.MinBarHeight+cap[i]*usable)+s.CapGap),y=Math.Max(r.Top,r.Bottom-by-s.CapHeight),cr=Math.Min(s.CapHeight*.48,Math.Max(1.5,s.BarsRadius*.75));d.DrawRoundedRectangle(Art.B(col,a*.72),capPen,new Rect(x,y,w,s.CapHeight),cr,cr);}
   }
  }
 }
}
