// Windows Script Host: WMI registry events require HKEY_USERS, not HKEY_CURRENT_USER.
var shell = new ActiveXObject("WScript.Shell");
var whoami = shell.ExpandEnvironmentStrings("%SystemRoot%") + "\\System32\\whoami.exe";
var account = shell.Exec('"' + whoami + '" /user /fo csv /nh').StdOut.ReadAll();
var sid = account.match(/S-1-[0-9-]+/)[0];
var key = "Control Panel\\Desktop";
var wmi = GetObject("winmgmts:{impersonationLevel=impersonate}!\\\\.\\root\\default");
var events = wmi.ExecNotificationQuery("SELECT * FROM RegistryKeyChangeEvent WHERE Hive='HKEY_USERS'"
    + " AND KeyPath='" + sid + "\\\\" + key.replace(/\\/g, "\\\\") + "'");
var previous = null;
while (true) {
    var current = shell.RegRead("HKCU\\" + key + "\\WallPaper");
    if (current !== previous) {
        previous = current;
        // Keep the line protocol independent of the Windows console code page.
        WScript.StdOut.WriteLine("image:" + encodeURIComponent(current));
    }
    events.NextEvent();
}
