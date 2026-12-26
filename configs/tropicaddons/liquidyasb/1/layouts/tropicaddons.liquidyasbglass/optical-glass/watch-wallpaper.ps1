param(
 [Parameter(Mandatory=$true)][string]$CacheFile,[Parameter(Mandatory=$true)][int]$MonitorX,
 [Parameter(Mandatory=$true)][int]$MonitorY,[int]$Generation=0,
 [Parameter(Mandatory=$true)][int]$LogicalWidth,[Parameter(Mandatory=$true)][int]$LogicalHeight,
 [Parameter(Mandatory=$true)][int]$BarWidth,[Parameter(Mandatory=$true)][int]$BarHeight,
 [int]$BarX=0,[int]$BarY=0,[int]$MaxChecks=0
)
$ErrorActionPreference='Stop'
if($LogicalWidth -le 0 -or $LogicalHeight -le 0 -or $BarWidth -le 0 -or $BarHeight -le 0){throw 'Invalid screen geometry'}
if(-not [IO.Path]::IsPathRooted($CacheFile) -or [IO.Path]::GetFileName($CacheFile) -ne 'glass.png'){throw 'Cache must be a DataFolder file path'}
$cacheDir=[IO.Path]::GetDirectoryName($CacheFile)
$renderer=Join-Path $PSScriptRoot 'refresh-glass.ps1'
Add-Type -AssemblyName System.Windows.Forms
$native=@'
using System;
using System.Drawing;
using System.Windows.Forms;
using System.Runtime.InteropServices;
[StructLayout(LayoutKind.Sequential)] public struct PrismRect {public int Left,Top,Right,Bottom;}
[ComImport,Guid("B92B56A9-8B55-4E14-9A89-0199BBB6F93B"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IPrismWallpaper{
 void SetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string id,[MarshalAs(UnmanagedType.LPWStr)] string path);
 void GetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string id,[MarshalAs(UnmanagedType.LPWStr)] out string path);
 void GetMonitorDevicePathAt(uint i,[MarshalAs(UnmanagedType.LPWStr)] out string id);
 void GetMonitorDevicePathCount(out uint count);
 [PreserveSig] int GetMonitorRECT([MarshalAs(UnmanagedType.LPWStr)] string id,out PrismRect rect);
 void SetBackgroundColor(uint color);void GetBackgroundColor(out uint color);
 void SetPosition(int position);void GetPosition(out int position);
}
public class PrismDisplay{
 public string Path; public int Mode,Color,X,Y,W,H,VX,VY,VW,VH; public bool Motion;
 [DllImport("user32.dll")]static extern IntPtr SetThreadDpiAwarenessContext(IntPtr ctx);
 [DllImport("user32.dll")]static extern bool SystemParametersInfo(uint action,uint param,out int value,uint flags);
 public static bool Matches(Rectangle bounds,int x,int y){
  return bounds.X==x && bounds.Y==y;
 }
 public static PrismDisplay Read(int x,int y){
  IntPtr previous=SetThreadDpiAwarenessContext(new IntPtr(-4));
  if(previous==IntPtr.Zero)return null;
  object instance=null;
  try {
   // Query afresh on each poll. A console watcher has no display-change message loop.
   var screen=Screen.FromPoint(new Point(x,y));
   if(!Matches(screen.Bounds,x,y))return null;
   instance=Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("C2CF3110-460E-4FC1-B9D0-8A1C0C9CC4BD")));
   var api=(IPrismWallpaper)instance;uint count; api.GetMonitorDevicePathCount(out count);
   Rectangle desktop=Rectangle.Empty;string target=null;
   for(uint i=0;i<count;i++){
    string id; PrismRect r;api.GetMonitorDevicePathAt(i,out id);
    if(api.GetMonitorRECT(id,out r)!=0 || r.Right<=r.Left || r.Bottom<=r.Top) continue;
    Rectangle a=Rectangle.FromLTRB(r.Left,r.Top,r.Right,r.Bottom);desktop=desktop.IsEmpty?a:Rectangle.Union(desktop,a);
    if(Matches(a,x,y)){
     if(target!=null || !a.Equals(screen.Bounds))return null;
     target=id;
    }
   }
   if(target==null)return null;
   string path;int mode,motion;uint bgr;api.GetWallpaper(target,out path);api.GetPosition(out mode);api.GetBackgroundColor(out bgr);
   if(String.IsNullOrEmpty(path))return null;
   return new PrismDisplay{Path=path,Mode=mode,Color=(int)(((bgr&255)<<16)|(bgr&65280)|((bgr>>16)&255)),
      X=screen.Bounds.X,Y=screen.Bounds.Y,W=screen.Bounds.Width,H=screen.Bounds.Height,VX=desktop.Left,VY=desktop.Top,VW=desktop.Width,VH=desktop.Height,
      Motion=!SystemParametersInfo(0x1042,0,out motion,0)||motion!=0};
  }finally{if(instance!=null)Marshal.ReleaseComObject(instance);if(previous!=IntPtr.Zero)SetThreadDpiAwarenessContext(previous);}
 }
}
'@
Add-Type -TypeDefinition $native -ReferencedAssemblies System.Drawing,System.Windows.Forms
function Send-Event([hashtable]$Values){
  $Values.generation=$Generation
 [Console]::WriteLine(($Values | ConvertTo-Json -Compress))
 [Console]::Out.Flush()
}
$last=$null;$state='';$checks=0
while($MaxChecks -le 0 -or $checks -lt $MaxChecks){
 $checks++
 try{
  $m=[PrismDisplay]::Read($MonitorX,$MonitorY)
  if($null -eq $m -or -not [IO.File]::Exists($m.Path)){throw 'Wallpaper unavailable'}
  $file=[IO.FileInfo]::new($m.Path)
  $key=@($file.FullName,$file.LastWriteTimeUtc.Ticks,$file.Length,$m.Mode,$m.Color,$m.X,$m.Y,$m.W,$m.H,$m.VX,$m.VY,$m.VW,$m.VH,$m.Motion) -join '|'
  if($key -ne $last){
   $sx=$m.W/[double]$LogicalWidth; $sy=$m.H/[double]$LogicalHeight
   if([Math]::Abs($sx-$sy) -gt 0.035){throw 'Uncertain DPI mapping'}
   & $renderer -Source $file.FullName -CacheDir $cacheDir -ScreenWidth $m.W -ScreenHeight $m.H -BarWidth ([Math]::Round($BarWidth*$sx)) -BarHeight ([Math]::Round($BarHeight*$sy)) -BarX ([Math]::Round($BarX*$sx)) -BarY ([Math]::Round($BarY*$sy)) -Dpr $sx -Mode $m.Mode -ScreenX $m.X -ScreenY $m.Y -VirtualX $m.VX -VirtualY $m.VY -VirtualWidth $m.VW -VirtualHeight $m.VH -BackgroundRgb $m.Color
   $last=$key;$state='ready'
   Send-Event @{status=$state;glass=([Uri]::new($CacheFile)).AbsoluteUri;compact=([Uri]::new((Join-Path $cacheDir 'compact.png'))).AbsoluteUri;motion=$m.Motion}
  }
 }catch{
  if($state -ne 'unavailable'){Send-Event @{status='unavailable'}}
  $last=$null;$state='unavailable'
 }
 if($MaxChecks -le 0 -or $checks -lt $MaxChecks){Start-Sleep -Seconds 5}
}
