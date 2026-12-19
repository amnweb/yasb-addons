param([Parameter(Mandatory)][string]$Request)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
. (Join-Path $PSScriptRoot 'StorePublication.ps1')

Add-Type @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Text;
using Microsoft.Win32.SafeHandles;

public static class YasbStorePath {
    [StructLayout(LayoutKind.Sequential)]
    private struct Info {
        public uint attributes, c1, c2, a1, a2, w1, w2, volume, high, low, links, indexHigh, indexLow;
    }
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    private static extern SafeFileHandle CreateFile(string name, uint access, uint share, IntPtr sa,
        uint disposition, uint flags, IntPtr template);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    private static extern uint GetFinalPathNameByHandle(SafeFileHandle file, StringBuilder name, uint length, uint flags);
    [DllImport("kernel32.dll", SetLastError=true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool GetFileInformationByHandle(SafeFileHandle file, out Info info);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool GetVolumePathName(string path, StringBuilder volume, uint length);

    public static string Volume(string path) {
        var name = new StringBuilder(32768);
        return GetVolumePathName(path, name, (uint)name.Capacity) ? name.ToString() : System.IO.Path.GetPathRoot(path);
    }

    public static string Resolve(string path, bool checkLinks) {
        using (var handle = CreateFile(path, 0, 7, IntPtr.Zero, 3, 0x02000000, IntPtr.Zero)) {
            if (handle.IsInvalid)
                throw new Win32Exception(Marshal.GetLastWin32Error());
            Info info;
            if (!GetFileInformationByHandle(handle, out info))
                throw new Win32Exception(Marshal.GetLastWin32Error());
            if (checkLinks && info.links != 1)
                throw new InvalidOperationException("Multiple hard links");
            var name = new StringBuilder(32768);
            uint length = GetFinalPathNameByHandle(handle, name, (uint)name.Capacity, 0);
            if (length == 0 || length >= name.Capacity)
                throw new Win32Exception(Marshal.GetLastWin32Error());
            var value = name.ToString();
            if (value.StartsWith(@"\\?\UNC\", StringComparison.OrdinalIgnoreCase))
                return @"\\" + value.Substring(8);
            return value.StartsWith(@"\\?\") ? value.Substring(4) : value;
        }
    }
}
'@

$utf8 = [Text.UTF8Encoding]::new($false, $true)
$requestData = [IO.File]::ReadAllText($Request, $utf8) | ConvertFrom-Json
$status = 'io'
$result = @{}
$mutex = $null
$locked = $false
$stage = $null
$displaced = $null
$hasDisplaced = $false
$validatedRequest = $false
$sourceLock = $null

function Resolve-StorePath([string]$Path, [bool]$RejectHardLinks = $true) {
    $full = [IO.Path]::GetFullPath($Path)
    # Reject device names and alternate streams before passing paths to native APIs.
    if ($full -match '^\\\\[.?]\\' -or $full.Substring([IO.Path]::GetPathRoot($full).Length) -match ':' -or
        $full -match '(?i)(^|\\)(CON|PRN|AUX|NUL|COM[1-9¹²³]|LPT[1-9¹²³])(?:\.|\\|$)') { throw 'Invalid path' }
    try {
        $attrs = [IO.File]::GetAttributes($full)
    } catch {
        $e = $_.Exception.GetBaseException()
        if ($e -isnot [IO.FileNotFoundException] -and $e -isnot [IO.DirectoryNotFoundException]) { throw }
        $parent = [IO.Path]::GetDirectoryName($full)
        if (!$parent) { throw }
        return [IO.Path]::Combine((Resolve-StorePath $parent), [IO.Path]::GetFileName($full))
    }
    return [YasbStorePath]::Resolve($full, $RejectHardLinks -and -not ($attrs -band [IO.FileAttributes]::Directory))
}

function Hash-Bytes([byte[]]$Bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { [Convert]::ToBase64String($sha.ComputeHash($Bytes)) } finally { $sha.Dispose() }
}

function Read-Store([string]$Path) {
    try {
        $bytes = [IO.File]::ReadAllBytes($Path)
    } catch {
        $e = $_.Exception.GetBaseException()
        if ($e -is [IO.FileNotFoundException] -or $e -is [IO.DirectoryNotFoundException]) {
            return @{ revision = $null; text = ''; bytes = $null }
        }
        throw
    }
    $start = if ($bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191) { 3 } else { 0 }
    return @{ revision = (Hash-Bytes $bytes); text = $utf8.GetString($bytes, $start, $bytes.Length - $start); bytes = $bytes }
}

function Read-Result($Store) {
    return @{ revision = $Store.revision; text = $Store.text }
}

function Read-InitialView([string]$Path, [string]$LegacyPath) {
    try {
        if ((Resolve-StorePath $Path) -ne $Path) { return @{ status = 'unsafePath' } }
        $snapshot = Read-Store $Path
        if ($null -ne $snapshot.revision) {
            if ($snapshot.text.Trim() -cnotin 'list', 'blocks') { return @{ status = 'invalid' } }
            $looseConflict = $false
            if ($LegacyPath.StartsWith((Join-Path $dataRoot "$kind\"), [StringComparison]::OrdinalIgnoreCase)) {
                try { $looseConflict = (Read-Store $LegacyPath).revision -cne $snapshot.revision }
                catch { $looseConflict = $true }
            }
            return @{ status = 'ok'; text = $snapshot.text; looseConflict = $looseConflict }
        }
        if ($null -ne (Read-Store "$Path.migrated").revision) { return @{ status = 'conflict' } }
        $snapshot = Read-Store $LegacyPath
        if ($null -eq $snapshot.revision) { return @{ status = 'missing' } }
        return @{ status = 'legacy'; text = $snapshot.text; revision = $snapshot.revision }
    } catch { return @{ status = 'io' } }
}

function Select-LegacyStore([string]$Loose, [string]$Legacy) {
    try { [void][IO.File]::GetAttributes($Loose) }
    catch {
        $cause = $_.Exception.GetBaseException()
        if ($cause -is [IO.FileNotFoundException] -or $cause -is [IO.DirectoryNotFoundException]) { return $Legacy }
        throw
    }
    if ((Resolve-StorePath $Loose) -ne $Loose) { throw 'Redirected loose store' }
    $Loose
}

function Write-Stage([string]$Path, [byte[]]$Bytes, [string]$Revision) {
    $stream = [IO.File]::Open($Path, [IO.FileMode]::CreateNew)
    try { $stream.Write($Bytes, 0, $Bytes.Length); $stream.Flush($true) } finally { $stream.Dispose() }
    if ((Read-Store $Path).revision -cne $Revision) { throw 'Stage hash mismatch' }
}

try {
    $kind = [string]$requestData.kind
    if ($kind -notin 'notes', 'todo') { throw 'Invalid store' }
    $operation = [string]$requestData.operation
    if ($operation -notin 'read', 'write', 'read-view', 'adopt', 'adopt-view', 'view') { throw 'Invalid operation' }
    $preferences = Join-Path $env:LOCALAPPDATA 'YASB'
    $dataRoot = Join-Path (Resolve-StorePath $preferences) 'data'
    $requestPath = [IO.Path]::GetFullPath($Request)
    $recovery = [IO.Path]::GetDirectoryName($requestPath)
    $namespace = [IO.Path]::GetDirectoryName($recovery)
    if ($namespace -ne (Join-Path $dataRoot "scartoni.felidbar\$kind") -or $recovery -ne (Join-Path $namespace 'recovery') -or
        [IO.Path]::GetFileName($requestPath) -notmatch "^$kind-[a-z0-9]+-[a-z0-9]+-\d+\.json$" -or
        (Resolve-StorePath $requestPath) -ne $requestPath) {
        throw 'Invalid recovery request path'
    }
    $validatedRequest = $true
    $viewPath = Join-Path $namespace 'view.txt'
    $defaultPath = Join-Path $namespace "$kind.json"
    $view = $operation -in 'view', 'read-view', 'adopt-view'
    $adopt = $operation -in 'adopt', 'adopt-view'
    $read = $operation -in 'read', 'read-view'
    $inputPath = [IO.Path]::GetFullPath([string]$requestData.path)
    $managed = $view -or $inputPath -eq $defaultPath
    $reserved = @('notes-view.txt', 'todo-view.txt') | ForEach-Object { Join-Path $preferences $_ }
    foreach ($name in 'notes', 'todo') {
        $reserved += Join-Path $dataRoot "$name\view.txt"
        $reserved += Join-Path $dataRoot "scartoni.felidbar\$name\view.txt"
    }
    try {
        $path = Resolve-StorePath $inputPath
    } catch {
        if ($_.Exception.GetBaseException() -is [InvalidOperationException]) { $status = 'unsafePath' }
        throw
    }
    # Preferences must not be redirected, even through an existing junction or a file link.
    if (($view -and $inputPath -ne $viewPath) -or ($adopt -and !$managed) -or
        ($managed -and $path -ne $inputPath) -or
        (!$view -and ($reserved -contains $inputPath -or ($reserved | Where-Object { (Resolve-StorePath $_ $false) -eq $path })))) {
        $status = 'reserved'
        throw 'Reserved or redirected preference path'
    }

    $mutexKey = Hash-Bytes ($utf8.GetBytes($path.ToUpperInvariant()))
    $mutex = [Threading.Mutex]::new($false, ('Local\YASB-Store-' + $mutexKey.Replace('/', '_')))
    try { $locked = $mutex.WaitOne(10000) } catch [Threading.AbandonedMutexException] { $locked = $true }
    if (!$locked) { throw 'Store busy' }
    if ((Resolve-StorePath $inputPath) -ne $path) {
        $status = 'conflict'
        throw 'Path changed while acquiring the lock'
    }

    $parent = [IO.Path]::GetDirectoryName($path)
    $stageParent = if ([YasbStorePath]::Volume($parent) -eq [YasbStorePath]::Volume($recovery)) { $recovery } else { $parent }
    $cutover = Join-Path $stageParent ('.yasb-cutover-' + $mutexKey.Replace('/', '_').Replace('+', '-') + '.bak')
    if ($null -ne (Read-Store $cutover).revision) {
        $status = 'conflict'
        $result.backup = $cutover
        throw 'An interrupted publication needs review'
    }
    $current = Read-Store $path
    $receipt = "$path.migrated"
    $legacyPath = Join-Path $preferences $(if ($view) { "$kind-view.txt" } else { "amnweb.$kind.json" })
    $loosePath = Join-Path $dataRoot "$kind\$([IO.Path]::GetFileName($path))"
    if (($read -or $adopt) -and $null -ne $current.revision) {
        $result = Read-Result $current
        if ($managed) {
            try {
                $loose = Read-Store $loosePath
                $result.looseConflict = $null -ne $loose.revision -and $loose.revision -cne $current.revision
            } catch { $result.looseConflict = $true }
        }
        $status = if ($view -and $current.text.Trim() -cnotin 'list', 'blocks') { 'invalid' } else { 'ok' }
    } elseif ($read) {
        $status = 'missing'
        if ($managed) {
            if ($null -ne (Read-Store $receipt).revision) {
                $status = 'conflict'
            } else {
                $legacy = Read-Store (Select-LegacyStore $loosePath $legacyPath)
                if ($null -ne $legacy.revision) {
                    $result = Read-Result $legacy
                    $status = 'legacy'
                }
            }
        }
    } elseif ($adopt) {
        $status = 'conflict'
        if ($null -ne (Read-Store $receipt).revision) { throw 'The adopted file is missing' }
        $source = Select-LegacyStore $loosePath $legacyPath
        $sourceLock = [IO.File]::Open($source, 'Open', 'Read', 'Read')
        $legacy = Read-Store $source
        if (!$legacy.revision -or $legacy.revision -cne $requestData.sourceRevision -or
            ($view -and $legacy.text.Trim() -cnotin 'list', 'blocks')) {
            throw 'Legacy file changed after validation'
        }
        $stage = Join-Path $recovery ('.yasb-store-' + [Guid]::NewGuid().ToString('N') + '.tmp')
        Write-Stage $stage $legacy.bytes $legacy.revision
        if ((Resolve-StorePath $inputPath) -ne $path) { throw 'Path changed before adoption' }
        [IO.File]::Move($stage, $path)
        $stage = $null
        $current = Read-Store $path
        if ($current.revision -cne $legacy.revision) { throw 'Adoption hash mismatch' }
        $result = Read-Result $current
        $status = 'ok'
        # A receipt prevents an intentionally removed destination from silently reverting to the old file.
        try {
            $stage = Join-Path $recovery ('.yasb-store-' + [Guid]::NewGuid().ToString('N') + '.tmp')
            $bytes = $utf8.GetBytes($legacy.revision)
            Write-Stage $stage $bytes (Hash-Bytes $bytes)
            [IO.File]::Move($stage, $receipt)
            $stage = $null
        } catch { $result.receiptFailed = $true }
    } else {
        $expected = if ($view) { $current.revision } else { $requestData.revision }
        if ($view -and (($null -ne $current.revision -and $current.text.Trim() -cnotin 'list', 'blocks') -or
            $requestData.text -cnotin 'list', 'blocks')) {
            $status = 'reserved'
            throw 'Unexpected preference contents'
        }
        if ($expected -cne $current.revision) {
            $status = 'conflict'
            throw 'Store changed since it was read'
        }

        [void][IO.Directory]::CreateDirectory($parent)
        # An explicitly configured external volume needs a local stage for the final atomic rename.
        $id = [Guid]::NewGuid().ToString('N')
        $stage = [IO.Path]::Combine($stageParent, ".yasb-store-$id.tmp")
        $displaced = $cutover
        $bytes = $utf8.GetBytes([string]$requestData.text)
        $revision = Hash-Bytes $bytes
        Write-Stage $stage $bytes $revision
        if ((Resolve-StorePath $inputPath) -ne $path) {
            $status = 'conflict'
            throw 'Path changed before commit'
        }
        if ($null -eq $expected) {
            try { [IO.File]::Move($stage, $path) } catch {
                if ([IO.File]::Exists($path)) { $status = 'conflict' }
                throw
            }
        } else {
            if (!(Publish-StoreRevision $stage $path $displaced $expected)) {
                $status = 'conflict'
                throw 'Store changed before publication'
            }
            $hasDisplaced = $true
        }
        if ((Read-Store $path).revision -cne $revision) {
            $status = 'conflict'
            throw 'Store changed after commit'
        }
        $result.revision = $revision
        $status = 'ok'
        if ($stageParent -eq $recovery) {
            $result.orphaned = Remove-RedundantStoreStage $recovery '.yasb-store-*.tmp' '^\.yasb-store-[0-9a-f]{32}\.tmp$' $bytes
        }
    }
} catch {
    if ($status -eq 'io') {
        $cause = $_.Exception.GetBaseException()
        if ($cause -is [Text.DecoderFallbackException]) { $status = 'invalid' }
        elseif ($cause -is [UnauthorizedAccessException] -or $cause -is [IO.IOException] -or
            $cause -is [ComponentModel.Win32Exception]) { $status = 'inaccessible' }
        elseif ($operation -in 'write', 'view' -and $validatedRequest) { $status = 'publication-failed' }
    }
    if ($displaced -and ($hasDisplaced -or [IO.File]::Exists($displaced))) {
        if ([IO.File]::Exists($path)) { $status = 'conflict' }
        $result.backup = $displaced
        if ($stageParent -ne $recovery) {
            try {
                $backup = Join-Path $recovery ('.yasb-recovery-' + [guid]::NewGuid().ToString('N') + '.bak')
                $saved = Read-Store $displaced
                Write-Stage $backup $saved.bytes $saved.revision
                $result.backup = $backup
            } catch {
                # Keep the original backup if the recovery copy cannot be verified.
            }
        }
    }
} finally {
    if ($sourceLock) { $sourceLock.Dispose() }
    if ($locked) { $mutex.ReleaseMutex() }
    if ($mutex) { $mutex.Dispose() }
    if ($stage) { try { [IO.File]::Delete($stage) } catch {} }
    if ($status -eq 'ok' -and $hasDisplaced) { try { [IO.File]::Delete($displaced) } catch {} }
    if ($validatedRequest -and ($status -in 'ok', 'missing' -or $operation -ne 'write')) {
        try { [IO.File]::Delete($Request) } catch {}
    }
}
$result.status = $status
if ($validatedRequest -and $operation -eq 'read' -and $requestData.readView) {
    # Read-only snapshots need no separate process; view publication still uses its own path lock.
    try {
        $legacyView = Select-LegacyStore (Join-Path $dataRoot "$kind\view.txt") (Join-Path $preferences "$kind-view.txt")
        $result.view = Read-InitialView $viewPath $legacyView
    } catch { $result.view = @{ status = 'io' } }
}
if ($status -ne 'ok' -and $requestData.operation -eq 'write') { $result.recovery = $Request }
[Console]::WriteLine((ConvertTo-Json -InputObject $result -Compress))
