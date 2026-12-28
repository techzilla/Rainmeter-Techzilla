Techzilla - installation and maintenance

1. Back up your existing Techzilla folder. Copy the repository's skin files
   into Documents\Rainmeter\Skins\Techzilla (or your configured Skins path).
   Keep the suite-level @Resources directory, including Theme.inc and
   Styles.inc. Unload the former NetworkAdvanced configuration before this
   update; if installing by copying files, remove its obsolete directory after
   backing up. The original Network and NetworkAdvanced are now one module.
2. Refresh All in Rainmeter and load the desired modules/variants.
   Load Network\Network.ini. It shows eligible connected adapters (up to eight).
3. The existing MSI Afterburner plugin must be installed for CPU temperature
   and GPU metrics. Enable CPU temperature, GPU temperature, GPU usage,
   Memory usage (MB/MiB), and Power (W) in Afterburner Settings > Monitoring.
   Configure sensor source names and VRAMTotalMiB in the corresponding INI.
4. Network uses a short-lived Windows PowerShell 5.1 helper. Review
   downloaded files and, if needed and permitted by your local policy, unblock
   the downloaded ZIP or specific Discover.ps1 file using Windows Properties.
   No global execution-policy change, elevation or persistent process is needed.

All modules use shared Theme.inc and Styles.inc. Edit those files and refresh
   affected skins to change fonts, colors, or common geometry. PanelWidth
   in Theme.inc sets the equal width of every panel. The former
   Background.png is retained for compatibility but the migrated modules use
   native rounded Shape surfaces. See docs/style-guide.md.

Rainmeter 4.5+ syntax is retained; no new Rainmeter 5.x-only requirement.
The original Illustro/Techzilla attribution and existing skin licensing remain.

Network: HTTPS public IPv4/IPv6 lookups every 15 minutes. Each adapter with
   a gateway has a Gateway RTT row. IPv4 gateway pings follow the system route
   and are enabled only when that route uses the adapter; unverified or
   IPv6-only routes report N/A. Internet RTT is shown once for the panel.
WiFi: RX/TX values use negotiated PHY speeds, not measured throughput.
   The WiFiStatus measure reports kilobits/s, converted to Mbps.
   On current Windows 11, WiFiStatus may require the desktop-app location
   privacy permission. No advanced wireless plugin or MLO support is added.
Storage: disk usage for configured volumes and aggregate physical-disk
   throughput; no unverified physical disk-to-volume mapping is invented.
Unavailable temperature readings are shown as N/A; unavailable Afterburner
   usage/power sensors may still report zero (verify in Afterburner).

Developer-only: regenerate Network static adapter sections with
   python tools/generate_adapter_slots.py
   python tools/generate_adapter_slots.py --check
No generator runs at skin load or refresh. For Lua mock tests see tests/.
Windows runtime and visual verification remain necessary.
