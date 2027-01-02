param(
 [Parameter(Mandatory=$true)][string]$CacheFile,[Parameter(Mandatory=$true)][int]$MonitorX,
 [Parameter(Mandatory=$true)][int]$MonitorY,[int]$Generation=0,
 [Parameter(Mandatory=$true)][int]$LogicalWidth,[Parameter(Mandatory=$true)][int]$LogicalHeight,
 [Parameter(Mandatory=$true)][int]$BarWidth,[Parameter(Mandatory=$true)][int]$BarHeight,
 [int]$BarX=0,[int]$BarY=0,[int]$MaxChecks=0,[int]$Edge=0,[int]$Strip=0
)
$ErrorActionPreference='Stop'
if($LogicalWidth -le 0 -or $LogicalHeight -le 0 -or $BarWidth -le 0 -or $BarHeight -le 0){throw 'Invalid screen geometry'}
if(-not [IO.Path]::IsPathRooted($CacheFile) -or [IO.Path]::GetFileName($CacheFile) -ne 'glass.png'){throw 'Cache must be a DataFolder file path'}
$cacheDir=[IO.Path]::GetDirectoryName($CacheFile)
$renderer=Join-Path $PSScriptRoot 'refresh-glass.ps1'
$native=@'
using System;
using System.Drawing;
using System.Runtime.InteropServices;
[StructLayout(LayoutKind.Sequential)] public struct LiquidRect {public int Left,Top,Right,Bottom;}
[ComImport,Guid("B92B56A9-8B55-4E14-9A89-0199BBB6F93B"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface ILiquidWallpaper{
 void SetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string id,[MarshalAs(UnmanagedType.LPWStr)] string path);
 void GetWallpaper([MarshalAs(UnmanagedType.LPWStr)] string id,[MarshalAs(UnmanagedType.LPWStr)] out string path);
 void GetMonitorDevicePathAt(uint i,[MarshalAs(UnmanagedType.LPWStr)] out string id);
 void GetMonitorDevicePathCount(out uint count);
 [PreserveSig] int GetMonitorRECT([MarshalAs(UnmanagedType.LPWStr)] string id,out LiquidRect rect);
 void SetBackgroundColor(uint color);void GetBackgroundColor(out uint color);
 void SetPosition(int position);void GetPosition(out int position);
}
// Asks Windows' list of devices whether there is an adapter, also when it is turned off
public static class LiquidBluetooth{
 [DllImport("cfgmgr32.dll",CharSet=CharSet.Unicode)]static extern int CM_Get_Device_Interface_List_SizeW(out int length,ref Guid kind,string id,int flags);
 public static bool Here(){
  foreach(string one in new[]{"92383b0e-f90e-4ac9-8d44-8c2d0d0ebda2","0850302a-b344-4fda-9be9-90576b8d46f0"}){
   var kind=new Guid(one);int length;if(CM_Get_Device_Interface_List_SizeW(out length,ref kind,null,0)!=0||length>1)return true;
  }
  return false;
 }
}
// Whether the PC has Wi-Fi, and whether it is on: -1 without an adapter, 0 off, 1 on. YASB knows it only while it lists the
// networks, and a scan can have Windows ask for the location. This asks for the radio alone: no network, no name.
public static class LiquidWifi{
 [DllImport("wlanapi.dll")]static extern int WlanOpenHandle(int version,IntPtr reserved,out int negotiated,out IntPtr client);
 [DllImport("wlanapi.dll")]static extern int WlanCloseHandle(IntPtr client,IntPtr reserved);
 [DllImport("wlanapi.dll")]static extern int WlanEnumInterfaces(IntPtr client,IntPtr reserved,out IntPtr list);
 [DllImport("wlanapi.dll")]static extern int WlanQueryInterface(IntPtr client,ref Guid one,int code,IntPtr reserved,out int size,out IntPtr data,IntPtr type);
 [DllImport("wlanapi.dll")]static extern void WlanFreeMemory(IntPtr memory);
 static IntPtr client;
 public static int State(){
  int version;if(client==IntPtr.Zero&&WlanOpenHandle(2,IntPtr.Zero,out version,out client)!=0){client=IntPtr.Zero;return -1;}
  IntPtr list;if(WlanEnumInterfaces(client,IntPtr.Zero,out list)!=0){WlanCloseHandle(client,IntPtr.Zero);client=IntPtr.Zero;return -1;}
  try{
   int state=-1;
   // Two numbers, then 532 bytes each: the ID, a name of 256 letters and a state
   for(int i=0,count=Marshal.ReadInt32(list);i<count;i++){
    var id=(Guid)Marshal.PtrToStructure(new IntPtr(list.ToInt64()+8+532*i),typeof(Guid));int size;IntPtr data;
    if(WlanQueryInterface(client,ref id,4,IntPtr.Zero,out size,out data,IntPtr.Zero)!=0)continue;
    try{state=Math.Max(state,On(data,size)?1:0);}finally{WlanFreeMemory(data);}
   }
   return state;
  }finally{WlanFreeMemory(list);}
 }
 // A number, then three for each radio: which one, the switch in Windows and the one on the PC. 1 is on.
 public static bool On(IntPtr data,int size){
  for(int i=0,count=Marshal.ReadInt32(data);i<count&&16+12*i<=size;i++)if(Marshal.ReadInt32(data,8+12*i)==1&&Marshal.ReadInt32(data,12+12*i)==1)return true;
  return false;
 }
}
public static class LiquidOwner{
 [DllImport("ntdll.dll")]static extern int NtQueryInformationProcess(IntPtr process,int kind,IntPtr[] info,int size,out int used);
 // Six pointer-sized fields: the last is the ID of the process that started this one
 public static int Id(){
  var info=new IntPtr[6];int used;
  using(var self=System.Diagnostics.Process.GetCurrentProcess())
   return NtQueryInformationProcess(self.Handle,0,info,info.Length*IntPtr.Size,out used)==0?info[5].ToInt32():0;
 }
}
// Which windows lie under the bar. YASB tells a layout no window's place, so it is asked of Windows here.
// Only places are read: no title, no content.
public static class LiquidCover{
 delegate bool Visit(IntPtr window,IntPtr data);
 [DllImport("user32.dll")]static extern bool EnumWindows(Visit visit,IntPtr data);
 [DllImport("user32.dll")]static extern bool IsWindowVisible(IntPtr window);
 [DllImport("user32.dll")]static extern bool GetWindowRect(IntPtr window,out LiquidRect rect);
 [DllImport("user32.dll")]static extern bool IsIconic(IntPtr window);
 [DllImport("user32.dll")]static extern int GetWindowLong(IntPtr window,int index);
 [DllImport("user32.dll")]static extern uint GetWindowThreadProcessId(IntPtr window,out int process);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)]static extern int GetClassName(IntPtr window,System.Text.StringBuilder name,int size);
 [DllImport("user32.dll")]static extern bool GetLayeredWindowAttributes(IntPtr window,out uint key,out byte alpha,out uint flags);
 [DllImport("user32.dll")]static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
 [DllImport("dwmapi.dll")]static extern int DwmGetWindowAttribute(IntPtr window,int attribute,out LiquidRect value,int size);
 [DllImport("dwmapi.dll")]static extern int DwmGetWindowAttribute(IntPtr window,int attribute,out int value,int size);
 [DllImport("user32.dll")]static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")]static extern bool IsZoomed(IntPtr window);
 [DllImport("user32.dll")]static extern IntPtr MonitorFromWindow(IntPtr window,uint otherwise);
 struct ScreenPoint{public int X,Y;}
 [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)]struct ScreenInfo{public int Size;public LiquidRect Monitor,Work;public uint Flags;[MarshalAs(UnmanagedType.ByValTStr,SizeConst=32)]public string Device;}
 [DllImport("user32.dll")]static extern IntPtr MonitorFromPoint(ScreenPoint point,uint otherwise);
 [DllImport("user32.dll",EntryPoint="GetMonitorInfoW",CharSet=CharSet.Unicode)]static extern bool GetMonitorInfo(IntPtr monitor,ref ScreenInfo info);
 [StructLayout(LayoutKind.Explicit,Size=220)]struct DisplayMode{[FieldOffset(68)]public short Size;[FieldOffset(172)]public int Width;[FieldOffset(176)]public int Height;}
 [DllImport("user32.dll",EntryPoint="EnumDisplaySettingsW",CharSet=CharSet.Unicode)]static extern bool EnumDisplaySettings(string device,int number,ref DisplayMode mode);
 [DllImport("shell32.dll")]static extern int SHQueryUserNotificationState(out int state);
 static string sent="";static string seen="";static int pause=0;
 // Something fills the screen, and it is a game
 public static bool Full,Game;
 // Also tell where each window on this screen is, for the strip along a panel's edge
 public static bool All;static string windows="";static string seenWindows="";static string sentWindows="";
 static IntPtr asked=IntPtr.Zero;static bool answer;static readonly System.Collections.Generic.HashSet<string> games=new System.Collections.Generic.HashSet<string>(StringComparer.OrdinalIgnoreCase);
 static bool DisplayModeOf(string device,int number,out int w,out int h){
  var mode=new DisplayMode{Size=220};bool found=EnumDisplaySettings(device,number,ref mode);w=mode.Width;h=mode.Height;return found;
 }
 // Windows keeps a list of the games that were played here. Only the name of the program is compared with it: nothing
 // of the game itself is opened, read or changed, so there is nothing an anti-cheat could take offence at.
 static bool IsGame(IntPtr w,string kind){
  if(w==asked)return answer;
  asked=w;answer=false;
  if(kind=="UnrealWindow"||kind=="UnityWndClass"||kind=="SDL_app"||kind=="Valve001")return answer=true;
  try{
   games.Clear();
   using(var all=Microsoft.Win32.Registry.CurrentUser.OpenSubKey(@"System\GameConfigStore\Children"))if(all!=null)foreach(string id in all.GetSubKeyNames())using(var one=all.OpenSubKey(id)){
    var path=one==null?null:one.GetValue("MatchedExeFullPath") as string;if(!String.IsNullOrEmpty(path))games.Add(System.IO.Path.GetFileNameWithoutExtension(path));
   }
   foreach(string other in new[]{"chrome","msedge","firefox","brave","opera","vivaldi","vlc","mpc-hc64","PotPlayerMini64"})games.Remove(other);
   int process;GetWindowThreadProcessId(w,out process);
   // From the list of all processes, without a handle to this one
   using(var owner=System.Diagnostics.Process.GetProcessById(process))answer=games.Contains(owner.ProcessName);
  }catch{}
  return answer;
 }
 // A tool that darkens the screen to take a picture of a part of it. The bar belongs on that picture.
 static IntPtr looked=IntPtr.Zero;static bool takes;
 static bool TakesPictures(IntPtr w){
  if(w==looked)return takes;
  looked=w;takes=false;
  try{
   int process;GetWindowThreadProcessId(w,out process);
   using(var owner=System.Diagnostics.Process.GetProcessById(process))takes=Array.IndexOf(new[]{"snippingtool","screenclippinghost","sharex","lightshot","greenshot","flameshot","picpick","screensketch"},owner.ProcessName.ToLowerInvariant())>=0;
  }catch{}
  return takes;
 }
 static string Kind(IntPtr w){var name=new System.Text.StringBuilder(64);GetClassName(w,name,64);return name.ToString();}
 // The desktop, the taskbar and what Windows lays over everything for a moment
 static bool OfWindows(string c){
  return c=="Progman"||c=="WorkerW"||c=="Shell_TrayWnd"||c=="Shell_SecondaryTrayWnd"||c=="XamlExplorerHostIslandWindow"||c=="ForegroundStaging"||c=="MultitaskingViewFrame"||c=="TaskSwitcherWnd"||c=="Windows.UI.Core.CoreWindow";
 }
 // Whether a window fills its screen: 0 no, 1 yes, 2 a game does. An ordinary window has a caption or a frame to size it
 // by, also where it is as large as the screen. One that leaves a part of the screen free does not fill it, a game's
 // neither: what is beside it can be seen and used, and so can the bar.
 static int Fills(IntPtr w,IntPtr screen,ScreenInfo info,int self,bool infront){
  if(w==IntPtr.Zero||!IsWindowVisible(w)||IsIconic(w)||MonitorFromWindow(w,0)!=screen)return 0;
  int process;GetWindowThreadProcessId(w,out process);if(process==self)return 0;
  string c=Kind(w);if(OfWindows(c)||(GetWindowLong(w,-20)&0xA0)!=0||TakesPictures(w))return 0;
  LiquidRect r;if(!GetWindowRect(w,out r))return 0;
  var a=Rectangle.FromLTRB(r.Left,r.Top,r.Right,r.Bottom);var m=Rectangle.FromLTRB(info.Monitor.Left,info.Monitor.Top,info.Monitor.Right,info.Monitor.Bottom);
  int style=GetWindowLong(w,-16),state;bool framed=(style&0xC00000)==0xC00000||(style&0x40000)!=0,covers=a.Contains(m);
  // One that has the display to itself. Windows says so whatever its style is
  if(infront&&covers&&!IsZoomed(w)&&SHQueryUserNotificationState(out state)==0&&state==3)return 2;
  // The frame of Windows' own apps stays framed in full screen
  if(framed&&!(covers&&!IsZoomed(w)&&(c=="ApplicationFrameWindow"||((style&0xC00000)!=0xC00000&&IsGame(w,c)))))return 0;
  if(!covers)return 0;
  if(IsGame(w,c))return 2;
  // Only a game changes the display's resolution for as long as it runs
  int w1,h1,w2,h2;
  return DisplayModeOf(info.Device,-1,out w1,out h1)&&DisplayModeOf(info.Device,-2,out w2,out h2)&&(w1!=w2||h1!=h2)?2:1;
 }
 // The window in front decides, as it does for the taskbar. While that is on another screen, or is one of Windows', the
 // one that lies over the bar does.
 static IntPtr Filled(int self,int x,int y,IntPtr above){
  var screen=MonitorFromPoint(new ScreenPoint{X=x+1,Y=y+1},2);var info=new ScreenInfo{Size=104};int fills=0;IntPtr by=IntPtr.Zero;
  if(GetMonitorInfo(screen,ref info)){
   by=GetForegroundWindow();int process=0;if(by!=IntPtr.Zero)GetWindowThreadProcessId(by,out process);
   if(by==IntPtr.Zero||process==self||MonitorFromWindow(by,0)!=screen||OfWindows(Kind(by))){by=above;fills=Fills(above,screen,info,self,false);}
   else fills=Fills(by,screen,info,self,true);
  }
  Full=fills>0;Game=fills==2;return Full?by:IntPtr.Zero;
 }
 // The windows' places now, in the monitor's pixels: the front one, how far all of them reach along the bar,
 // and the parts of the bar they cover, from left to right
 // Whether a light window is seen where the bar's panels open, in the nearer two thirds of the screen, and under the bar.
 // What is in a window is never looked at: Windows knows which ones asked for a dark frame, and the others count as light.
 static bool near,page;
 static bool Light(IntPtr w){int dark;return DwmGetWindowAttribute(w,20,out dark,4)!=0||dark==0;}
 static string Look(int self,Rectangle bar,Rectangle monitor,out IntPtr above){
  near=page=false;bool full=false;int deep=monitor.Height*2/3;var room=new Rectangle(monitor.X,bar.Y+bar.Height/2<monitor.Y+monitor.Height/2?monitor.Y:monitor.Bottom-deep,monitor.Width,deep);
  IntPtr front=IntPtr.Zero;Rectangle f=Rectangle.Empty;var spans=new System.Collections.Generic.List<int[]>();
  var wins=new System.Collections.Generic.List<string>();bool hidden=false;
  EnumWindows(delegate(IntPtr w,IntPtr data){
   if(!IsWindowVisible(w)||IsIconic(w))return true;
   LiquidRect r;
   // Without the invisible border that a window can be resized by
   if(DwmGetWindowAttribute(w,9,out r,16)!=0)return true;
   var a=Rectangle.FromLTRB(r.Left,r.Top,r.Right,r.Bottom);var under=Rectangle.Intersect(a,bar);
   bool below=under.Width>=4&&under.Height>=4;
   var part=Rectangle.Intersect(a,room);bool behind=!near&&!full&&part.Width>=40&&part.Height>=40;
   var seenOn=Rectangle.Intersect(a,monitor);bool listed=All&&seenOn.Width>=40&&seenOn.Height>=40&&wins.Count<64;
   if(!below&&!behind&&!listed)return true;
   int style=GetWindowLong(w,-20),cloaked,process;
   // Tool windows, and overlays that let clicks through
   if((style&0xA0)!=0)return true;
   if(DwmGetWindowAttribute(w,14,out cloaked,4)==0&&cloaked!=0)return true;
   GetWindowThreadProcessId(w,out process);if(process==self)return true;
   uint key,flags;byte alpha;
   if((style&0x80000)!=0&&GetLayeredWindowAttributes(w,out key,out alpha,out flags)&&(flags&2)!=0&&alpha==0)return true;
   var name=new System.Text.StringBuilder(64);GetClassName(w,name,64);string c=name.ToString();
   if(c=="Progman"||c=="WorkerW"||c=="Shell_TrayWnd"||c=="Shell_SecondaryTrayWnd")return true;
   if(listed)wins.Add("["+(seenOn.Left-monitor.X)+","+(seenOn.Top-monitor.Y)+","+(seenOn.Right-monitor.X)+","+(seenOn.Bottom-monitor.Y)+"]");
   // What lies under a window that covers the bar whole counts for the panels alone
   if(hidden||(!below&&!behind))return true;
   bool light=Light(w);if(behind){near=light;full=part.Width>=room.Width*.95&&part.Height>=room.Height*.85;}
   if(!below)return true;
   if(light)page=true;
   if(front==IntPtr.Zero){front=w;f=a;}
   spans.Add(new int[]{under.Left-monitor.X,under.Right-monitor.X});
   // Nothing is seen behind a window that covers the bar whole
   if(a.Contains(bar))hidden=true;
   return All||!hidden;
  },IntPtr.Zero);
  windows=All?",\"wins\":["+String.Join(",",wins.ToArray())+"]":"";
  above=front;if(front==IntPtr.Zero)return "";
  // Windows' picture of it begins at the invisible border
  spans.Sort(delegate(int[] a,int[] b){return a[0].CompareTo(b[0]);});
  int x0=spans[0][0],x1=spans[0][1];var parts=new System.Text.StringBuilder();
  // Windows that touch or overlap cover one part together
  foreach(var span in spans){if(span[0]>x1){parts.Append("["+x0+","+x1+"],");x0=span[0];x1=span[1];}else x1=Math.Max(x1,span[1]);}
  parts.Append("["+x0+","+x1+"]");
  LiquidRect whole;if(!GetWindowRect(front,out whole)){whole.Left=f.X;whole.Top=f.Y;}
  return String.Format("\"left\":{0},\"right\":{1},\"hwnd\":{2},\"x\":{3},\"y\":{4},\"w\":{5},\"h\":{6},\"pictureX\":{7},\"pictureY\":{8},\"spans\":[{9}]",
   spans[0][0],x1,front.ToInt64(),f.X-monitor.X,f.Y-monitor.Y,f.Width,f.Height,whole.Left-monitor.X,whole.Top-monitor.Y,parts);
 }
 // Waits up to ms for something to tell. A window being dragged is told once, then again when it rests.
 public static string Next(System.Diagnostics.Process owner,int ms,int generation,int bx,int by,int bw,int bh,int mx,int my,int mw,int mh){
  var clock=System.Diagnostics.Stopwatch.StartNew();
  var monitor=new Rectangle(mx,my,mw,mh);var bar=new Rectangle(mx+bx,my+by,bw,bh);
  int self=0;try{if(owner!=null)self=owner.Id;}catch{}
  do{
   if(owner==null)System.Threading.Thread.Sleep(pause);else if(owner.WaitForExit(pause))return "exit";
   string now,filled;IntPtr previous=SetThreadDpiAwarenessContext(new IntPtr(-4));
   try{IntPtr above;now=Look(self,bar,monitor,out above);var filler=Filled(self,mx,my,above);filled=Full?",\"full\":true,\"game\":"+(Game?"true":"false")+",\"by\":"+filler.ToInt64():",\"full\":false";}finally{if(previous!=IntPtr.Zero)SetThreadDpiAwarenessContext(previous);}
   bool same=now==seen;seen=now;
   string tell=now==""?"\"under\":false":same||sent==""?"\"under\":true,\"moving\":false,"+now:"\"under\":true,\"moving\":true,"+now;
   filled=",\"near\":"+(near?"true":"false")+",\"page\":"+(page?"true":"false")+filled;tell+=filled;
   bool moving=now!=""&&!same&&sent!="";
   pause=moving?100:200;
   // While it moves only the first step is worth telling
   bool still=moving&&sent.StartsWith("\"under\":true,\"moving\":true")&&sent.EndsWith(filled);
   // Windows elsewhere are told of once they rest
   bool rested=windows==seenWindows;seenWindows=windows;
   if(tell!=sent&&!still||rested&&windows!=sentWindows){sent=tell;sentWindows=windows;return "{\"status\":\"windows\",\"generation\":"+generation+","+tell+windows+"}";}
  }while(clock.ElapsedMilliseconds<ms);
  return "";
 }
}
// The screen's place, for the first look: where the bar lies is known before its wallpaper is
public static class LiquidScreen{
 struct At{public int X,Y;}
 struct Info{public int Size;public LiquidRect Monitor,Work;public uint Flags;}
 [DllImport("user32.dll")]static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
 [DllImport("user32.dll")]static extern IntPtr MonitorFromPoint(At point,uint otherwise);
 [DllImport("user32.dll",EntryPoint="GetMonitorInfoW")]static extern bool GetMonitorInfo(IntPtr monitor,ref Info info);
 public static int[] Read(int x,int y){
  IntPtr previous=SetThreadDpiAwarenessContext(new IntPtr(-4));
  try{var info=new Info{Size=40};if(!GetMonitorInfo(MonitorFromPoint(new At{X=x,Y=y},2),ref info))return null;var m=info.Monitor;return new[]{m.Left,m.Top,m.Right-m.Left,m.Bottom-m.Top};}
  finally{if(previous!=IntPtr.Zero)SetThreadDpiAwarenessContext(previous);}
 }
}
public class LiquidDisplay{
 public string Path; public int Mode,Color,X,Y,W,H,VX,VY,VW,VH; public bool Motion;
 [DllImport("user32.dll")]static extern IntPtr SetThreadDpiAwarenessContext(IntPtr ctx);
 [DllImport("user32.dll")]static extern bool SystemParametersInfo(uint action,uint param,out int value,uint flags);
 struct LiquidPoint {public int X,Y;}
 struct MonitorInfo {public int Size;public LiquidRect Monitor,Work;public uint Flags;}
 [DllImport("user32.dll")]static extern IntPtr MonitorFromPoint(LiquidPoint point,uint otherwise);
 [DllImport("user32.dll",EntryPoint="GetMonitorInfoW")]static extern bool GetMonitorInfo(IntPtr monitor,ref MonitorInfo info);
 public static bool Matches(Rectangle bounds,int x,int y){
  return bounds.X==x && bounds.Y==y;
 }
 public static LiquidDisplay Read(int x,int y){
  IntPtr previous=SetThreadDpiAwarenessContext(new IntPtr(-4));
  if(previous==IntPtr.Zero)return null;
  object instance=null;
  try {
   // The nearest monitor counts only if it begins exactly there
   var info=new MonitorInfo{Size=40};
   if(!GetMonitorInfo(MonitorFromPoint(new LiquidPoint{X=x,Y=y},2),ref info))return null;
   var bounds=Rectangle.FromLTRB(info.Monitor.Left,info.Monitor.Top,info.Monitor.Right,info.Monitor.Bottom);
   if(!Matches(bounds,x,y))return null;
   instance=Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("C2CF3110-460E-4FC1-B9D0-8A1C0C9CC4BD")));
   var api=(ILiquidWallpaper)instance;uint count; api.GetMonitorDevicePathCount(out count);
   Rectangle desktop=Rectangle.Empty;string target=null;
   for(uint i=0;i<count;i++){
    string id; LiquidRect r;api.GetMonitorDevicePathAt(i,out id);
    if(api.GetMonitorRECT(id,out r)!=0 || r.Right<=r.Left || r.Bottom<=r.Top) continue;
    Rectangle a=Rectangle.FromLTRB(r.Left,r.Top,r.Right,r.Bottom);desktop=desktop.IsEmpty?a:Rectangle.Union(desktop,a);
    if(Matches(a,x,y)){
     if(target!=null || !a.Equals(bounds))return null;
     target=id;
    }
   }
   if(target==null)return null;
   string path;int mode,motion;uint bgr;api.GetWallpaper(target,out path);api.GetPosition(out mode);api.GetBackgroundColor(out bgr);
   if(String.IsNullOrEmpty(path))return null;
   return new LiquidDisplay{Path=path,Mode=mode,Color=(int)(((bgr&255)<<16)|(bgr&65280)|((bgr>>16)&255)),
      X=bounds.X,Y=bounds.Y,W=bounds.Width,H=bounds.Height,VX=desktop.Left,VY=desktop.Top,VW=desktop.Width,VH=desktop.Height,
      Motion=!SystemParametersInfo(0x1042,0,out motion,0)||motion!=0};
  }finally{if(instance!=null)Marshal.ReleaseComObject(instance);if(previous!=IntPtr.Zero)SetThreadDpiAwarenessContext(previous);}
 }
}
'@
Add-Type -TypeDefinition $native -ReferencedAssemblies System.Drawing
$media=@'
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using Windows.Foundation;
using Windows.Media.Control;
using Windows.Storage.Streams;
using Manager=Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager;
using Session=Windows.Media.Control.GlobalSystemMediaTransportControlsSession;
// What plays now, straight from Windows: YASB can tell it several seconds late. The bar takes the player that
// YASB has selected and drops the rest. Nothing is stored, and it goes nowhere but to the bar.
public static class LiquidMedia{
 class Seen{public IAsyncInfo Open;public string Title,Artist;public bool Fresh=true;public DateTime Read=DateTime.MinValue,Again=DateTime.MaxValue;}
 static readonly AutoResetEvent changed=new AutoResetEvent(false);
 static readonly Dictionary<string,Seen> seen=new Dictionary<string,Seen>();
 // A film or a video fills the screen: nothing of it can be seen, so nothing is asked
 public static volatile bool Rest;
 static volatile bool regroup,refresh;static string head;
 public static void Start(int generation){
  head="{\"status\":\"media\",\"generation\":"+generation.ToString(CultureInfo.InvariantCulture)+",\"id\":";
  var thread=new Thread(delegate(){while(true){
   try{Watch();}
   // Each question to a service that hangs holds a thread, here and there, until it answers. So no second one is
   // asked while the first is open.
   catch(Unanswered e){while(e.Work.Status==AsyncStatus.Started)Thread.Sleep(2000);Thread.Sleep(5000);}
   catch{Thread.Sleep(5000);}
  }});thread.IsBackground=true;thread.Start();
 }
 class Unanswered:Exception{public IAsyncInfo Work;}
 // Lets go of it now, not when the garbage collector comes by
 static void Free(object one){if(one!=null&&Marshal.IsComObject(one))Marshal.ReleaseComObject(one);}
 static List<Session> Sessions(Manager manager){
  var all=new List<Session>();var view=manager.GetSessions();
  try{for(int i=0;i<view.Count;i++)all.Add(view[i]);}finally{Free(view);}
  return all;
 }
 // Plain ASCII, so that no console code page can harm a title
 static string Q(string s){
  if(s==null)return "null";var b=new StringBuilder("\"",s.Length+2);
  foreach(char c in s){if(c=='"'||c=='\\')b.Append('\\').Append(c);else if(c<32||c>126)b.Append("\\u").Append(((int)c).ToString("x4"));else b.Append(c);}
  return b.Append('"').ToString();
 }
 static string N(double x){return Double.IsNaN(x)||Double.IsInfinity(x)?"0":x.ToString("0.###",CultureInfo.InvariantCulture);}
 static void Send(string id,string rest){Console.Out.Write(head+Q(id)+rest+"}\r\n");Console.Out.Flush();}
 static T Result<T>(IAsyncOperation<T> work){
  var clock=System.Diagnostics.Stopwatch.StartNew();
  while(work.Status==AsyncStatus.Started){if(clock.ElapsedMilliseconds>2000)throw new Unanswered{Work=work};Thread.Sleep(8);}
  try{return work.GetResults();}finally{work.Close();Free(work);}
 }
 static void OnSessions(Manager m,SessionsChangedEventArgs e){regroup=true;changed.Set();}
 static void OnPlayback(Session s,PlaybackInfoChangedEventArgs e){changed.Set();}
 static void OnTimeline(Session s,TimelinePropertiesChangedEventArgs e){changed.Set();}
 static void OnMedia(Session s,MediaPropertiesChangedEventArgs e){refresh=true;changed.Set();}
 // Two players under one name cannot be told apart, so neither is told
 static List<Session> Alone(Manager manager){
  var all=Sessions(manager);var count=new Dictionary<string,int>();
  foreach(var s in all){int n;count.TryGetValue(s.SourceAppUserModelId,out n);count[s.SourceAppUserModelId]=n+1;}
  return all.FindAll(delegate(Session s){if(count[s.SourceAppUserModelId]==1)return true;Free(s);return false;});
 }
 static void Watch(){
  regroup=false;refresh=true;var manager=Result(Manager.RequestAsync());manager.SessionsChanged+=OnSessions;
  var heard=Sessions(manager);
  foreach(var s in heard){s.PlaybackInfoChanged+=OnPlayback;s.TimelinePropertiesChanged+=OnTimeline;s.MediaPropertiesChanged+=OnMedia;}
  try{
   var since=DateTime.UtcNow;var heardAt=DateTime.MinValue;
   while(!regroup&&(DateTime.UtcNow-since).TotalMinutes<30){
    if(Rest){do Thread.Sleep(300);while(Rest);refresh=true;}
    // Always the same manager: Windows brings all news to each one that was ever asked for, also after it was let go
    // of, so with a new one each round a player that sends much news filled several processor cores.
    var now=Alone(manager);bool playing=false,again=false;
    if(refresh){refresh=false;foreach(var one in seen.Values)one.Fresh=true;}
    foreach(var s in now){try{Tell(s,ref playing,ref again);}catch(Unanswered){}finally{Free(s);}}
    int reason=WaitHandle.WaitAny(new WaitHandle[]{changed},again?350:playing?1200:now.Count>0?2000:10000);
    // Several events come together. The first is told at once, more of them at most four times a second.
    if(reason==0){Thread.Sleep((int)Math.Max(40,Math.Min(250,250-(DateTime.UtcNow-heardAt).TotalMilliseconds)));heardAt=DateTime.UtcNow;}
   }
  }finally{
   manager.SessionsChanged-=OnSessions;
   foreach(var s in heard)try{s.PlaybackInfoChanged-=OnPlayback;s.TimelinePropertiesChanged-=OnTimeline;s.MediaPropertiesChanged-=OnMedia;Free(s);}catch{}
   Free(manager);
  }
 }
 static void Tell(Session s,ref bool anyPlaying,ref bool again){
  string id=s.SourceAppUserModelId;Seen one;if(!seen.TryGetValue(id,out one)){if(seen.Count>40)seen.Clear();seen[id]=one=new Seen();}
  var playback=s.GetPlaybackInfo();bool playing=playback.PlaybackStatus==GlobalSystemMediaTransportControlsSessionPlaybackStatus.Playing;double rate=playback.PlaybackRate??1.0;Free(playback);anyPlaying|=playing;
  var now=DateTime.UtcNow;bool told=one.Fresh;one.Fresh=false;IRandomAccessStreamReference picture=null;
  // Windows can tell of a change before the new title is there, so it is read once more afterwards
  // A player that has not answered the last question yet is not asked another
  if(one.Open!=null&&one.Open.Status!=AsyncStatus.Started)one.Open=null;
  if(one.Open==null&&(told||now>=one.Again||(now-one.Read).TotalMilliseconds>=950)){
   one.Again=told?now.AddMilliseconds(330):DateTime.MaxValue;
   GlobalSystemMediaTransportControlsSessionMediaProperties props;
   try{props=Result(s.TryGetMediaPropertiesAsync());}catch(Unanswered e){one.Open=e.Work;one.Again=DateTime.MaxValue;throw;}
   one.Read=now;
   if(props.Title!=one.Title||props.Artist!=one.Artist){one.Title=props.Title;one.Artist=props.Artist;picture=props.Thumbnail;}
   Free(props);
  }
  again|=one.Again!=DateTime.MaxValue;
  var time=s.GetTimelineProperties();double duration=time.EndTime.TotalSeconds,position=time.Position.TotalSeconds,passed=(DateTimeOffset.UtcNow-time.LastUpdatedTime).TotalSeconds;Free(time);
  if(playing&&passed>0&&passed<86400)position+=passed*rate;if(duration>0)position=Math.Max(0,Math.Min(duration,position));
  string name=",\"title\":"+Q(one.Title)+",\"artist\":"+Q(one.Artist);
  Send(id,",\"playing\":"+(playing?"true":"false")+name+",\"position\":"+N(position)+",\"duration\":"+N(duration)+",\"rate\":"+N(rate));
  if(picture!=null)try{Cover(picture,id,name);}catch{}finally{Free(picture);}
 }
 static void Cover(IRandomAccessStreamReference source,string id,string name){
  using(var stream=Result(source.OpenReadAsync()))using(var reader=new DataReader(stream)){
   if(stream.Size==0||stream.Size>700000)return;
   var bytes=new byte[Loaded(reader,(uint)stream.Size)];reader.ReadBytes(bytes);
   Send(id,name+",\"cover\":\"data:"+(bytes.Length>1&&bytes[0]==137?"image/png":"image/jpeg")+";base64,"+Convert.ToBase64String(bytes)+"\"");
  }
 }
 static uint Loaded(DataReader reader,uint size){return Result((IAsyncOperation<uint>)reader.LoadAsync(size));}
}
'@
# Without it the bar shows what YASB itself knows about the player
function Start-Media{
 try{
  $net=[Runtime.InteropServices.RuntimeEnvironment]::GetRuntimeDirectory();$options=[CodeDom.Compiler.CompilerParameters]::new()
  $options.GenerateInMemory=$true
  $files=@('Windows.Foundation','Windows.Media','Windows.Storage' | ForEach-Object {"$env:SystemRoot\System32\WinMetadata\$_.winmd"})
  $files+=@('System','System.Runtime','System.Runtime.InteropServices.WindowsRuntime' | ForEach-Object {Join-Path $net "$_.dll"})
  $options.CompilerOptions=($files | ForEach-Object {'/r:"'+$_+'"'}) -join ' '
  Add-Type -TypeDefinition $media -CompilerParameters $options
  [LiquidMedia]::Start($Generation)
 }catch{}
}
# The drawing takes much memory, so a process of its own does it and takes that memory along when it ends
function Invoke-Renderer([Collections.Specialized.OrderedDictionary]$Values){
 $line='-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "'+$renderer+'"'
 foreach($name in $Values.Keys){$line+=' -'+$name+' "'+[Convert]::ToString($Values[$name],[Globalization.CultureInfo]::InvariantCulture)+'"'}
 $start=[Diagnostics.ProcessStartInfo]::new("$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe",$line)
 $start.UseShellExecute=$false;$start.CreateNoWindow=$true
 $work=[Diagnostics.Process]::Start($start)
 try{if(-not $work.WaitForExit(60000)){$work.Kill();throw 'Drawing took too long'};if($work.ExitCode -ne 0){throw 'Drawing failed'}}finally{$work.Dispose()}
}
function Send-Event([hashtable]$Values){
  $Values.generation=$Generation
 [Console]::WriteLine(($Values | ConvertTo-Json -Compress))
 [Console]::Out.Flush()
}
# Told when one of them comes, goes or is switched
$devices=''
function Send-Devices{
 $bluetooth=$true;$wifi=-1
 try{$bluetooth=[LiquidBluetooth]::Here()}catch{}
 try{$wifi=[LiquidWifi]::State()}catch{}
 if($script:devices -eq "$bluetooth $wifi"){return}
 $script:devices="$bluetooth $wifi"
 Send-Event @{status='devices';bluetooth=$bluetooth;wifi=$wifi}
}
# YASB stops this script when it closes the bar. If YASB itself is ended or crashes nothing does,
# so wait on YASB rather than on the clock and leave as soon as it is gone.
$owner=$null
try{
 $ownerId=[LiquidOwner]::Id()
 if($ownerId -gt 0){
  $owner=[Diagnostics.Process]::GetProcessById($ownerId)
  # A newer process that was given the same ID is not the one that started this script
  if($owner.StartTime -gt [Diagnostics.Process]::GetCurrentProcess().StartTime){exit}
  [void]$owner.WaitForExit(0)
 }
}catch [ArgumentException]{exit}catch{$owner=$null}
# Looks at the windows for a while, or, when something fills the screen, for as long as it does
function Watch-Windows([int]$Time){
 $clock=[Diagnostics.Stopwatch]::StartNew()
 do{
  $news=[LiquidCover]::Next($owner,[Math]::Max(0,$Time-$clock.ElapsedMilliseconds),$Generation,$place[0],$place[1],$place[2],$place[3],$place[4],$place[5],$place[6],$place[7])
  if($news -eq 'exit'){exit}
  if($news){[Console]::WriteLine($news);[Console]::Out.Flush()}
  if($script:playing){[LiquidMedia]::Rest=[LiquidCover]::Full}
 }while($MaxChecks -le 0 -and [LiquidCover]::Full -or $clock.ElapsedMilliseconds -lt $Time)
}
$last=$null;$state='';$checks=0;$place=$null;$playing=$false
[LiquidCover]::All=$Strip -eq 1
# First of all whether a game has the screen: then the bar sleeps and ends this, and nothing was drawn for it
$at=[LiquidScreen]::Read($MonitorX,$MonitorY)
if($at){
 $sx=$at[2]/[double]$LogicalWidth;$sy=$at[3]/[double]$LogicalHeight
 $place=@([int][Math]::Round($BarX*$sx),[int][Math]::Round($BarY*$sy),[int][Math]::Round($BarWidth*$sx),[int][Math]::Round($BarHeight*$sy))+$at
 Watch-Windows 0
}
while($MaxChecks -le 0 -or $checks -lt $MaxChecks){
 $checks++
 Send-Devices
 try{
  $m=[LiquidDisplay]::Read($MonitorX,$MonitorY)
  if($null -eq $m -or -not [IO.File]::Exists($m.Path)){throw 'Wallpaper unavailable'}
  $file=[IO.FileInfo]::new($m.Path)
  $key=@($file.FullName,$file.LastWriteTimeUtc.Ticks,$file.Length,$m.Mode,$m.Color,$m.X,$m.Y,$m.W,$m.H,$m.VX,$m.VY,$m.VW,$m.VH,$m.Motion) -join '|'
  if($key -ne $last){
   $sx=$m.W/[double]$LogicalWidth; $sy=$m.H/[double]$LogicalHeight
   if([Math]::Abs($sx-$sy) -gt 0.035){throw 'Uncertain DPI mapping'}
   $draw=[ordered]@{Source=$file.FullName;CacheDir=$cacheDir;ScreenWidth=$m.W;ScreenHeight=$m.H;BarWidth=[Math]::Round($BarWidth*$sx);BarHeight=[Math]::Round($BarHeight*$sy);BarX=[Math]::Round($BarX*$sx);BarY=[Math]::Round($BarY*$sy);Dpr=$sx;Mode=$m.Mode;ScreenX=$m.X;ScreenY=$m.Y;VirtualX=$m.VX;VirtualY=$m.VY;VirtualWidth=$m.VW;VirtualHeight=$m.VH;BackgroundRgb=$m.Color;Edge=$Edge;Strip=$Strip}
   # The pictures of the last time serve as long as nothing they were made from has changed
   $made=(@($file.LastWriteTimeUtc.Ticks,$file.Length,[IO.File]::GetLastWriteTimeUtc($renderer).Ticks)+@($draw.Values | ForEach-Object {[Convert]::ToString($_,[Globalization.CultureInfo]::InvariantCulture)})) -join '|'
   $note=Join-Path $cacheDir 'made-from.txt'
   $toneFile=Join-Path $cacheDir 'tone.txt'
   if(-not ([IO.File]::Exists($note) -and [IO.File]::Exists($CacheFile) -and [IO.File]::Exists($toneFile) -and [IO.File]::Exists((Join-Path $cacheDir 'compact.png')) -and ($Strip -ne 1 -or [IO.File]::Exists((Join-Path $cacheDir 'screen.jpg'))) -and [IO.File]::ReadAllText($note) -eq $made)){
    if([IO.File]::Exists($note)){[IO.File]::Delete($note)}
    Invoke-Renderer $draw
    [IO.File]::WriteAllText($note,$made)
   }
   $last=$key;$state='ready'
   $place=@([int][Math]::Round($BarX*$sx),[int][Math]::Round($BarY*$sy),[int][Math]::Round($BarWidth*$sx),[int][Math]::Round($BarHeight*$sy),$m.X,$m.Y,$m.W,$m.H)
   $tone='';$light=-1.0;$barLight=-1.0
   try{$told=[IO.File]::ReadAllText($toneFile).Trim() -split '\|';$tone=$told[0];$light=[double]::Parse($told[1],[Globalization.CultureInfo]::InvariantCulture);$barLight=[double]::Parse($told[2],[Globalization.CultureInfo]::InvariantCulture)}catch{}
   Send-Event @{status=$state;made=$made.GetHashCode();tone=$tone;light=$light;barLight=$barLight;glass=([Uri]::new($CacheFile)).AbsoluteUri;compact=([Uri]::new((Join-Path $cacheDir 'compact.png'))).AbsoluteUri;motion=$m.Motion}
  }
 }catch{
  if($state -ne 'unavailable'){Send-Event @{status='unavailable'}}
  $last=$null;$state='unavailable'
 }
 if($checks -eq 1){Start-Media;$playing=$null -ne ('LiquidMedia' -as [type])}
 if($MaxChecks -le 0 -or $checks -lt $MaxChecks){
  if($null -eq $place){if($null -eq $owner){Start-Sleep -Seconds 5}elseif($owner.WaitForExit(5000)){exit}}
  else{Watch-Windows 5000}
 }
}
