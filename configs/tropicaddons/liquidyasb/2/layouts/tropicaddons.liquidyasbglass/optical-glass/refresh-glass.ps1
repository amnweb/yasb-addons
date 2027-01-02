param(
 [Parameter(Mandatory=$true)][string]$Source,
 [Parameter(Mandatory=$true)][string]$CacheDir,
 [Parameter(Mandatory=$true)][int]$ScreenWidth,[Parameter(Mandatory=$true)][int]$ScreenHeight,
 [Parameter(Mandatory=$true)][int]$BarWidth,[Parameter(Mandatory=$true)][int]$BarHeight,
 [int]$BarX=0,[int]$BarY=0,[double]$Dpr=1,[ValidateRange(0,5)][int]$Mode=4,
 [int]$ScreenX=0,[int]$ScreenY=0,[int]$VirtualX=0,[int]$VirtualY=0,
 [int]$VirtualWidth=0,[int]$VirtualHeight=0,[int]$BackgroundRgb=0,
 [int]$Edge=0,[int]$Strip=0
)
$ErrorActionPreference='Stop'
if($Dpr -lt 0.5 -or $Dpr -gt 8 -or $BarWidth -lt 32 -or $BarWidth -gt 32768 -or $BarHeight -lt 8 -or $BarHeight -gt 1024 -or $ScreenWidth -lt 32 -or $ScreenHeight -lt 32){throw 'Unsupported bar geometry'}
if(-not (Test-Path -LiteralPath $Source -PathType Leaf)){throw 'Wallpaper unavailable'}
if(-not [IO.Path]::IsPathRooted($CacheDir)){throw 'CacheDir must be an absolute path'}
# The caller supplies the bar/monitor-specific DataFolder directory. Cleanup never traverses
# sibling directories, and refuses filesystem roots or any reparse-point ancestor.
$CacheDir=[IO.Path]::GetFullPath($CacheDir)
if($CacheDir.TrimEnd('\','/') -eq [IO.Path]::GetPathRoot($CacheDir).TrimEnd('\','/')){throw 'CacheDir must not be a filesystem root'}
[IO.Directory]::CreateDirectory($CacheDir) | Out-Null
function Test-LiquidCleanupDirectory([IO.DirectoryInfo]$Directory) {
    try {
        for($d=$Directory;$null -ne $d;$d=$d.Parent) {
            if(($d.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){return $false}
        }
        return $true
    } catch {return $false}
}
function Remove-LiquidAbandonedPending([string]$Directory) {
    $dir=[IO.DirectoryInfo]::new($Directory)
    if(-not (Test-LiquidCleanupDirectory $dir)){return}
    try {
        foreach($file in $dir.EnumerateFiles('liquid-render-*.pending.png',[IO.SearchOption]::TopDirectoryOnly)) {
            # Leave unowned legacy GUID-only names and all unrelated files alone.
            if($file.Name -notmatch '^liquid-render-([1-9][0-9]{0,9})-([1-9][0-9]{0,18})-([0-9a-f]{32})\.pending\.png$'){continue}
            $ownerPid=0; $ownerTicks=[long]0
            if(-not [int]::TryParse($Matches[1],[ref]$ownerPid) -or -not [long]::TryParse($Matches[2],[ref]$ownerTicks)){continue}
            $owner=$null
            try {
                $owner=[Diagnostics.Process]::GetProcessById($ownerPid)
            } catch [ArgumentException] {
                # This process ID no longer exists.
            } catch {continue}
            if($null -ne $owner) {
                try {
                    # PID reuse does not protect a previous process's old files.
                    # If we cannot verify the identity, leave the file alone.
                    if(-not $owner.HasExited -and $owner.StartTime.ToUniversalTime().Ticks -eq $ownerTicks){continue}
                } catch {continue}
                finally {$owner.Dispose()}
            }
            try {
                if((($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0) -and (Test-LiquidCleanupDirectory $dir)){ $file.Delete() }
            } catch {
                # A locked file, permissions or an interrupted cleanup must not block optics.
            }
        }
    } catch {
        # Inaccessible enumeration is also non-fatal. Rendering has its own error path.
    }
}
Remove-LiquidAbandonedPending $CacheDir
$owner=[Diagnostics.Process]::GetCurrentProcess()
try {$pendingPrefix='liquid-render-{0}-{1}-' -f $owner.Id,$owner.StartTime.ToUniversalTime().Ticks}
finally {$owner.Dispose()}
Add-Type -AssemblyName System.Drawing
$code=@'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Drawing.Drawing2D;
public static class LiquidWallpaperLens {
 static double C(double a,double l,double h){return Math.Max(l,Math.Min(h,a));}
 static double S(double a,double b,double x){double t=C((x-a)/(b-a),0,1);return t*t*(3-2*t);}
 static double D(double x,double y,double w,double h,double r){double qx=Math.Abs(x-w/2)-(w/2-r),qy=Math.Abs(y-h/2)-(h/2-r);return Math.Sqrt(Math.Max(qx,0)*Math.Max(qx,0)+Math.Max(qy,0)*Math.Max(qy,0))+Math.Min(Math.Max(qx,qy),0)-r;}
 static double minX,minY,maxX,maxY;
 // The strip is read into memory once: GetPixel and SetPixel lock the bitmap for every single pixel
 static int[] src;static int srcW;
 static Color P(int x,int y){return Color.FromArgb(src[y*srcW+x]);}
 static int[] Read(Bitmap b){var a=new int[b.Width*b.Height];var d=b.LockBits(new Rectangle(0,0,b.Width,b.Height),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);try{System.Runtime.InteropServices.Marshal.Copy(d.Scan0,a,0,a.Length);}finally{b.UnlockBits(d);}return a;}
 static double[] Sample(Bitmap b,double x,double y){
   x=C(x,minX,maxX);y=C(y,minY,maxY);int ix=(int)x,iy=(int)y; double fx=x-ix,fy=y-iy;
   Color a=P(ix,iy),c=P(ix+1,iy),d=P(ix,iy+1),e=P(ix+1,iy+1);
   return new double[]{(a.R*(1-fx)+c.R*fx)*(1-fy)+(d.R*(1-fx)+e.R*fx)*fy,(a.G*(1-fx)+c.G*fx)*(1-fy)+(d.G*(1-fx)+e.G*fx)*fy,(a.B*(1-fx)+c.B*fx)*(1-fy)+(d.B*(1-fx)+e.B*fx)*fy};
 }
 // One colour of a place between the pixels, named by where it lies in them: 16 red, 8 green, 0 blue
 static double One(int bit,double x,double y){
   x=C(x,minX,maxX);y=C(y,minY,maxY);int ix=(int)x,iy=(int)y,at=iy*srcW+ix;double fx=x-ix,fy=y-iy;
   return (((src[at]>>bit)&255)*(1-fx)+((src[at+1]>>bit)&255)*fx)*(1-fy)+(((src[at+srcW]>>bit)&255)*(1-fx)+((src[at+srcW+1]>>bit)&255)*fx)*fy;
 }
 static double Soft(int bit,double x,double y,double p){return (4*One(bit,x,y)+One(bit,x+p,y)+One(bit,x-p,y)+One(bit,x,y+p)+One(bit,x,y-p))/8;}
 // The colour the wallpaper is known by, or nothing if it is grey: the hue most of its coloured pixels share, a little
 // darker than the colours of the settings so that white text stays readable on it.
 public static string Tone="";
 static double L(double v){v/=255;return v<=.04045?v/12.92:Math.Pow((v+.055)/1.055,2.4);}
 static double[] H(double h,double s,double l){
  double c=(1-Math.Abs(2*l-1))*s,q=h/60,x=c*(1-Math.Abs(q%2-1)),m=l-c/2;int i=(int)q%6;
  double[] r=i==0?new[]{c,x,0}:i==1?new[]{x,c,0}:i==2?new[]{0,c,x}:i==3?new[]{0,x,c}:i==4?new[]{x,0,c}:new[]{c,0,x};
  for(int k=0;k<3;k++)r[k]=Math.Round((r[k]+m)*255);return r;
 }
 static string Known(Image original){
  const int n=64;
  using(var small=new Bitmap(n,n,PixelFormat.Format32bppArgb)){
   using(var g=Graphics.FromImage(small)){g.Clear(Color.Black);g.InterpolationMode=InterpolationMode.HighQualityBilinear;g.DrawImage(original,new Rectangle(0,0,n,n));}
   var part=new double[36];double all=0;var pixels=Read(small);
   foreach(int one in pixels){
    Color c=Color.FromArgb(one);int high=Math.Max(c.R,Math.Max(c.G,c.B)),low=Math.Min(c.R,Math.Min(c.G,c.B));double chroma=(high-low)/255.0;
    if(chroma<.06)continue;
    part[(int)(c.GetHue()/10)%36]+=chroma;all+=chroma;
   }
   if(all/pixels.Length<.035)return "";
   int best=0;double most=-1;
   for(int i=0;i<36;i++){double near=part[i]+.7*(part[(i+1)%36]+part[(i+35)%36]);if(near>most){most=near;best=i;}}
   double turn=0,weight=0;for(int d=-1;d<=1;d++){double w=part[(best+d+36)%36];turn+=w*(best+d+.5)*10;weight+=w;}
   double hue=(turn/weight+360)%360,sat=C(.35+all/pixels.Length*1.6,.4,.78),a=.2,b=.9;double[] rgb=null;
   for(int i=0;i<20;i++){double l=(a+b)/2;rgb=H(hue,sat,l);if(.2126*L(rgb[0])+.7152*L(rgb[1])+.0722*L(rgb[2])<.14)a=l;else b=l;}
   return "#"+((int)rgb[0]).ToString("x2")+((int)rgb[1]).ToString("x2")+((int)rgb[2]).ToString("x2");
  }
 }
 static double Y(Color c){return (.2126*c.R+.7152*c.G+.0722*c.B)/255;}
 // How light the brighter parts are, 0 to 1: a tenth of them is lighter still
 static double High(double[] light,int count){if(count<1)return -1;Array.Sort(light,0,count);return light[(int)((count-1)*.9)];}
 // How light it is behind the panels, which open from the bar into the nearer two thirds of the screen, and behind the bar
 public static double Behind=-1,Under=-1;
 static double Room(Image original,int sw,int sh,bool low,int mode,int monX,int monY,int vx,int vy,int vw,int vh,int bg){
  double s=Math.Min(1,64.0/Math.Max(sw,sh));int w=Math.Max(1,(int)(sw*s)),h=Math.Max(1,(int)(sh*s));
  using(var small=new Bitmap(w,h,PixelFormat.Format32bppArgb)){
   using(var g=Graphics.FromImage(small)){g.ScaleTransform((float)s,(float)s);Lay(g,original,0,0,sw,sh,sw,sh,mode,monX,monY,vx,vy,vw,vh,bg);}
   var all=Read(small);var light=new double[all.Length];int count=0,from=low?h-h*2/3:0,to=low?h:h*2/3;
   for(int y=from;y<to;y++)for(int x=0;x<w;x++)light[count++]=Y(Color.FromArgb(all[y*w+x]));
   return High(light,count);
  }
 }
 // The wallpaper as Windows lays it on the screen, seen from left and top
 static void Lay(Graphics g,Image original,int left,int top,int w,int h,int sw,int sh,int mode,int monX,int monY,int vx,int vy,int vw,int vh,int bg){
   g.Clear(Color.FromArgb(255,(bg>>16)&255,(bg>>8)&255,bg&255));
   g.InterpolationMode=InterpolationMode.HighQualityBicubic;
   int iw=original.Width,ih=original.Height;
   int areaW=mode==5?vw:sw, areaH=mode==5?vh:sh;
   double originX=mode==5?vx-monX:0,originY=mode==5?vy-monY:0;
   double x=originX-left,y=originY-top,ww=iw,hh=ih;
   if(mode==1){
    // Windows' tile grid is anchored at the primary desktop origin (0,0).
    int tx=((monX+left)%iw+iw)%iw,ty=((monY+top)%ih+ih)%ih;
    using(var tile=new TextureBrush(original,WrapMode.Tile)){tile.TranslateTransform(-tx,-ty);g.FillRectangle(tile,0,0,w,h);}
   }else{
    if(mode==2){ww=areaW;hh=areaH;}
    else if(mode==3||mode==4||mode==5){
     double scale=mode==3?Math.Min((double)areaW/iw,(double)areaH/ih):Math.Max((double)areaW/iw,(double)areaH/ih);
     ww=iw*scale;hh=ih*scale;
    }
    x+=(areaW-ww)/2.0;y+=(areaH-hh)/2.0;
    using(var attrs=new ImageAttributes()){
     attrs.SetWrapMode(WrapMode.TileFlipXY);
     g.DrawImage(original,Rectangle.Round(new RectangleF((float)x,(float)y,(float)ww,(float)hh)),0,0,iw,ih,GraphicsUnit.Pixel,attrs);
    }
   }
 }
// A darker edge and brighter light along the rim of the bar's glass
 public static bool Rim=false;
 // The wallpaper as the whole screen shows it, at half size, for the strip a panel bends at its edge
 public static void Whole(string path,string picture,int sw,int sh,int mode,int monX,int monY,int vx,int vy,int vw,int vh,int bg){
  if(vw<=0)vw=sw;if(vh<=0)vh=sh;
  using(var original=Image.FromFile(path))
  using(var half=new Bitmap(Math.Max(1,sw/2),Math.Max(1,sh/2),PixelFormat.Format32bppArgb)){
   using(var g=Graphics.FromImage(half)){g.ScaleTransform(half.Width/(float)sw,half.Height/(float)sh);Lay(g,original,0,0,sw,sh,sw,sh,mode,monX,monY,vx,vy,vw,vh,bg);}
   // Of a JPEG only the part that is asked for is unpacked, so a panel does not need memory for all of it
   using(var how=new EncoderParameters(1)){how.Param[0]=new EncoderParameter(System.Drawing.Imaging.Encoder.Quality,95L);half.Save(picture,Array.Find(ImageCodecInfo.GetImageEncoders(),delegate(ImageCodecInfo one){return one.FormatID==ImageFormat.Jpeg.Guid;}),how);}
  }
 }
 public static string Render(string path,string texture,int sw,int sh,int bx,int by,int w,int h,double dpr,bool rounded,int mode,int monX,int monY,int vx,int vy,int vw,int vh,int bg){
 if(vw<=0)vw=sw;if(vh<=0)vh=sh;
 int pad=(int)Math.Ceiling(32*dpr), left=bx-pad, top=by-pad;
 // Render only the strip sampled by the lens, rather than a full 4K/8K monitor bitmap.
 using(var original=Image.FromFile(path)){
 if(rounded){try{Tone=Known(original);}catch{Tone="";}try{Behind=Room(original,sw,sh,by>sh/2,mode,monX,monY,vx,vy,vw,vh,bg);}catch{Behind=-1;}}
 using(var wallpaper=new Bitmap(w+2*pad,h+2*pad,PixelFormat.Format32bppArgb))
 using(var glass=new Bitmap(w,h,PixelFormat.Format32bppArgb)){
  using(var g=Graphics.FromImage(wallpaper)){
   Lay(g,original,left,top,wallpaper.Width,wallpaper.Height,sw,sh,mode,monX,monY,vx,vy,vw,vh,bg);
  }
  minX=Math.Max(0,-left);minY=Math.Max(0,-top);maxX=Math.Min(wallpaper.Width-1.001,sw-1-left);maxY=Math.Min(wallpaper.Height-1.001,sh-1-top);
  if(minX>maxX || minY>maxY)throw new ArgumentException("No monitor intersection");
  int x0=pad,y0=pad;src=Read(wallpaper);srcW=wallpaper.Width;var made=new int[w*h];
  if(rounded){
   int step=Math.Max(1,(int)(4*dpr));var light=new double[(w/step+1)*(h/step+1)];int many=0;
   for(int y=step/2;y<h;y+=step)for(int x=step/2;x<w;x+=step)light[many++]=Y(P((int)C(x0+x,minX,maxX),(int)C(y0+y,minY,maxY)));
   Under=High(light,many);
  }
  double r=rounded?h/2.0:0,bevel=13*dpr,maxShift=0,totalLum=0;int count=0;
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   double px=x+.5,py=y+.5,dist=D(px,py,w,h,r),inside=-dist,aa=1-S(-.45,.65,dist);
   if(aa<.002){made[y*w+x]=0x00FFFFFF;continue;}
   double gx=(D(px+.25,py,w,h,r)-D(px-.25,py,w,h,r))*2,gy=(D(px,py+.25,w,h,r)-D(px,py-.25,w,h,r))*2;
   double len=Math.Sqrt(gx*gx+gy*gy);if(len>.001){gx/=len;gy/=len;}else{gx=gy=0;}
   double theta=(1-S(0,bevel,inside))*1.17,slope=C(1-inside/bevel,0,1),shift=slope*slope*22*dpr;
   maxShift=Math.Max(maxShift,Math.Abs(shift));
   // Blue is bent more than red, so an edge behind the glass comes apart into colours
   var rgb=new double[3];for(int k=0;k<3;k++){double bent=shift*(.85+.15*k);rgb[k]=Soft(16-8*k,x0+x-gx*bent,y0+y-gy*bent,1.4*dpr);}
   double[] e=Sample(wallpaper,x0+x+gx*4,y0+y+gy*4);
   double lum=(.2126*rgb[0]+.7152*rgb[1]+.0722*rgb[2])/255,dim=rounded?.10+.21*S(.34,.85,Under):.10+.43*S(.34,.85,lum);
   double fresnel=.025+.20*Math.Pow(1-Math.Cos(theta),3);
   double facing=C(-.40*gx-.92*gy,0,1),opposite=C(.40*gx+.92*gy,0,1),rim=Math.Exp(-Math.Pow((inside-.65)/.85,2));
   double spec=.29*rim*Math.Pow(facing,2.1)+.12*rim*Math.Pow(opposite,3.2),inner=.045*Math.Exp(-Math.Pow((inside-2.2)/1.8,2))*facing;
   // All of the glass is darkened alike, or what bends in it would grow pale. Docked, the text lies on the glass itself, which is darker for that. Otherwise capsules carry the text.
   double[] tint={11,20,32};
   double shade=0;
   if(Rim){
    // The same numbers as the canvas over live content in the layout and as shaders/rim.frag for the panels
    double u=inside/dpr;shade=.30*Math.Exp(-Math.Pow((u-.3)/.9,2));
    double ridge=Math.Exp(-Math.Pow((u-1.35)/.8,2));
    spec=.46*ridge*Math.Pow(facing,2.1)+.24*ridge*Math.Pow(opposite,3.2);inner=.055*Math.Exp(-Math.Pow((u-2.8)/1.9,2))*facing;
   }
   for(int k=0;k<3;k++){rgb[k]=rgb[k]*(1-fresnel)+e[k]*fresnel;rgb[k]=rgb[k]*(1-dim)+tint[k]*dim;rgb[k]=rgb[k]*(1-shade)*(1-spec-inner)+255*(spec+inner);}
   totalLum+=lum;count++;
   made[y*w+x]=(Color.FromArgb((int)Math.Round(aa*255),(int)C(Math.Round(rgb[0]),0,255),(int)C(Math.Round(rgb[1]),0,255),(int)C(Math.Round(rgb[2]),0,255))).ToArgb();
  }
  var o=glass.LockBits(new Rectangle(0,0,w,h),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb);try{System.Runtime.InteropServices.Marshal.Copy(made,0,o.Scan0,made.Length);}finally{glass.UnlockBits(o);}
  glass.Save(texture,ImageFormat.Png);
  return texture;
 }
 }
 }
}
'@
if (-not ('LiquidWallpaperLens' -as [type])) {
    if ($PSVersionTable.PSVersion.Major -lt 6) {
        Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing -ErrorAction Stop
    } else {
        Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing.Common,System.Drawing.Primitives,System.Runtime,System.Private.Windows.GdiPlus,System.Private.Windows.Core -ErrorAction Stop
    }
}
$ix=[Math]::Max(1,[int][Math]::Round(8*$Dpr))
$iy=[Math]::Max(1,[int][Math]::Round(2*$Dpr))
if($BarWidth -le (2*$ix) -or $BarHeight -le (2*$iy)){throw 'Bar too small'}
[LiquidWallpaperLens]::Rim=$Edge -eq 1
$files=@('glass.png','compact.png')
$pending=@()
try{
 for($i=0;$i -lt 2;$i++){
  $tmp=Join-Path $CacheDir ($pendingPrefix+[guid]::NewGuid().ToString('N')+'.pending.png')
  $pending+=$tmp
  $ox=0;$oy=0;if($i -eq 0){$ox=$ix;$oy=$iy}
  [void][LiquidWallpaperLens]::Render($Source,$tmp,$ScreenWidth,$ScreenHeight,($BarX+$ox),($BarY+$oy),($BarWidth-2*$ox),($BarHeight-2*$oy),$Dpr,($i -eq 0),$Mode,$ScreenX,$ScreenY,$VirtualX,$VirtualY,$VirtualWidth,$VirtualHeight,$BackgroundRgb)
 }
 if($Strip -eq 1){
  $tmp=Join-Path $CacheDir ($pendingPrefix+[guid]::NewGuid().ToString('N')+'.pending.png')
  $pending+=$tmp
  [LiquidWallpaperLens]::Whole($Source,$tmp,$ScreenWidth,$ScreenHeight,$Mode,$ScreenX,$ScreenY,$VirtualX,$VirtualY,$VirtualWidth,$VirtualHeight,$BackgroundRgb)
  $files+='screen.jpg'
 }
 for($i=0;$i -lt $files.Count;$i++){
  $dest=Join-Path $CacheDir $files[$i]
  if([IO.File]::Exists($dest)){[IO.File]::Replace($pending[$i],$dest,[System.Management.Automation.Language.NullString]::Value)}else{[IO.File]::Move($pending[$i],$dest)}
 }
 [IO.File]::WriteAllText((Join-Path $CacheDir 'tone.txt'),[String]::Format([Globalization.CultureInfo]::InvariantCulture,'{0}|{1:0.###}|{2:0.###}',[LiquidWallpaperLens]::Tone,[LiquidWallpaperLens]::Behind,[LiquidWallpaperLens]::Under))
}finally{foreach($tmp in $pending){try{[IO.File]::Delete($tmp)}catch{}}}
