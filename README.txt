Techzilla - installation and maintenance

1. Back up your existing Techzilla folder. Copy the repository's skin files
   into Documents\Rainmeter\Skins\Techzilla (or your configured Skins path).
   Keep the suite-level @Resources directory, including Theme.inc and
   Styles.inc. Do not install NetworkAdvanced as a separate root skin.
2. Refresh All in Rainmeter and load the desired modules/variants.
   Load Network or NetworkAdvanced according to your needs; both are retained.
   NetworkAdvanced shows all eligible connected adapters (up to eight).
3. The existing MSI Afterburner plugin must be installed for CPU temperature
   and GPU metrics. Enable CPU temperature, GPU temperature, GPU usage,
   Memory usage (MB/MiB), and Power (W) in Afterburner Settings > Monitoring.
   Configure sensor source names and VRAMTotalMiB in the corresponding INI.
4. NetworkAdvanced uses a short-lived Windows PowerShell 5.1 helper. Review
   downloaded files and, if needed and permitted by your local policy, unblock
   the downloaded ZIP or specific Discover.ps1 file using Windows Properties.
   No global execution-policy change, elevation or persistent process is needed.

All modules use shared Theme.inc and Styles.inc. Edit those files and refresh
   affected skins to change fonts, colors, or common geometry. The former
   Background.png is retained for compatibility but the migrated modules use
   native rounded Shape surfaces. See docs/style-guide.md.

Rainmeter 4.5+ syntax is retained; no new Rainmeter 5.x-only requirement.
The original Illustro/Techzilla attribution and existing skin licensing remain.

Network: HTTPS public IPv4 lookup every 15 minutes. Gateway Ping uses the
   system route to the displayed adapter's selected gateway, not a source-bound
   per-adapter probe. NetworkAdvanced qualifies gateway RTT per adapter.
WiFi: RX/TX values use negotiated PHY speeds, not measured throughput.
   The WiFiStatus measure reports kilobits/s, converted to Mbps.
   On current Windows 11, WiFiStatus may require the desktop-app location
   privacy permission. No advanced wireless plugin or MLO support is added.
Storage: disk usage for configured volumes and aggregate physical-disk
   throughput; no unverified physical disk-to-volume mapping is invented.
Unavailable temperature readings are shown as N/A; unavailable Afterburner
   usage/power sensors may still report zero (verify in Afterburner).

Developer-only: regenerate NetworkAdvanced static adapter sections with
   python tools/generate_adapter_slots.py
   python tools/generate_adapter_slots.py --check
No generator runs at skin load or refresh. For Lua mock tests see tests/.
Windows runtime and visual verification remain necessary.
