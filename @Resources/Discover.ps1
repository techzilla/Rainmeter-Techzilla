# Read-only adapter inventory. Windows PowerShell 5.1; no modules beyond Windows.
param(
    [string]$InternetTarget = '1.1.1.1',
    [int]$IncludeVpn = 1,
    [int]$IncludeVirtual = 0,
    [string]$IncludeAliasRegex = '(?!)',
    [string]$ExcludeAliasRegex = 'Loopback|ISATAP|Teredo|6to4|vEthernet|Hyper-V|WSL|Docker|VirtualBox|VMware|Npcap'
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)

function Encode([string]$Text) {
    if ($null -eq $Text) { return '' }
    return $Text.Replace('%','%25').Replace("`t",'%09').Replace("`r",'%0D').Replace("`n",'%0A')
}
function Emit([string[]]$Fields) {
    [Console]::WriteLine((($Fields | ForEach-Object { Encode $_ }) -join "`t"))
}
function BestRouteIndex([string]$Address) {
    if (-not $Address) { return 0 }
    try {
        # Find-NetRoute returns an address and a route; use the route object.
        $route = Find-NetRoute -RemoteIPAddress $Address -ErrorAction Stop |
            Where-Object { $_.PSObject.Properties['DestinationPrefix'] } |
            Select-Object -First 1
        if ($route) { return [int]$route.InterfaceIndex }
    } catch {}
    return 0
}
function IsValidIP($Unicast) {
    try {
        $state = [string]$Unicast.DuplicateAddressDetectionState
        if ($state -in @('Invalid','Tentative','Duplicate')) { return $false }
    } catch {}
    $a = $Unicast.Address
    return (-not [System.Net.IPAddress]::IsLoopback($a))
}
function V6Kind($Address) {
    $b = $Address.GetAddressBytes()
    if ($Address.IsIPv6LinkLocal) { return 'link-local' }
    if (($b[0] -band 0xfe) -eq 0xfc) { return 'ULA' }
    if (($b[0] -band 0xe0) -eq 0x20) { return 'global' }
    return 'other'
}

try {
    # Get-NetAdapter contributes the hardware/virtual distinction. The .NET
    # inventory also sees connected PPP/tunnel interfaces some drivers omit.
    $adapterMap = @{}
    try {
        Get-NetAdapter -IncludeHidden -ErrorAction Stop | ForEach-Object {
            $adapterMap[[int]$_.InterfaceIndex] = $_
        }
    } catch {}
    $primary = BestRouteIndex $InternetTarget
    $items = @()
    foreach ($ni in [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()) {
        if ($ni.OperationalStatus -ne [System.Net.NetworkInformation.OperationalStatus]::Up) { continue }
        if ($ni.NetworkInterfaceType -eq [System.Net.NetworkInformation.NetworkInterfaceType]::Loopback) { continue }
        try {
            $props = $ni.GetIPProperties()
            $idx = 0
            try { $idx = [int]$props.GetIPv4Properties().Index } catch {}
            if ($idx -le 0) { try { $idx = [int]$props.GetIPv6Properties().Index } catch {} }
            if ($idx -le 0) { continue }

            $adapter = $adapterMap[$idx]
            $alias = [string]$ni.Name
            $description = [string]$ni.Description
            $kindName = [string]$ni.NetworkInterfaceType
            $explicit = $alias -match $IncludeAliasRegex
            $identity = "$alias $description"
            $vpn = ($kindName -in @('Ppp','Tunnel')) -or
                ($identity -match 'WireGuard|Wintun|Tailscale|ZeroTier|AnyConnect|GlobalProtect|OpenVPN|Fortinet|FortiClient|VPN|TAP-Windows|TUN Adapter|NordLynx')
            $wifi = $kindName -eq 'Wireless80211'
            $wired = $kindName -in @('Ethernet','Ethernet3Megabit','FastEthernetT','FastEthernetFx','GigabitEthernet')
            $hardware = $false
            if ($adapter) {
                $hardware = ($adapter.HardwareInterface -eq $true) -and ($adapter.Virtual -ne $true)
            } else {
                # Fallback when NetAdapter inventory is unavailable.
                $hardware = ($wifi -or $wired) -and (-not $vpn) -and ($identity -notmatch 'Virtual|Bridge|Miniport|TAP|TUN')
            }
            if (-not $explicit) {
                if ($identity -match $ExcludeAliasRegex) { continue }
                if (-not $hardware -and -not ($IncludeVpn -eq 1 -and $vpn) -and $IncludeVirtual -ne 1) { continue }
            }
            $kind = if ($vpn -and -not $hardware) { 'VPN' } elseif ($wifi) { 'WiFi' } elseif ($wired) { 'Ethernet' } else { 'Other' }

            $v4 = @()
            $v6 = @()
            foreach ($u in $props.UnicastAddresses) {
                if (-not (IsValidIP $u)) { continue }
                $address = $u.Address.ToString()
                if ($u.Address.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork) {
                    if ($address -ne '0.0.0.0') { $v4 += $address }
                } elseif ($u.Address.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetworkV6) {
                    $category = V6Kind $u.Address
                    $suffix = 'Unknown'
                    try { $suffix = [string]$u.SuffixOrigin } catch {}
                    $v6 += [PSCustomObject]@{ Address=$address; Category=$category; Suffix=$suffix }
                }
            }
            # Prefer non-random global addresses, show ULAs, and if only random
            # global addresses are present show one as an ordinary IPv6 address.
            # SuffixOrigin alone cannot reliably distinguish every temporary
            # address from a stable randomized address.
            $v6Display = @($v6 | Where-Object { $_.Category -eq 'ULA' -or ($_.Category -eq 'global' -and $_.Suffix -ne 'Random') } | ForEach-Object Address)
            if (-not @($v6 | Where-Object { $_.Category -eq 'global' -and $_.Suffix -ne 'Random' }).Count) {
                $firstGlobal = $v6 | Where-Object { $_.Category -eq 'global' } | Select-Object -First 1
                if ($firstGlobal) { $v6Display += $firstGlobal.Address }
            }
            $allV6 = @($v6 | ForEach-Object Address)
            $gateways = @($props.GatewayAddresses | ForEach-Object { $_.Address.ToString() } | Where-Object { $_ -notin @('0.0.0.0','::') } | Select-Object -Unique)
            $gw4 = @($gateways | Where-Object { $_ -notmatch ':' })
            $gw6 = @($gateways | Where-Object { $_ -match ':' })
            $chosen = if ($gw4.Count) { $gw4[0] } else { '' }
            $pingEligible = if ($chosen -and (BestRouteIndex $chosen) -eq $idx) { 1 } else { 0 }
            $macRaw = $ni.GetPhysicalAddress().GetAddressBytes()
            $mac = ($macRaw | ForEach-Object { $_.ToString('X2') }) -join ':'
            $dns = @($props.DnsAddresses | ForEach-Object { $_.ToString() })
            $items += [PSCustomObject]@{
                Index=$idx; Guid=$ni.Id; Alias=$alias; Model=$description; Kind=$kind
                Primary=([int]($idx -eq $primary)); IPv4=($v4 -join ';')
                IPv6=($v6Display -join ';'); AllIPv6=($allV6 -join ';')
                Gateway4=($gw4 -join ';'); Gateway6=($gw6 -join ';')
                Ping=$pingEligible; MAC=$mac; DNS=($dns -join ';')
            }
        } catch {
            # A device can disappear during enumeration. The next refresh retries.
            continue
        }
    }
    Emit @('NETADV1')
    foreach ($i in ($items | Sort-Object @{Expression='Primary';Descending=$true}, Alias, Index)) {
        Emit @('IF', $i.Index, $i.Guid, $i.Alias, $i.Model, $i.Kind, $i.Primary,
            $i.IPv4, $i.IPv6, $i.AllIPv6, $i.Gateway4, $i.Gateway6, $i.Ping, $i.MAC, $i.DNS)
    }
    Emit @('END')
} catch {
    Emit @('ERROR', $_.Exception.Message)
    exit 1
}
