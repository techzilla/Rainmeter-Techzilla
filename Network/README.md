# Network

The Techzilla Network module shows module-wide Internet connectivity information and a separate card for each eligible connected adapter. It follows the suite's [visual style guide](../docs/style-guide.md) and [implementation guide](../docs/implementation-guide.md).

## Installation and operation

Install the complete Techzilla suite into Rainmeter's Skins directory, keeping `Techzilla/@Resources` in place. Load `Techzilla/Network/Network.ini`. Use **Refresh Interfaces** in the skin's Rainmeter context menu to force a new inventory. The heading is not clickable. This replaces both the original compact Network skin and the former NetworkAdvanced configuration. Unload any previously loaded NetworkAdvanced skin before updating; if installing by copying files rather than Git, remove its obsolete directory after backing up.

Rainmeter 4.5+ syntax and Windows PowerShell 5.1 are retained. No new custom plugin, persistent helper process, administrator access or runtime generator is required. Reviewed downloaded scripts may need to be unblocked under the applicable Windows policy; do not change the global execution policy or circumvent organization-managed policy.

## Display and data ownership

- Public addresses and Internet RTT appear once at the top of the panel. Each public, local and gateway address group has one label and full-width values, with IPv4 first and IPv6 next. Each address starts on its own line. Long addresses wrap at balanced colon boundaries where possible instead of being abbreviated. Empty local/gateway groups are omitted; the public group shows N/A only if neither family is available. Keys are regular and muted; values are semibold and brighter, using the common body size.
- Each card shows the Windows alias and hardware description, Ethernet link speed (asymmetric rates are labeled RX/TX), local IPv4/IPv6, MAC, gateway addresses and qualified gateway RTT when relevant. The mandatory header/body and body/footer dividers frame all cards. Native upload/download measurements appear in the footer.
- Eight reusable adapter slots are assigned by GUID and displayed in route-priority/alias order. If there are more than eight eligible interfaces, the skin explicitly reports how many are shown. Each adapter has six reusable semantic property slots (two address groups, MAC, Ethernet link speed, gateway RTT and additional-address count). Address limits remain five local IPv4, four local IPv6 and one gateway of each family, with an explicit count of additional addresses. Routine link-local and temporary IPv6 clutter is suppressed; a global randomized address may be shown if no non-random global address is available, without claiming stability.
- The default display includes physical adapters and meaningful connected VPN adapters. Common virtual infrastructure is filtered unless explicitly included.
- Tooltips contain only the full text of the specific truncated title, description or asymmetric speed value; no hidden inventory, DNS, GUIDs, indexes or route explanations.
- Wireless-specific details and negotiated wireless rates belong to WiFi. Physical and VPN traffic may overlap; do not sum them.

## Update policy

| Function | Method | Default |
| --- | --- | --- |
| Adapter traffic | NetIn / NetOut | 1 s native sample; 2 s rolling average and display |
| Layout controller / live-value refresh | Lua | 2 s |
| Native adapter status/address/link speed | SysInfo | 5 s |
| Internet and eligible IPv4 gateway ICMP | PingPlugin | 5 s |
| Windows inventory + route eligibility | RunCommand / PowerShell | 300 s, startup, changes, manual |
| Public addresses | WebParser | 900 s |

Rainmeter requires one-second NetIn/NetOut sampling for straightforward bytes-per-second measurements. We preserve the 1000 ms base for those native samples, while averaging two samples and refreshing the throughput display and Lua controller every two seconds. Native state and ping measures retain their five-second cadence. Discovery, cooldown and warm-up timing are counted in nominal seconds, not the number of controller calls.

The Lua controller runs in-process. It assigns native targets by current interface index, preserves the GUID-to-slot association, and supplies card origins, pixel offsets, line counts, body heights and text. Styles and coordinates remain in static INI. Layout is updated on discovery, invalidation or a change to the height of the public address group, not rebuilt every second; traffic meters are directly bound to native counters. No files are rewritten and no skin refresh is triggered at runtime. Inactive slots' native measures are disabled. Changed native signatures invalidate old gateway eligibility and pause adapter traffic until discovery confirms the inventory. A failed scan retains the previous cards marked stale, with live interface data unavailable. A successful empty inventory removes the cards.

## Settings

Edit Variables in Network.ini and refresh the skin.

- `LiveUpdateDivider=2`: controller and visible throughput cadence in one-second skin ticks, also the native traffic averaging window. Keep the skin base at 1000 ms.
- `DiscoverySeconds=300`: periodic inventory interval (minimum 60).
- `ChangeCooldownSeconds=15`: automatic launch cooldown (minimum 10).
- `InternetTarget=1.1.1.1`: literal IPv4 ICMP destination. The Windows route lookup uses the same destination.
- `IncludeVpn=1`, `IncludeVirtual=0`: eligible connected interface categories.
- `IncludeAliasRegex=(?!)`: explicitly include a connected alias, overriding normal exclusions.
- `ExcludeAliasRegex`: case-insensitive exclusion for aliases/description.
- `IPv4URL`, `IPv6URL`: HTTPS endpoints for externally observed addresses. No local inventory is uploaded to these endpoints.

## Limitations

- PingPlugin uses the system's selected route; it cannot bind source interfaces. Gateway RTT (the gateway ping round-trip time in milliseconds) is enabled only when Windows reports the first IPv4 gateway route through that card's interface, and is invalidated on known relevant changes. Routing changes not visible to monitored signatures may be detected at the next inventory. A timed-out IPv4 probe displays Timeout; unverified routes and IPv6-only gateway RTT display N/A.
- Public IP results are externally observed egress addresses and may reflect NAT or VPNs; the 15-minute interval means they can lag connection changes.
- Per-adapter rates include LAN and WAN traffic. Negotiated Ethernet capacity is not throughput.
- Newly connected secondary adapters which do not change a monitored signature appear on the next periodic scan or manual refresh.
- Rendering and Windows API behavior require a local Rainmeter smoke test. The repository has static and mocked-controller validation; these do not substitute for Windows testing.

## Developer notes

`AdapterMeasures.inc` and `AdapterMeters.inc` are generated from `tools/generate_adapter_slots.py` and committed. This preserves the existing Rainmeter 4.5 compatibility baseline without needing 5.x-only inheritance. Run the generator only for development changes, and run `python tools/generate_adapter_slots.py --check` to verify deterministic output. Shared theme and role styles are in `@Resources/Theme.inc` and `@Resources/Styles.inc`. The controller uses the same small `@Resources/Lua/Cards.lua`, `Meters.lua` and `Discovery.lua` utilities as Storage; Network-specific labels, timings and geometry remain configured in INI.

The read-only PowerShell inventory emits a versioned, tab-separated NETADV2 response (header `NETADV2`, 13-field interface records, terminator `END`). Incomplete, malformed and duplicate records are rejected; a successful empty inventory is distinct from failure. The previous NETADV1 protocol is replaced; update the script and Lua controller together. Preserve the UTF-16 LE BOM on `@Resources/Layout.lua`: it enables Unicode script mode on Rainmeter 4.5 and 5.x, preventing corrupted ellipses and adapter icons.

Direct smoke test from the Techzilla directory:
```powershell
& ".\@Resources\Discover.ps1"
```
The expected first and last lines are NETADV2 and END. Treat interface output as private diagnostic data.
