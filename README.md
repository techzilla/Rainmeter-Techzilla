# Techzilla

A compact Windows desktop monitoring suite for [Rainmeter](https://www.rainmeter.net/). Techzilla uses shared typography, colors, and panel geometry, with native Rainmeter measures wherever possible.

## Skins

| Component | Information displayed | Default refresh |
| --- | --- | --- |
| [Clock](Clock/Clock.ini) | 24-hour time, weekday, and date in a horizontal layout | 5 s |
| [System](System/System.ini) | CPU utilization and temperature, physical memory and commit utilization | 2 s CPU/temperature; 6 s memory/commit |
| [GPU](GPU/GPU.ini) | GPU utilization, dedicated VRAM utilization, power, and core temperature | 2 s |
| Storage ([one drive](Disk/1%20Disk.ini), [two drives](Disk/2%20Disks.ini)) | Capacity utilization of configured volumes and aggregate physical disk read/write throughput | 60 s capacity; 2 s throughput |
| [Network](Network/Network.ini) | Public addresses, Internet latency, and dynamic per-adapter cards | 2 s throughput display; 5 s link state/RTT |
| [WiFi](Wifi/Wifi.ini) | SSID, signal quality, and negotiated RX/TX link speeds | 5 s |

There are six components and seven loadable INI configurations. The two Storage configurations are alternatives.

## Requirements

- Windows and Rainmeter 4.5 or later. The suite targets 4.5-compatible syntax, including use with Rainmeter 5.x; local Windows runtime testing is still necessary.
- Windows PowerShell 5.1 for Network adapter discovery.
- MSI Afterburner and the Rainmeter `MSIAfterburner.dll` plugin for CPU temperature and GPU readings. The plugin is not included in this repository.
- On Windows 11, WiFiStatus may require the **Let desktop apps access your location** privacy permission.

Network and WiFi use Rainmeter's existing measures and bundled plugins. Network discovery needs no elevation or persistent helper process, and the development-time generator is not required to run the skins.

## Installation

1. Install Rainmeter and back up any existing Techzilla skin directory.
2. Clone or download this repository into a folder named `Techzilla` inside Rainmeter's configured Skins directory (typically `Documents\Rainmeter\Skins\Techzilla`). The repository root is the skin root: `@Resources`, `Clock`, `Disk`, `GPU`, `Network`, `System`, and `Wifi` must be siblings.
3. If upgrading from the old NetworkAdvanced configuration, unload it first. Remove its obsolete directory after backing it up if upgrading by copying files.
4. In Rainmeter Manage, select **Refresh All**, then load the desired configurations. Use `Network\Network.ini` for the current network skin.

If Windows blocks the downloaded discovery script, review the files and, where permitted by your local policy, unblock the downloaded ZIP or the specific `@Resources\Discover.ps1` file using Windows Properties. Do not change the global execution policy or circumvent managed restrictions.

### Configure hardware-specific settings

- **System:** Enable the CPU temperature sensor in MSI Afterburner **Settings → Monitoring**. Match `CPUDataSource` in `System/System.ini` to its sensor name.
- **GPU:** Enable GPU usage, memory usage, power, and temperature in Afterburner. Match the four sensor source variables in `GPU/GPU.ini` to the names exposed by the plugin. The checked-in VRAM denominator, `VRAMTotalMiB=16303`, is configured for an RTX 5070 Ti; adjust it for your GPU using the same units as the memory-usage sensor.
- **Storage:** Set `disk1` and (for the two-drive variant) `disk2` to the desired Windows drive letters. The defaults are C: and D:.
- **Network:** Edit the variables in `Network/Network.ini` to change the Internet ping target, discovery intervals, and adapter filters. Use **Refresh Interfaces** from the skin's context menu to request a new inventory.

Missing temperature readings display `N/A`. Unavailable Afterburner usage/power readings may still appear as zero; confirm that the relevant sensors are available.

## Network and Wi-Fi

Network shows externally observed public IPv4/IPv6 addresses and Internet RTT at panel level, followed by cards for up to eight eligible connected interfaces. Each card groups local and gateway addresses, shows the MAC address and Ethernet link speed where applicable, includes qualified gateway RTT, and displays upload/download throughput. Complete IP addresses are shown on separate lines and wrap when necessary. Address limits and additional-interface/address counts are documented in the [Network module README](Network/README.md).

- Native traffic counters sample once per second, with a two-second rolling average and display refresh.
- Native interface state and ICMP probes update every five seconds.
- The read-only PowerShell inventory runs at startup, every five minutes by default, after monitored changes, and on manual request. It does not rewrite skin files.
- Public IP lookups use HTTPS every 15 minutes. They reflect the route's externally observed egress address, which may be affected by NAT or a VPN. Local inventory is not submitted to the lookup services.
- Gateway RTT is available only for an eligible IPv4 route verified to use that adapter. Unverified and IPv6-only gateway routes display `N/A`; actual probe timeouts display `Timeout`.
- Per-adapter throughput includes LAN and WAN traffic. VPN and physical-adapter counters may overlap and should not be summed.

WiFi remains a separate module. It displays negotiated RX/TX link rates, not measured traffic throughput, using SI units that scale automatically (for example, `866.7 Mbps` or `1.2 Gbps`). Advanced wireless band, channel, BSSID, and MLO reporting are not currently implemented.

## Appearance and customization

Every panel uses the suite-level shared resources:

- [`@Resources/Theme.inc`](@Resources/Theme.inc): fonts, font sizes, weights, colors, panel width, spacing, and geometry.
- [`@Resources/Styles.inc`](@Resources/Styles.inc): reusable semantic meter styles.

The default panel width is 280 pixels. Change `PanelWidth` in the theme to resize the suite consistently. The shared body typography is Segoe UI with regular muted labels and semibold bright values. Primary readings such as the clock time use a larger semantic style. Panels and adapter cards use native rounded Shape meters; the legacy `Background.png` is retained for compatibility.

Refresh affected skins after editing shared resources.

## Development

- [Visual style guide](docs/style-guide.md): component hierarchy, typography, geometry, property layouts, and presentation standards.
- [Implementation guide](docs/implementation-guide.md): architecture, native measures, dynamic slots, polling, helper contracts, and validation.
- [Network documentation](Network/README.md): adapter selection, data ownership, settings, and limitations.
- [Validation documentation](tests/README.md): test instructions and the Windows smoke test boundary.

The Network module uses eight reusable adapter slots defined in generated INI includes. Lua supplies dynamic layout state in-process; a short-lived PowerShell command supplies inventory that native measures cannot provide. To regenerate the committed adapter includes after changing their generator, run:

```sh
python tools/generate_adapter_slots.py
```

Run the repository checks from the root:

```sh
python tools/generate_adapter_slots.py --check
python tests/check_configuration.py
lua tests/network_layout_mock.lua
```

Alternatively, run the Lua mock with `luatex --luaonly tests/network_layout_mock.lua`. Python and standalone Lua are development dependencies only. Preserve the UTF-16 LE BOM of `@Resources/Layout.lua` for Rainmeter 4.5 Unicode compatibility.

The static configuration and mocked-controller tests validate the configuration contract and state logic; they do not verify Windows API/plugin behavior or actual Rainmeter rendering. Perform a Windows smoke test after changes.

## Attribution

Early versions of Techzilla incorporated Illustro skin files. The current suite has its own visual design, shared styles, and implementation architecture. Historical author attribution to poiru and Creative Commons BY-NC-SA 3.0 metadata are retained in the relevant skin files. See the individual skin files for their existing attribution and license declarations.
