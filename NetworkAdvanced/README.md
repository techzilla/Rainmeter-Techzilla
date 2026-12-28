# NetworkAdvanced for Rainmeter

A standalone Network skin based on the agreed stacked-card layout. It does not replace or modify any existing Network or WiFi skin. The original user-supplied Rainmeter Network skin (author poiru) was the functional reference; no original images are required.

## Installation

1. Save the ZIP locally. If Windows marks the downloaded ZIP as blocked, review its contents/source and use Properties → Unblock for the ZIP before extracting, if appropriate.
2. Extract the **NetworkAdvanced** directory into your Rainmeter **Skins** folder (normally `%USERPROFILE%\Documents\Rainmeter\Skins\`). Use the configured Skins directory if it differs.
3. Refresh Rainmeter's Manage dialog, expand NetworkAdvanced, and load `Network.ini`.
4. The first adapter discovery can take a few seconds. Click the NETWORK heading to request a fresh inventory immediately.

This is a ZIP for manual installation, not an .rmskin installer. The skin is self-contained. No third-party plugins, external service, administrator access, or persistent helper process are required. Windows PowerShell 5.1 and its built-in networking cmdlets, and modern Rainmeter (4.5/5.x), are the intended environment.

## Display

- Global: public IPv4 (AWS checkip), public IPv6 (ipify IPv6-only endpoint), and ICMP internet RTT (IPv4, default 1.1.1.1).
- Each connected meaningful interface: Windows alias, adapter description, Ethernet negotiated link speed, local IPv4/IPv6 addresses, MAC, gateway(s), qualified gateway RTT, and colored native upload/download values at the bottom.
- Default route to the chosen IPv4 internet target first; others sorted by alias when discovery runs.
- Wi-Fi wireless PHY, band, channel and negotiated wireless rates are intentionally left to the separate WiFi skin.
- Long IPv6 addresses are abbreviated visually; hover over the value or model for full addresses and other details. DNS and adapter identifiers are in the model tooltip.
- Physical interfaces and common VPN interfaces are included by default. Disconnected, loopback and common virtual infrastructure interfaces are excluded. Alias regex overrides allow unusual adapters to be included or omitted.

## Update policy

| Function | Mechanism | Default interval |
| --- | --- | --- |
| Traffic (bytes/sec per interface) | Built-in NetIn / NetOut | 1 s |
| Native adapter state, IP, gateway and Ethernet speed | SysInfo | 5 s |
| Internet and eligible gateway ICMP | Bundled PingPlugin | 5 s |
| Inventory, all addresses, MAC, device model and route eligibility | RunCommand → short-lived PowerShell | 300 s |
| Public addresses | WebParser | 900 s |
| Layout and changed values | Built-in Lua | In-process, 1 s; rearranges on successful discovery |

PowerShell runs once on load, then approximately every five minutes, or earlier if native measurements detect a change in a known adapter or Rainmeter's Best adapter. A 15-second automatic cooldown and seven-second settling window avoid repeated launches. An unknown newly connected secondary adapter that doesn't change a monitored signature is discovered on the next periodic scan, or by clicking the title.

The inventory uses a Windows-supplied interface index to target native measures and retains slot assignments by adapter GUID between scans. Static meter elements are updated when required instead of being recalculated each second.

## Configuration

Edit the Variables section of Network.ini and refresh the skin:

- `DiscoverySeconds=300`: periodic inventory interval (minimum 60); 600 or 900 is also reasonable.
- `ChangeCooldownSeconds=15`: minimum interval between automatic discovery launches (minimum 10).
- `InternetTarget=1.1.1.1`: IPv4 ICMP target. Use a literal IPv4 address so Windows' route lookup uses the same destination as the ping.
- `IncludeVpn=1`: include common connected VPN/PPP/tunnel adapters.
- `IncludeVirtual=0`: permit nonphysical adapters in addition to physical and VPN adapters when set to 1; the exclusion regex still applies.
- `IncludeAliasRegex=(?!)`: explicitly include selected connected aliases, overriding default virtual and exclusion filters. Example: `^vEthernet \(Default Switch\)$`.
- `ExcludeAliasRegex`: case-insensitive PowerShell expression matching aliases or descriptions (unless explicitly included).
- `IPv4URL`, `IPv6URL`: public-address endpoints. These send HTTPS requests to the named services, not adapter inventory.

The current layout has 12 reusable interface-card slots, at most five IPv4 and four IPv6 address rows per card, with overflow indicated and all discovered addresses available in tooltips. Ordering and card visibility are dynamic within that capacity. The 280-pixel width is intentional to fit MAC addresses and traffic values; it replaces the narrower original background with native rounded Shape meters.

## Accuracy and known limitations

- Rainmeter's PingPlugin does not select a source interface. Gateway RTT is only enabled when Windows reports a route to the first IPv4 gateway through that adapter at inventory time; otherwise N/A is shown. It is a system-routed ping, not a source-bound measurement. IPv6-only gateway RTT is not implemented. Routing can change between inventories.
- Public addresses report externally observed egress, which may be affected by VPNs, proxies and NAT. IPv6 is N/A where the IPv6-only endpoint cannot be reached. Native WebParser values refresh every 15 minutes, so public addresses may lag a connection change.
- The native traffic measures report all traffic on each adapter, not internet-only traffic. Rates are not summed across cards because VPN and physical traffic can overlap.
- Link-local IPv6 is available in tooltips. Because Windows' exposed suffix-origin flag alone cannot reliably identify all stable versus temporary randomized IPv6 addresses, the display favors non-random global addresses and ULAs; if no non-random global address exists, it displays one available global address without claiming it is stable.
- Subnet prefix details and per-link Wi-Fi/MLO information are outside this skin.
- This was validated with a mocked Lua/Rainmeter environment and ZIP/INI structural checks, not on a live Windows/Rainmeter installation. PowerShell Windows networking calls and actual Rainmeter rendering still need a local smoke test.

## Diagnostics

If no cards appear, click NETWORK to retry and inspect Rainmeter's log (About → Log). The skin intentionally uses process-scoped RemoteSigned for the helper, not a system execution-policy change; restrictive enterprise policy can prevent script execution. Do not override organization-managed policy.

For a direct read-only inventory test on a trusted installation, open Windows PowerShell in the skin directory and run:

```powershell
& ".\@Resources\Discover.ps1"
```

Expected first and last lines are NETADV1 and END. Intermediate IF records describe the adapters.
