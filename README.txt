Techzilla 2.0 - installation

1. Unload Techzilla\Temperature in Rainmeter (it is superseded).
2. Back up your original Techzilla folder, then extract this ZIP into your
   Rainmeter Skins folder, normally Documents\Rainmeter\Skins.
   Existing skins can be overwritten. Delete the old Temperature folder
   if it remains after merging the ZIP. The original Clock is unchanged.
3. In MSI Afterburner, Settings > Monitoring, enable CPU temperature,
   GPU temperature, GPU usage, Memory usage (MB/MiB), and Power (W).
   Do not choose Power percent or Memory controller usage instead.
4. Refresh All in Rainmeter. Load GPU\GPU.ini and the desired Disk variant.
   Keep Clock, System, Network and Wifi loaded; drag into position as needed.

No DLLs or executables are included. Uses the MSIAfterburner.dll you installed
and Rainmeter's built-in measures/plugins. Rainmeter 4.5+ recommended.

GPU source names are editable in GPU\GPU.ini. CPU source is editable in
System\System.ini. The RTX 5070 Ti VRAM capacity is set to 16303 MiB from
your earlier sensor listing. Memory usage is assumed to be MiB and Power W.
If the Afterburner plugin returns zero for an unavailable sensor, usage
and power may show zero; verify against Afterburner. Temperatures <=0 show N/A.

Network: public IP lookup uses the existing checkip.amazonaws.com endpoint
once per 15 minutes. Gateway follows the active IPv4 adapter by default.
If automatic gateway selection fails, set GatewayOverride in Network.ini.
Internet probes target 1.1.1.1; both RTTs update every 5 seconds with a 1-second
timeout. Wi-Fi rates are negotiated PHY speeds, not measured throughput.
Disk rates aggregate all physical disks; drive utilization updates every 30s.

The modified INIs are UTF-16 with BOM for correct degree symbol rendering.
Static configuration checks performed; not runtime-tested on Windows.
Original Illustro/Techzilla styling and license retained (CC BY-NC-SA 3.0).
