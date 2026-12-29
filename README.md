# Techzilla

A compact Windows desktop monitoring suite for [Rainmeter](https://www.rainmeter.net/). Techzilla uses shared typography, colors, and panel geometry, with native Rainmeter measures wherever possible.

## Skins

| Component | Information displayed | Default refresh |
| --- | --- | --- |
| [Clock](Clock/Clock.ini) | 24-hour time, weekday, and date in a horizontal layout | 5 s |
| [System](System/System.ini) | CPU utilization and temperature, physical memory and commit utilization | 2 s CPU/temperature; 6 s memory/commit |
| [GPU](GPU/GPU.ini) | GPU utilization, dedicated VRAM utilization, power, and core temperature | 2 s |
| [Storage](Storage/Storage.ini) | Dynamic disk cards, mounted-volume utilization and verified per-disk read/write throughput | 60 s capacity; 2 s throughput |
| [Network](Network/Network.ini) | Public addresses, Internet latency, and dynamic per-adapter cards | 2 s throughput display; 5 s link state/RTT |
| [WiFi](Wifi/Wifi.ini) | SSID, signal quality, and negotiated RX/TX link speeds | 5 s |

There are six components and six loadable INI configurations.

## Requirements

- Windows and Rainmeter 4.5 or later. The suite targets 4.5-compatible syntax, including use with Rainmeter 5.x; local Windows runtime testing is still necessary.
- Windows PowerShell 5.1 for Network and Storage discovery.
- MSI Afterburner and the Rainmeter `MSIAfterburner.dll` plugin for CPU temperature and GPU readings. The plugin is not included in this repository.
- On Windows 11, WiFiStatus may require the **Let desktop apps access your location** privacy permission.

Network, Storage and WiFi use Rainmeter's existing measures and bundled plugins. Discovery needs no persistent helper process or custom plugin, and the development-time generator is not required to run the skins.

## Installation

1. Install Rainmeter and back up any existing Techzilla skin directory.
2. Clone or download this repository into a folder named `Techzilla` inside Rainmeter's configured Skins directory (typically `Documents\Rainmeter\Skins\Techzilla`). The repository root is the skin root: `@Resources`, `Clock`, `Storage`, `GPU`, `Network`, `System`, and `Wifi` must be siblings.
3. If upgrading from NetworkAdvanced or either old Disk configuration, unload those skins first. Remove their obsolete directories after backing them up if upgrading by copying files.
4. In Rainmeter Manage, select **Refresh All**, then load the desired configurations. Use `Network\Network.ini` and `Storage\Storage.ini` for the current dynamic skins.

If Windows blocks the downloaded discovery script, review the files and, where permitted by your local policy, unblock the downloaded ZIP or the specific `@Resources\Discover.ps1` or `@Resources\DiscoverStorage.ps1` file using Windows Properties. Do not change the global execution policy or circumvent managed restrictions.

### Configure hardware-specific settings

- **System:** Enable the CPU temperature sensor in MSI Afterburner **Settings → Monitoring**. Match `CPUDataSource` in `System/System.ini` to its sensor name.
- **GPU:** Enable GPU usage, memory usage, power, and temperature in Afterburner. Match the four sensor source variables in `GPU/GPU.ini` to the names exposed by the plugin. The checked-in VRAM denominator, `VRAMTotalMiB=16303`, is configured for an RTX 5070 Ti; adjust it for your GPU using the same units as the memory-usage sensor.
- **Storage:** Disks and mounted volumes are discovered automatically. Use **Refresh Storage** from the context menu after hardware or mount changes; discovery timing is configurable in `Storage/Storage.ini`.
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

## Storage

Storage shows up to eight OS-visible disk cards, with up to six mounted-volume rows per card. Each disk has a header, its associated volume tree and a read/write activity footer. Capacity updates every 60 seconds; exact named PhysicalDisk counter readings are displayed every two seconds. The read-only Windows storage inventory runs at startup, every five minutes by default, and on manual request. Where disk ownership cannot be established, the volumes appear in a separate **Other volumes** card without a disk activity footer. Unavailable measurements display `N/A`; additional cards or rows are counted explicitly. See the [Storage module README](Storage/README.md) for data ownership, limitations and settings.

## Appearance and customization

Every panel uses the suite-level shared resources:

- [`@Resources/Theme.inc`](@Resources/Theme.inc): fonts, font sizes, weights, colors, panel width, spacing, and geometry.
- [`@Resources/Styles.inc`](@Resources/Styles.inc): reusable semantic meter styles.

The default panel width is 280 pixels. Change `PanelWidth` in the theme to resize the suite consistently. The shared body typography is Segoe UI with regular muted labels and semibold bright values. Primary readings such as the clock time use a larger semantic style. Panels and device cards use native rounded Shape meters; the legacy `Background.png` is retained for compatibility.

Refresh affected skins after editing shared resources.

## Development

- [Visual style guide](docs/style-guide.md): component hierarchy, typography, geometry, property layouts, and presentation standards.
- [Implementation guide](docs/implementation-guide.md): architecture, native measures, dynamic slots, polling, helper contracts, and validation.
- [Network documentation](Network/README.md): adapter selection, data ownership, settings, and limitations.
- [Storage documentation](Storage/README.md): disk/volume association, counter binding, settings, and limitations.
- [Validation documentation](tests/README.md): test instructions and the Windows smoke test boundary.

Network and Storage each use eight reusable card slots defined in generated INI includes. Lua shares small utilities for stable slot assignment, cached native meter updates, and asynchronous discovery scheduling. Each skin owns its data/controller logic and declarative INI presentation. Short-lived PowerShell commands supply inventory that native measures cannot provide. To regenerate the committed includes after changing their generators, run:

```sh
python tools/generate_adapter_slots.py
python tools/generate_storage_slots.py
```

Run the repository checks from the root:

```sh
python tools/generate_adapter_slots.py --check
python tools/generate_storage_slots.py --check
python tests/check_configuration.py
lua tests/network_layout_mock.lua
lua tests/storage_layout_mock.lua
```

Alternatively, run each Lua mock with `luatex --luaonly`. Python and standalone Lua are development dependencies only. Preserve the UTF-16 LE BOM of `@Resources/Layout.lua` and `@Resources/Lua/Storage.lua` for Rainmeter 4.5 Unicode compatibility. Shared Lua utility modules loaded through `dofile` use ASCII.

The static configuration and mocked-controller tests validate the configuration contract and state logic; they do not verify Windows API/plugin behavior or actual Rainmeter rendering. Perform a Windows smoke test after changes.
