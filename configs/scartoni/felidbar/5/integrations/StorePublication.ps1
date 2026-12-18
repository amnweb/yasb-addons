# Freeze the exact file being revised, then claim its name without allowing a competing write or rename.
function Publish-StoreRevision([string]$Stage, [string]$Destination, [string]$Backup, [string]$Expected) {
    if (-not ('YasbStorePublication' -as [type])) {
        Add-Type @'
using System;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using Microsoft.Win32.SafeHandles;

public static class YasbStorePublication {
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern SafeFileHandle CreateFile(string path, uint access, uint share, IntPtr security,
        uint creation, uint flags, IntPtr template);

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    static extern bool SetFileInformationByHandle(SafeFileHandle handle, int infoClass, IntPtr data, uint size);

    static void Rename(SafeFileHandle handle, string destination) {
        byte[] name = Encoding.Unicode.GetBytes(destination);
        int lengthOffset = 2 * IntPtr.Size;
        int nameOffset = lengthOffset + sizeof(int);
        byte[] data = new byte[nameOffset + name.Length + sizeof(char)];
        Buffer.BlockCopy(BitConverter.GetBytes(name.Length), 0, data, lengthOffset, sizeof(int));
        Buffer.BlockCopy(name, 0, data, nameOffset, name.Length);
        GCHandle pinned = GCHandle.Alloc(data, GCHandleType.Pinned);
        try {
            if (!SetFileInformationByHandle(handle, 3, pinned.AddrOfPinnedObject(), (uint)data.Length))
                throw new Win32Exception(Marshal.GetLastWin32Error());
        } finally { pinned.Free(); }
    }

    public static bool Publish(string stage, string destination, string backup, string expected) {
        // FILE_SHARE_READ alone denies new writes and deletes, including replacement by an editor.
        using (SafeFileHandle handle = CreateFile(destination, 0x80010000, 1, IntPtr.Zero, 3, 0, IntPtr.Zero)) {
            if (handle.IsInvalid)
                throw new Win32Exception(Marshal.GetLastWin32Error());
            using (var stream = new FileStream(handle, FileAccess.Read))
            using (var sha = SHA256.Create()) {
                string revision = Convert.ToBase64String(sha.ComputeHash(stream));
                if (!String.Equals(revision, expected, StringComparison.Ordinal))
                    return false;

                Rename(handle, backup);
                try { File.Move(stage, destination); }
                catch {
                    // Restore only into a vacant name. A competing publication remains authoritative.
                    try { Rename(handle, destination); } catch (Win32Exception) { }
                    throw;
                }
                return true;
            }
        }
    }
}
'@
    }
    [YasbStorePublication]::Publish($Stage, $Destination, $Backup, $Expected)
}

function Remove-RedundantStoreStage([string]$Folder, [string]$Pattern, [string]$NamePattern, [byte[]]$Committed) {
    $retained = 0
    try {
        $oldest = [DateTime]::UtcNow.AddDays(-7)
        $sha = [Security.Cryptography.SHA256]::Create()
        try {
            $expected = [Convert]::ToBase64String($sha.ComputeHash($Committed))
            foreach ($path in [IO.Directory]::EnumerateFiles($Folder, $Pattern)) {
                if ([IO.Path]::GetFileName($path) -cnotmatch $NamePattern -or
                    [IO.File]::GetLastWriteTimeUtc($path) -gt $oldest -or
                    ([IO.File]::GetAttributes($path) -band [IO.FileAttributes]::ReparsePoint)) { continue }
                try {
                    $stream = [IO.File]::Open($path, 'Open', 'Read', 'Delete')
                    try {
                        if ([Convert]::ToBase64String($sha.ComputeHash($stream)) -ceq $expected) {
                            [IO.File]::Delete($path)
                        } else {
                            $retained++
                        }
                    } finally { $stream.Dispose() }
                } catch [IO.IOException] { $retained++ }
            }
        } finally { $sha.Dispose() }
    } catch { }
    $retained
}
