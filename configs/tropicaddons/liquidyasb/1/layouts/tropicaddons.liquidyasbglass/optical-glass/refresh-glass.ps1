param(
 [Parameter(Mandatory=$true)][string]$Source,
 [Parameter(Mandatory=$true)][string]$CacheDir,
 [Parameter(Mandatory=$true)][int]$ScreenWidth,[Parameter(Mandatory=$true)][int]$ScreenHeight,
 [Parameter(Mandatory=$true)][int]$BarWidth,[Parameter(Mandatory=$true)][int]$BarHeight,
 [int]$BarX=0,[int]$BarY=0,[double]$Dpr=1,[ValidateRange(0,5)][int]$Mode=4,
 [int]$ScreenX=0,[int]$ScreenY=0,[int]$VirtualX=0,[int]$VirtualY=0,
 [int]$VirtualWidth=0,[int]$VirtualHeight=0,[int]$BackgroundRgb=0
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
function Test-PrismCleanupDirectory([IO.DirectoryInfo]$Directory) {
    try {
        for($d=$Directory;$null -ne $d;$d=$d.Parent) {
            if(($d.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){return $false}
        }
        return $true
    } catch {return $false}
}
function Remove-PrismAbandonedPending([string]$Directory) {
    $dir=[IO.DirectoryInfo]::new($Directory)
    if(-not (Test-PrismCleanupDirectory $dir)){return}
    try {
        foreach($file in $dir.EnumerateFiles('prism-render-*.pending.png',[IO.SearchOption]::TopDirectoryOnly)) {
            # Leave unowned legacy GUID-only names and all unrelated files alone.
            if($file.Name -notmatch '^prism-render-([1-9][0-9]{0,9})-([1-9][0-9]{0,18})-([0-9a-f]{32})\.pending\.png$'){continue}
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
                if((($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -eq 0) -and (Test-PrismCleanupDirectory $dir)){ $file.Delete() }
            } catch {
                # A locked file, permissions or an interrupted cleanup must not block optics.
            }
        }
    } catch {
        # Inaccessible enumeration is also non-fatal. Rendering has its own error path.
    }
}
Remove-PrismAbandonedPending $CacheDir
$owner=[Diagnostics.Process]::GetCurrentProcess()
try {$pendingPrefix='prism-render-{0}-{1}-' -f $owner.Id,$owner.StartTime.ToUniversalTime().Ticks}
finally {$owner.Dispose()}
Add-Type -AssemblyName System.Drawing
$code=@'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Drawing.Drawing2D;
public static class PrismWallpaperLens {
 static double C(double a,double l,double h){return Math.Max(l,Math.Min(h,a));}
 static double S(double a,double b,double x){double t=C((x-a)/(b-a),0,1);return t*t*(3-2*t);}
 static double D(double x,double y,double w,double h,double r){double qx=Math.Abs(x-w/2)-(w/2-r),qy=Math.Abs(y-h/2)-(h/2-r);return Math.Sqrt(Math.Max(qx,0)*Math.Max(qx,0)+Math.Max(qy,0)*Math.Max(qy,0))+Math.Min(Math.Max(qx,qy),0)-r;}
 [ThreadStatic] static double minX,minY,maxX,maxY;
 static double[] Sample(Bitmap b,double x,double y){
   x=C(x,minX,maxX);y=C(y,minY,maxY);int ix=(int)x,iy=(int)y; double fx=x-ix,fy=y-iy;
   Color a=b.GetPixel(ix,iy),c=b.GetPixel(ix+1,iy),d=b.GetPixel(ix,iy+1),e=b.GetPixel(ix+1,iy+1);
   return new double[]{(a.R*(1-fx)+c.R*fx)*(1-fy)+(d.R*(1-fx)+e.R*fx)*fy,(a.G*(1-fx)+c.G*fx)*(1-fy)+(d.G*(1-fx)+e.G*fx)*fy,(a.B*(1-fx)+c.B*fx)*(1-fy)+(d.B*(1-fx)+e.B*fx)*fy};
 }
 static double[] Blur(Bitmap b,double x,double y,double p){
    double[] s=Sample(b,x,y);for(int k=0;k<3;k++)s[k]*=4;
    foreach(double[] off in new[]{new[]{p,0.0},new[]{-p,0.0},new[]{0.0,p},new[]{0.0,-p}}){double[] v=Sample(b,x+off[0],y+off[1]);for(int k=0;k<3;k++)s[k]+=v[k];}
    for(int k=0;k<3;k++)s[k]/=8;return s;
 }
 public static string Render(string path,string texture,int sw,int sh,int bx,int by,int w,int h,double dpr,bool rounded,int mode,int monX,int monY,int vx,int vy,int vw,int vh,int bg){
 if(vw<=0)vw=sw;if(vh<=0)vh=sh;
 int pad=(int)Math.Ceiling(32*dpr), left=bx-pad, top=by-pad;
 // Render only the strip sampled by the lens, rather than a full 4K/8K monitor bitmap.
 using(var original=Image.FromFile(path))
 using(var wallpaper=new Bitmap(w+2*pad,h+2*pad,PixelFormat.Format32bppArgb))
 using(var glass=new Bitmap(w,h,PixelFormat.Format32bppArgb)){
  using(var g=Graphics.FromImage(wallpaper)){
   g.Clear(Color.FromArgb(255,(bg>>16)&255,(bg>>8)&255,bg&255));
   g.InterpolationMode=InterpolationMode.HighQualityBicubic;
   int iw=original.Width,ih=original.Height;
   int areaW=mode==5?vw:sw, areaH=mode==5?vh:sh;
   double originX=mode==5?vx-monX:0,originY=mode==5?vy-monY:0;
   double x=originX-left,y=originY-top,ww=iw,hh=ih;
   if(mode==1){
    // Windows' tile grid is anchored at the primary desktop origin (0,0).
    int tx=((monX+left)%iw+iw)%iw,ty=((monY+top)%ih+ih)%ih;
    using(var tile=new TextureBrush(original,WrapMode.Tile)){tile.TranslateTransform(-tx,-ty);g.FillRectangle(tile,0,0,wallpaper.Width,wallpaper.Height);}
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
  minX=Math.Max(0,-left);minY=Math.Max(0,-top);maxX=Math.Min(wallpaper.Width-1.001,sw-1-left);maxY=Math.Min(wallpaper.Height-1.001,sh-1-top);
  if(minX>maxX || minY>maxY)throw new ArgumentException("No monitor intersection");
  int x0=pad,y0=pad;
  double r=rounded?h/2.0:0,bevel=8.5*dpr,ior=1.45,maxShift=0,totalLum=0;int count=0;
  for(int y=0;y<h;y++)for(int x=0;x<w;x++){
   double px=x+.5,py=y+.5,dist=D(px,py,w,h,r),inside=-dist,aa=1-S(-.45,.65,dist);
   if(aa<.002){glass.SetPixel(x,y,Color.Transparent);continue;}
   double gx=(D(px+.25,py,w,h,r)-D(px-.25,py,w,h,r))*2,gy=(D(px,py+.25,w,h,r)-D(px,py-.25,w,h,r))*2;
   double len=Math.Sqrt(gx*gx+gy*gy);if(len>.001){gx/=len;gy/=len;}else{gx=gy=0;}
   double theta=(1-S(0,bevel,inside))*1.17,refracted=Math.Asin(Math.Sin(theta)/ior),shift=Math.Tan(theta-refracted)*15*dpr;
   maxShift=Math.Max(maxShift,Math.Abs(shift));
   double[] rgb=Blur(wallpaper,x0+x-gx*shift,y0+y-gy*shift,(1.4+S(2*dpr,bevel,inside))*dpr);
   double[] e=Sample(wallpaper,x0+x+gx*4,y0+y+gy*4);
   double lum=(.2126*rgb[0]+.7152*rgb[1]+.0722*rgb[2])/255,dim=.10+.43*S(.34,.85,lum);
   double fresnel=.025+.20*Math.Pow(1-Math.Cos(theta),3);
   double facing=C(-.40*gx-.92*gy,0,1),opposite=C(.40*gx+.92*gy,0,1),rim=Math.Exp(-Math.Pow((inside-.65)/.85,2));
   double spec=.29*rim*Math.Pow(facing,2.1)+.12*rim*Math.Pow(opposite,3.2),inner=.045*Math.Exp(-Math.Pow((inside-2.2)/1.8,2))*facing;
   double[] tint={15,17,23};
   for(int k=0;k<3;k++){rgb[k]=rgb[k]*(1-fresnel)+e[k]*fresnel;rgb[k]=rgb[k]*(1-dim)+tint[k]*dim;rgb[k]=rgb[k]*(1-spec-inner)+255*(spec+inner);}
   totalLum+=lum;count++;
   glass.SetPixel(x,y,Color.FromArgb((int)Math.Round(aa*255),(int)C(Math.Round(rgb[0]),0,255),(int)C(Math.Round(rgb[1]),0,255),(int)C(Math.Round(rgb[2]),0,255)));
  }
  glass.Save(texture,ImageFormat.Png);
  return texture;
 }
 }
}
'@
if (-not ('PrismWallpaperLens' -as [type])) {
    if ($PSVersionTable.PSVersion.Major -lt 6) {
        Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing -ErrorAction Stop
    } else {
        Add-Type -TypeDefinition $code -ReferencedAssemblies System.Drawing.Common,System.Drawing.Primitives,System.Runtime,System.Private.Windows.GdiPlus,System.Private.Windows.Core -ErrorAction Stop
    }
}
$ix=[Math]::Max(1,[int][Math]::Round(8*$Dpr))
$iy=[Math]::Max(1,[int][Math]::Round(2*$Dpr))
if($BarWidth -le (2*$ix) -or $BarHeight -le (2*$iy)){throw 'Bar too small'}
$files=@('glass.png','compact.png')
$pending=@()
try{
 for($i=0;$i -lt 2;$i++){
  $tmp=Join-Path $CacheDir ($pendingPrefix+[guid]::NewGuid().ToString('N')+'.pending.png')
  $pending+=$tmp
  $ox=0;$oy=0;if($i -eq 0){$ox=$ix;$oy=$iy}
  [void][PrismWallpaperLens]::Render($Source,$tmp,$ScreenWidth,$ScreenHeight,($BarX+$ox),($BarY+$oy),($BarWidth-2*$ox),($BarHeight-2*$oy),$Dpr,($i -eq 0),$Mode,$ScreenX,$ScreenY,$VirtualX,$VirtualY,$VirtualWidth,$VirtualHeight,$BackgroundRgb)
 }
 for($i=0;$i -lt 2;$i++){
  $dest=Join-Path $CacheDir $files[$i]
  if([IO.File]::Exists($dest)){[IO.File]::Replace($pending[$i],$dest,[System.Management.Automation.Language.NullString]::Value)}else{[IO.File]::Move($pending[$i],$dest)}
 }
}finally{foreach($tmp in $pending){try{[IO.File]::Delete($tmp)}catch{}}}
