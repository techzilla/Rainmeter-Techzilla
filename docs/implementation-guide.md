# Techzilla implementation guide

This guide establishes implementation practices for the Techzilla Rainmeter suite. Follow the [visual style guide](style-guide.md) for presentation. These rules apply to new development and refactors; they describe the intended design, not a claim that all current source files already conform.

## 1. Platform and dependencies

- Use Rainmeter's native measure types and bundled plugins first. Use embedded Lua for operations that cannot be expressed cleanly in INI. Use a short-lived external command only when the information is not available through Rainmeter and Lua.
- Do not introduce custom plugins, persistent helper processes, scheduled tasks, Windows services or additional runtimes without a deliberate separate design decision.
- Preserve established, explicitly required dependencies (for example, the existing MSI Afterburner sensor integration). Document the dependency, data source, units, setup and behavior when unavailable.
- The current suite README recommends Rainmeter 4.5+. Rainmeter 5.x is the recommended target for new design work, particularly repeated components using `@Inherit`. Keep existing modules compatible with their declared versions. Confirm the minimum supported version before making 5.x-only syntax a requirement, and document any change.
- External PowerShell helpers should work with Windows PowerShell 5.1 unless a newer runtime is explicitly agreed and documented.

## 2. Repository and skin organization

The repository root represents the installed `Techzilla` skin directory. Keep the existing module names and shared resource root.

```text
Techzilla/
  @Resources/
    Background.png
    Theme.inc         # shared visual tokens
    Styles.inc        # reusable semantic styles
    ... shared assets and includes
  Clock/
  Storage/
  GPU/
  Network/
  System/
  Wifi/
  docs/
    style-guide.md
    implementation-guide.md
  README.md
```

- Each loadable skin or variant has its own INI. Keep common resources in the suite-level `@Resources` directory; organize into sensible subdirectories as shared and module-specific resources grow.
- Use `#@#` for shared resources and `#CURRENTPATH#` for files relative to the current skin. Never hard-code a user's installation or Windows profile path.
- Use the shared `@Resources\Theme.inc` and `@Resources\Styles.inc` files as modules are refactored. These are the suite-wide visual contract; do not duplicate shared styling in each module. Avoid relocating existing resources or editing existing skins during a documentation-only change.
- Keep user-configurable options in a clear Variables section or documented settings include. Keep transient state in memory.
- Use descriptive names for measures, meters, styles, groups, variables and helper functions. Prefer `measurePublicIPv4`, `meterTitle`, `styleLabel` and `Adapter1Traffic` over unexplained abbreviations such as `C1`. Preserve existing public setting names when practical.
- Use stable section ordering: Rainmeter and Metadata, Variables/includes, measures, styles/templates, then meters. Use comments to explain non-obvious constraints, units, dependencies and data flow.
- Preserve existing author attribution, license declarations and notices. For new files, use an encoding supported by the declared Rainmeter baseline; explicitly handle BOM and UTF-8 at script/data boundaries. For Lua scripts exchanging Unicode text with Rainmeter, use UTF-16 LE with a BOM while supporting Rainmeter 4.5; UTF-8 with a BOM selects Unicode script mode only in Rainmeter 5.x. Do not rewrite unchanged files solely to normalize encoding or line endings.

### Shared theme and style contract

The names and responsibilities of the shared files are standard:

| File | Contents |
| --- | --- |
| `@Resources\Theme.inc` | A `[Variables]` section containing suite-wide type, color and geometry tokens from the visual guide |
| `@Resources\Styles.inc` | Semantic meter-style sections consuming those tokens; panel/card headings, labels, values, secondary text, emphasized metrics, dividers, card surfaces and tree connectors |

Every new or intentionally refactored module should include both files. Keep module-specific settings in the skin or a module-specific include. Define reusable styles through semantic roles (for example, `styleH1`, `styleH2`, `styleLabel`, `styleValue`, `styleStackedValue`, `styleSecondary`, `stylePrimaryDisplay`, `styleMetric`, `styleDivider`, `styleCard`, `styleTreeConnector`) rather than visual descriptions or device-specific names. Keep positions, dimensions and content binding in the skin's component definitions, using the shared geometry variables. Where common component definitions are genuinely repeated, introduce static component includes without bloating simple skins.

The code below is an illustrative subset of the shared files. The actual includes are authoritative for the implemented values.

`Theme.inc`:
```ini
[Variables]
FontName=Segoe UI
FontSizeH1=10
FontSizeH2=10
FontSizeBody=10
ColorText=255,255,255,220
ColorDivider=255,255,255,24
PanelWidth=280
PanelTitleY=10
DividerThickness=1
```

`Styles.inc`:
```ini
[styleH1]
FontFace=#FontName#
FontSize=#FontSizeH1#
FontColor=#ColorText#
StringStyle=Bold
StringCase=Upper
StringAlign=Center
AntiAlias=1

[styleH2]
FontFace=#FontName#
FontSize=#FontSizeH2#
FontColor=#ColorText#
StringStyle=Bold
StringAlign=Left
AntiAlias=1

[styleDivider]
SolidColor=#ColorDivider#
H=#DividerThickness#
```

Skin usage:
```ini
[Rainmeter]
Update=1000
AccurateText=1
@IncludeTheme=#@#Theme.inc
@IncludeStyles=#@#Styles.inc

[meterTitle]
Meter=String
MeterStyle=styleH1
X=(#PanelWidth# / 2)
Y=#PanelTitleY#
Text=System
```

The snippet illustrates composition, not the complete geometry or styles. The example uses the common panel width and title-position tokens; a complete skin also declares its background and body. Rainmeter 5.x skins may use `@Inherit` for comparable reuse. All includes load into the individual skin at startup/refresh; they are not process-wide mutable variables. Refresh the affected skins after modifying shared style files. Do not implement a Lua styling engine, dynamically rewrite the theme or require a custom plugin for ordinary theme sharing.

Define inline, stacked, and grouped-value property layouts declaratively. All use the shared regular-weight key and semibold value styles. In a dynamic card, Lua supplies each property's pixel offset, stacked flag, line count and alignment, plus the total body height; INI owns the corresponding geometry formulas. Group related addresses into one full-width multiline value meter per purpose; separate groups with GroupGap instead of extra meters or dividers. Actual data is never dropped merely to fit a fixed row. Reflow card positions and panel height only when needed (including when the public address group changes height). Define visual regions and their required separators declaratively. A panel header has spacing rather than a mandatory divider. Card headers and bodies are always separated by a shared divider; a card footer and its preceding divider appear or disappear together. For tree layouts, define the node and connector meters in INI; Lua may supply node depth, sibling/last-child flags, connector extents, row positions and visible counts as necessary. Use native Shape meters or suitably sized Image meters with SolidColor for connectors and dividers. Logical grouping is not a requirement to create extra Rainmeter meters, section containers or nested surfaces.

Review shared token changes against simple panels, cards and trees at the supported DPI/scaling settings before applying them broadly. Choose one common definition rather than per-skin overrides; when an exception is actually necessary, document it and keep it local. Do not change existing compatibility or behavior merely to adopt the documentation.

## 3. INI, Lua and external-command responsibilities

| Layer | Responsibility |
| --- | --- |
| Rainmeter INI | Native measure definitions, styles, visual hierarchy, geometry, formatting, groups and reusable component definitions |
| Embedded Lua | Parsing inventory, normalizing data, assigning slots, calculating dynamic offsets and row counts, coordinating visibility, refreshing state only when necessary |
| External PowerShell | Read-only Windows inventory or other missing information, returned in one structured response |

The layout should be understandable by reading the INI. Lua may provide instance-specific values, positions and dimensions to declared meters. It should not construct the entire presentation, repeat color/spacing constants, emit meter definitions, or perform the native measure's job every second.

Use `MeterStyle` for reusable meter options. Where Rainmeter 5.x is the declared baseline, prefer `@Inherit` for reusable measure and meter definitions; follow the documented inheritance rules (explicit measure/meter type, no assumed transitive inheritance). Use `@Include` for static configuration composition; includes are read when the skin is loaded or refreshed, not a runtime object factory.

Avoid needless abstraction. A fixed four-row module does not need a generic renderer, Lua controller or discovery process.

Dynamic skins may reuse the small ASCII Lua modules in `@Resources/Lua/`: `Cards.lua` (bounded stable-identity assignment and shared INI geometry), `Meters.lua` (cached meter and variable changes, text measurement), and `Discovery.lua` (poll scheduling and structured record decoding). Each controller owns its own data, associations, measure binding and layout state. Each skin owns the INI definitions, text, dimensions, polling settings, and slot limits. Use shared functions only where behavior is genuinely identical; do not introduce a parallel UI framework or runtime INI generation.

## 4. Dynamic instance layout

For variable-size collections, use bounded reusable sections and runtime state assignment. Favor the documented Rainmeter template/include/visibility mechanisms used by established skins.

1. Declare the supported slots and their measures/meters in INI; share their styles, templates, and other repeated options.
2. Name slots by entity type and a one-based number, such as `Adapter1` through `Adapter8`.
3. Assign discovered entities to slots using stable identities, independently of their visible sort order.
4. Configure native measure targets and supply instance text, row counts, and the vertical origin. Calculate variable height from named layout dimensions, with visual styling defined by INI.
5. Hide unused meter groups and disable their measures, including probes. Collapse hidden rows and unused space. Do not render blank cards.
6. Reuse slots when entities change. Update affected meters and redraw once after batched changes; don't repeatedly apply unchanged options.
7. Define an explicit overflow behavior. Never silently drop additional entities.

Use the smallest sensible meter count without sacrificing independent formatting or allowed per-value tooltips. For example, paired multiline text columns can be useful for simple homogeneous rows, but separate meters are justified when individual alignment, styles or truncation tooltips are required. Avoid a large matrix of unnecessary duplicate meters.

If repetition cannot be expressed cleanly through the supported INI constructs, a deterministic development-time generator may produce an include committed alongside its source. Network uses `tools/generate_adapter_slots.py` to produce two static includes (measures and meters) with eight slots; the generator is not a runtime dependency. Ordinary skin load, refresh, discovery and update must not generate or rewrite configuration files, change source files, or trigger a skin reload to restructure the layout.

## 5. Collection and update policy

Measure cadence should follow the volatility and cost of the underlying data. Use a slower skin update where practical; use separate measure or meter dividers when their intervals differ. Static labels and backgrounds update only at load/refresh unless their geometry changes dynamically.

| Example | Preferred method | Suite default |
| --- | --- | --- |
| Clock time, weekday, date | Native Time | 5 s |
| CPU/GPU usage, temperature, power, disk throughput | Native measure or bundled plugin | 2 s |
| System memory and commit | Native measure | 6 s (three 2 s updates) |
| Network throughput | NetIn / NetOut | 1 s sampling, 2 s rolling average and display |
| Link status, link speed, native address checks, Wi-Fi readings | SysInfo / WiFiStatus | 5 s |
| ICMP RTT | Bundled PingPlugin | 5 s |
| Disk capacity/utilization | Native measure | 60 s |
| Adapter inventory, all addresses, identity, route eligibility | RunCommand + PowerShell when necessary | 300 s |
| Public-address lookup | WebParser | 900 s |

Adjust to the actual data source and justify exceptions. Note the distinction between elapsed seconds, update-divider cycles and each plugin's own polling options. Network retains its 1 s base to preserve native counter units (see [Rainmeter Net measures](https://docs.rainmeter.net/manual/measures/net/)), but its controller and traffic display run every 2 s. Its discovery, cooldown, and warm-up deadlines are expressed in elapsed nominal seconds, rather than number of controller callbacks. Group native measures by lifecycle and disable inactive-instance work. Keep data and dependent meter divisors in sync. When a slower interval is required, verify that unit-sensitive measures remain correct.

Run expensive discovery once at startup, periodically at its slower cadence, on explicit user refresh, and earlier when relevant inexpensive native signals indicate a meaningful change. Debounce/cool down automatic discovery (starting value: 15 seconds) and allow transient connection state to settle. Permit one discovery process in flight; do not spawn another every skin update or schedule overlapping scans. A secondary device that changes without affecting monitored signatures can wait for the next inventory.

Prefer native formatting of directly bound values. WiFiStatus RXRate/TXRate already return bits per second: Rainmeter multiplies the Windows WLAN API's kilobit/s rates by 1000 internally (see the [Rainmeter 5.0.2 implementation](https://github.com/rainmeter/rainmeter/blob/v5.0.2.5423/Library/MeasureWifiStatus.cpp#L308-L314) and [4.5 release notes](https://www.rainmeter.net/changes-4.5/)). Bind the native measures directly to `AutoScale=2` meters with a `bps` suffix; do not multiply the rates again. This avoids reporting a Gbps connection as Tbps. Show N/A for unavailable rates. In Lua, compare previous state before issuing bangs, avoid repeated option writes, and recompute layout only when its inputs change. Separate acquisition failures from ordinary polling: do not continuously log the same failure, retry in a tight loop or blank a valid inventory because of a partial response.

## 6. External helpers and data contracts

- Use asynchronous RunCommand with a bounded timeout and a completion handler, rather than blocking the Rainmeter update loop. Explicitly request a run; do not rely on an update interval to spawn a command.
- Helpers should be read-only with respect to system configuration and skin files. They should not require elevation, change execution policy at system/user scope, or bypass organization-managed policy.
- Set a predictable noninteractive environment and output encoding. Validate input, quote paths and arguments properly, and safely handle adapter names and other untrusted strings.
- Use structured, versioned output with reliable record boundaries and completion/error signaling. Parse a complete response, validate fields and bounds, then apply it atomically. Distinguish a successful empty inventory from an incomplete or failed response.
- Preserve the last valid inventory on a failed scan, clearly indicate stale or unavailable data when relevant, and avoid monitoring an invalid or reassigned target. Reset old sample state when a slot changes identity.
- Provide a concise reproduction/debug procedure that can run the helper directly. Log useful errors without routinely printing full inventories or sensitive values. Never commit private addresses, hardware identifiers, credentials or logs from the user's environment.
- If a reviewed downloaded script is blocked by Windows, document the appropriate targeted Unblock step under the applicable local policy. Do not use global execution-policy changes or blanket security bypasses.
- Make outbound endpoints and polling intervals configurable where useful, disclose what data leaves the machine, and use HTTPS for public-address lookups. Do not send local inventory or diagnostic data to an external lookup service.

## 7. Accuracy and ownership

Each metric must have a defined scope, unit and source. Avoid treating a missing sensor reading as confirmed zero, substituting a plausible value for unavailable data, conflating negotiated capacity with actual throughput, or labeling a system-routed measurement as interface-bound. If a source cannot support a claimed distinction, qualify the result or omit the metric.

### Network: implementation standards

- Use eight reusable adapter slots, `Adapter1`–`Adapter8`, identified internally by Windows interface GUID; bind native measures to the current supported interface identifier. Do not display slot numbers as interface names.
- Show all eligible connected interfaces simultaneously. Default to physical and meaningful VPN interfaces; exclude unrelated virtual infrastructure interfaces (WSL, Hyper-V, Docker, etc.) unless explicitly included. Use deterministic ordering: primary route for the chosen IPv4 target first, then alias. Show overflow explicitly.
- Use native NetIn/NetOut for live per-interface traffic, SysInfo for supported interface properties, PingPlugin for qualified RTT, and a low-frequency inventory for metadata that native measures cannot provide.
- Public IPv4/IPv6 are externally observed, system-level egress values; a VPN, NAT or proxy may influence them. Internet RTT follows the selected system route to its specified target.
- Show meaningful local IPv4 and IPv6 addresses in the Local addresses group and gateway addresses in a separate Gateway addresses group. Keep MAC, Ethernet link speed and qualified gateway RTT in inline property rows. Use a single Public addresses group at panel level; omit unavailable families and show N/A if neither is available. Prefer usable global unicast and unique-local IPv6; suppress routine link-local and temporary address clutter. Do not claim an address is definitely stable using a flag that cannot establish it. Declare any address-display capacity or filtering; don't disguise overflow in a tooltip.
- Show negotiated Ethernet link speed as an adapter characteristic row. Wireless PHY details, SSID/BSSID, RF band/channel, MLO and negotiated wireless RX/TX rates belong to the separate WiFi module. Advanced native Wi-Fi plugin work is deferred.
- Do not sum per-adapter counters when they can represent the same traffic through a VPN and its physical transport.
- Native PingPlugin cannot bind a probe to its source interface. Display gateway RTT on an adapter card only when the route to that gateway is verified to use that adapter; invalidate or revalidate on relevant changes. Otherwise show N/A or omit the row as appropriate. Do not claim IPv6 gateway RTT until the actual probe supports it.
- Refresh Interfaces is a context-menu action. Use only truncation tooltips described in the visual guide.
- The eight-slot Network module supersedes both the initial 12-slot prototype (formerly NetworkAdvanced) and the original compact Network skin. Its inventory protocol is NETADV2; install the new PowerShell and Lua files together. See the module README for remaining source and runtime limitations.

### Storage: implementation standards

- Replace the one-/two-drive alternatives with one dynamic skin. Allocate eight reusable disk-card slots and six mounted-volume rows per slot. Use actual Windows disk numbers for display and stable identities for slot reuse.
- Obtain OS-visible disks, local mounted volumes, and associations through the Windows Storage cmdlets. A disk may be a virtual or RAID-presented disk. Use the verified partition access paths for associations; put indeterminate volumes under Other volumes with no disk throughput footer.
- Use native FreeDiskSpace for capacity and explicitly named PhysicalDisk UsageMonitor instances for disk-wide read/write throughput. Do not assign aggregate I/O to individual volumes or infer counter identity from display order.
- Use tree connectors for the known associated volumes, and a flat list for unassociated volumes. Show overflows in the panel/card, not only in tooltips.
- Default to a 2 s controller/throughput display, 60 s capacity sampling and a 300 s external snapshot. No disk inventory process on every update. Disable unused measures and mark stale data unavailable; see the [Storage README](../Storage/README.md).

## 8. Validation and change review

Repository checks: both generators with `--check`, `python tests/check_configuration.py`, `lua tests/network_layout_mock.lua` and `lua tests/storage_layout_mock.lua` (or `luatex --luaonly`). These are static and mocked-controller checks only.

Before merging a functional change:

- Check Rainmeter sections, includes, references, paths, measure types, supported options, units and encoding. Keep the repository free of generated runtime state and machine-specific values.
- Exercise Lua/helper parsing with normal, empty, malformed, incomplete and failed responses, duplicates and unusually long values. Mock tests are useful but do not establish Windows or Rainmeter runtime compatibility.
- Test the skin on the declared Windows/Rainmeter baseline: first load, normal updates, refresh, unload/reload, missing dependencies, and visible layout changes. Review Rainmeter's log for warnings and errors.
- For repeated devices, test zero, one, several, maximum capacity and overflow. Exercise add/remove, reconnect, reordering, changed interface index and stale state. Verify inactive measures stay disabled and do not launch probes.
- For Storage, test multiple disks, multiple volumes, folder mounts, removable drives, unavailable counter instances, and stale/missing capacity. Check disk-wide rates against Windows Performance Monitor.
- For the network skin, also test Ethernet/Wi-Fi/VPN combinations, IPv4-only and dual-stack if available, route changes, endpoint/probe failure, and truncated fields.
- Confirm the UI against the visual guide. Check shared semantic styles, card region/divider requirements, tree connector termination and alignment, and the behavior of optional/hidden regions across relevant DPI settings. Verify no unexpected config writes, reload loops or repeated external processes. Measure real CPU/memory/process activity if a performance claim is being made.
- Update the affected module documentation when its behavior, settings, minimum version or dependencies change. Record untested scenarios explicitly rather than reporting inferred success.

## 9. Reference material

Official Rainmeter documentation is authoritative for configuration and runtime behavior:

- [Rainmeter manual](https://docs.rainmeter.net/manual/)
- [General meter options (MeterStyle / @Inherit)](https://docs.rainmeter.net/manual/meters/general-options/)
- [@Include](https://docs.rainmeter.net/manual/skins/include-option/)
- [@Inherit](https://docs.rainmeter.net/manual/skins/inherit/)
- [Lua scripting](https://docs.rainmeter.net/manual/lua-scripting/)
- [RunCommand](https://docs.rainmeter.net/manual/plugins/runcommand/)
- [Rainmeter releases](https://github.com/rainmeter/rainmeter/releases)

Community source examples of indexed reusable sections, templates and dynamic assignment (as architectural references, not requirements to copy their layouts or persistence mechanisms):

- [Droptop Four — FolderItems1.ini](https://github.com/Droptop-Four/Droptop-Four/blob/main/Droptop/@Resources/Meters/Include/FolderItems1.ini)
- [ModernGadgets — DiskConfig.lua](https://github.com/raiguard/ModernGadgets/blob/master/Skins/ModernGadgets/@Resources/Scripts/DiskConfig.lua)
- [ModernGadgets — disk meter templates](https://github.com/raiguard/ModernGadgets/blob/master/Skins/ModernGadgets/DisksMeter/Templates/Meters.ini)

