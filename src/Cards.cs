using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
public class VoteCards{
 static Color ink=Color.FromArgb(66,37,24),paper=Color.FromArgb(255,235,203);
 static Graphics g;
 static Random rng=new Random(52);
 static void Fill(GraphicsPath p,Color col){using(var b=new SolidBrush(col))g.FillPath(b,p);}
 static void Line(GraphicsPath p,Color c,float w){
   using(var pen=new Pen(c,w)){pen.LineJoin=LineJoin.Round;pen.StartCap=pen.EndCap=LineCap.Round;g.DrawPath(pen,p);}
 }
 static void Letter(string face,string s,float x,float y,float ht,Color fill,Color edge,float w,bool bold){
   using(var p=new GraphicsPath()){
    p.AddString(s,new FontFamily(face),bold?1:0,120,new PointF(0,0),StringFormat.GenericTypographic);
    var box=p.GetBounds();float k=ht/box.Height;
    using(var t=new Matrix(k,0,0,k,x-(box.X+box.Width/2)*k,y-(box.Y+box.Height/2)*k))p.Transform(t);
    if(w>0)Line(p,edge,w); Fill(p,fill);
   }
 }
 static void Tile(int center,int width,int vote,bool selected,bool faded,bool option,float tilt){
  GraphicsState state=g.Save();g.TranslateTransform(center,79);g.RotateTransform(tilt);
  Color accent=vote==1?Color.FromArgb(34,135,86):vote==2?Color.FromArgb(205,66,46):Color.FromArgb(207,131,25);
  int x=width/2;
  var shape=new GraphicsPath();
  shape.AddClosedCurve(new Point[]{new Point(-x+6,-52),new Point(-x+28,-66),new Point(0,-65),new Point(x-34,-67),new Point(x-6,-56),new Point(x,0),new Point(x-5,51),new Point(x-29,65),new Point(0,64),new Point(-x+25,66),new Point(-x+2,48),new Point(-x,1)},.46f);
  g.TranslateTransform(0,7);Fill(shape,Color.FromArgb(120,38,15,7));g.TranslateTransform(0,-7);
  Color top=selected?Color.FromArgb(255,219,99):Color.FromArgb(255,241,218);
  Color bot=selected?Color.FromArgb(245,160,28):Color.FromArgb(246,215,174);
  using(var b=new LinearGradientBrush(new Point(0,-70),new Point(0,70),top,bot))g.FillPath(b,shape);
  Line(shape,ink,6);g.SetClip(shape);
  using(var dark=new SolidBrush(Color.FromArgb(14,144,77,24)))
  using(var light=new SolidBrush(Color.FromArgb(34,255,254,235))){
   for(int i=0;i<9000;i++)g.FillEllipse(i%2==0?dark:light,rng.Next(-x,x),rng.Next(-68,68),rng.Next(1,6),rng.Next(1,4));
  }
  Line(shape,Color.FromArgb(130,255,250,211),12);g.ResetClip(); Line(shape,ink,5);
  if(option){
   var coin=new GraphicsPath();coin.AddEllipse(-x+23,-43,86,86);
   Fill(coin,accent);Line(coin,ink,5);
   Letter("Comic Sans MS",vote==1?"Y":"N",-x+66,0,49,Color.White,ink,4,true);
   Letter("Microsoft YaHei","是否"[vote-1].ToString(),selected?16:42,-1,79,ink,paper,5,true);
   if(selected){
    var check=new GraphicsPath();check.AddLines(new Point[]{new Point(x-92,0),new Point(x-71,22),new Point(x-34,-25)});
    Line(check,ink,24);Line(check,Color.White,12);
   }
  }else{
   Letter("Microsoft YaHei",vote==1?"是":vote==2?"否":"平票",0,-2,86,accent,ink,11,true);
  }
  if(faded)Fill(shape,Color.FromArgb(104,230,207,178));
  g.Restore(state);
 }
 public static void Build(string path){
  for(int i=1;i<=6;i++){
   using(var bmp=new Bitmap(i<4?384:864,164,PixelFormat.Format32bppArgb)){
    using(g=Graphics.FromImage(bmp)){
     g.SmoothingMode=SmoothingMode.AntiAlias;
     if(i<4)Tile(192,350,i,false,false,false,-.55f);
     else{Tile(216,400,1,i==5,i==6,true,-.7f);Tile(648,400,2,i==6,i==5,true,.7f);}
    }
    bmp.Save(Path.Combine(path,i+".png"),ImageFormat.Png);
   }
  }
 }
}
public class Generate{ public static void Main(string[] args){VoteCards.Build(args[0]);}}
