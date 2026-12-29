# Read-only Windows PowerShell 5.1 storage snapshot. No elevation or extra runtime.
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)

function Encode([string]$Text) {
    if ($null -eq $Text) { return '' }
    return $Text.Replace('%','%25').Replace("`t",'%09').Replace("`r",'%0D').Replace("`n",'%0A')
}
function Emit([string[]]$Fields) {
    [Console]::WriteLine((($Fields | ForEach-Object { Encode $_ }) -join "`t"))
}
function PathKey([string]$Path) {
    return $Path.TrimEnd([char]'\').ToLowerInvariant()
}
function VolumeGuidPath([string]$Path) {
    $p = $Path.TrimEnd([char]'\')
    if (-not $p.StartsWith('\\?\Volume{',[StringComparison]::OrdinalIgnoreCase) -or
        -not $p.EndsWith('}') -or $p.Length -ne 48) { return '' }
    $g = [guid]::Empty
    if ([guid]::TryParse($p.Substring(11,36),[ref]$g)) {
        return '\\?\Volume{' + $g.ToString() + '}\'
    }
    return ''
}

try {
    # Get-Disk is the OS-visible disk layer, not necessarily the physical media
    # behind hardware RAID, Storage Spaces or a virtual disk.
    $disks = @(Get-Disk -ErrorAction Stop | Where-Object { -not $_.IsOffline -and $_.Size -gt 0 } | Sort-Object Number)
    $parts = @(Get-Partition -ErrorAction Stop)
    $volumes = @(Get-Volume -ErrorAction Stop)
    $performance = @()
    try {
        # Use actual named PhysicalDisk counter instances; never infer _Total.
        # If the counter provider is unavailable, keep capacity and show N/A for I/O.
        $performance = @(Get-CimInstance -ClassName Win32_PerfRawData_PerfDisk_PhysicalDisk -Property Name -ErrorAction Stop)
    } catch {}

    $counterNames = @{}
    foreach ($c in $performance) {
        $name = [string]$c.Name
        if ($name -match '^(\d+)(?:\s|$)') {
            $number = [int]$Matches[1]
            if (-not $counterNames.ContainsKey($number)) { $counterNames[$number] = @() }
            $counterNames[$number] += $name
        }
    }

    $identityCounts = @{}
    foreach ($disk in $disks) {
        $identity = [string]$disk.UniqueId
        if ($identity) {
            if (-not $identityCounts.ContainsKey($identity)) { $identityCounts[$identity] = 0 }
            $identityCounts[$identity]++
        }
    }
    $diskIds = @{}
    $seenIds = @{}
    $diskRows = @()
    foreach ($disk in $disks) {
        $number = [int]$disk.Number
        $identity = [string]$disk.UniqueId
        if (-not $identity -or $identityCounts[$identity] -ne 1) { $identity = [string]$disk.Path }
        if (-not $identity -or $seenIds.ContainsKey($identity)) { throw 'Disk identity is missing or ambiguous' }
        $seenIds[$identity] = $true
        $id = 'disk:' + $identity
        $diskIds[$number] = $id
        $counter = ''
        if ($counterNames.ContainsKey($number) -and $counterNames[$number].Count -eq 1) {
            $counter = $counterNames[$number][0]
        }
        $diskRows += ,@('D',$id,[string]$number,[string]$disk.FriendlyName,[string]$disk.Size,$counter)
    }

    $volumeRows = @()
    $seenVolumes = @{}
    foreach ($vol in $volumes) {
        if ([string]$vol.DriveType -notin @('Fixed','Removable') -or $vol.Size -le 0) { continue }
        $target = VolumeGuidPath ([string]$vol.Path)
        if (-not $target) { $target = VolumeGuidPath ([string]$vol.UniqueId) }
        $letter = [string]$vol.DriveLetter
        $mount = if ($letter -match '^[A-Za-z]$') { $letter.ToUpperInvariant() + ':\' } else { '' }
        # An access path is an association exposed by the native storage provider.
        # Match volume GUID or drive letter; never guess from size, name or order.
        $related = @()
        foreach ($part in $parts) {
            $keys = @($part.AccessPaths | Where-Object { $_ } | ForEach-Object { PathKey ([string]$_) })
            if (($target -and $keys -contains (PathKey $target)) -or
                ($mount -and ($keys -contains (PathKey $mount) -or [string]$part.DriveLetter -eq $letter))) {
                $related += $part
            }
        }
        if (-not $mount) {
            $paths = @($related | ForEach-Object { $_.AccessPaths } |
                Where-Object { $_ -match '^[A-Za-z]:\\' } | Sort-Object -Unique)
            if ($paths.Count) { $mount = [string]$paths[0] }
        }
        if (-not $mount) { continue } # don't expose hidden/recovery/unmounted partitions
        if (-not $mount.EndsWith('\')) { $mount += '\' }
        $parent = ''
        $numbers = @($related | ForEach-Object { [int]$_.DiskNumber } | Sort-Object -Unique)
        if ($numbers.Count -eq 1 -and $diskIds.ContainsKey($numbers[0])) { $parent = $diskIds[$numbers[0]] }
        $id = if ($target) { 'volume:' + (PathKey $target) } else { 'mount:' + (PathKey $mount) }
        if ($seenVolumes.ContainsKey($id)) { throw 'Duplicate volume identity' }
        $seenVolumes[$id] = $true
        $volumeRows += ,@('V',$id,$parent,$mount,[string]$vol.FileSystemLabel,$target)
    }
    Emit @('STORAGE1')
    foreach ($row in $diskRows) { Emit $row }
    foreach ($row in $volumeRows) { Emit $row }
    Emit @('END')
} catch {
    Emit @('ERROR', $_.Exception.Message)
    exit 1
}
