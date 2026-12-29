# Storage

One dynamic Storage skin replaces the former one- and two-drive Disk variants. It uses the common panel, card, tree, typography and activity styles. Load `Storage/Storage.ini`; no drive-letter settings are required.

## Display and data ownership

- The cards identify OS-visible disks by Windows disk number, with the model and disk size in the secondary header. Hardware RAID, virtual disks and Storage Spaces can expose logical disks rather than individual physical media.
- The body lists mounted fixed/removable volumes associated through Windows partition access paths. Each volume is displayed once, using its drive letter when available or its first discovered folder mount. Volume usage represents the percentage of total filesystem capacity used; it is not partition size or disk-wide usage.
- Hidden/unmounted recovery partitions and zero-capacity volumes are excluded. Disks with no visible mounted volumes have an explicit empty state.
- If exactly one discovered disk cannot be established, eligible mounted volumes are grouped under Other volumes. This card has no per-disk activity footer. Where Windows cannot expose a folder mount or volume GUID, the volume may be omitted or its capacity unavailable, respectively. Network shares and optical drives are excluded.
- Read/write throughput is disk-wide bytes per second, including hidden volumes and other activity on that disk. The inventory queries the Windows PhysicalDisk counter provider for actual instance names and accepts only one matching numbered instance for each disk. The native UsageMonitor measures use those exact names, never `_Total`, index order, or estimated per-volume rates. Missing/ambiguous instances display N/A. Counter availability can change between snapshots, and a disappearing UsageMonitor instance can transiently look like zero I/O; manual refresh revalidates the mapping.
- Limits are eight cards (including Other volumes if present) and six displayed volumes per card. Additional cards and volumes are counted in the visible notices. Slots are reused by stable identities, not displayed disk numbers.

## Timing and operation

| Data | Source | Default |
| --- | --- | --- |
| Disk/volume inventory and counter names | Windows PowerShell 5.1 Storage cmdlets and CIM performance class | Startup, every 300 s and on request |
| Used capacity | FreeDiskSpace against a validated volume GUID path | 60 s |
| Read/write | UsageMonitor + native Calc for scaling | 2 s display; UsageMonitor maintains its own sampling |
| Layout/controller | Embedded Lua | 2 s; structural changes only when needed |

Choose **Refresh Storage** in the skin context menu to immediately request an inventory after changing disks or mount points. Failed inventories retain existing cards marked stale with live measurements unavailable, retrying after 60 seconds by default. Loss of a previously readable volume also requests rediscovery, subject to cooldown. An inventory with no eligible entities clears the cards. Discovery does not write files or launch a persistent process. No data is sent off-machine by this skin.

Configure polling, row sizing and labels in `Storage.ini`. Slot limits are declared in the development-time generator and emitted as INI variables; do not edit the generated sections by hand. To change limits, adjust `tools/generate_storage_slots.py` and regenerate the includes. Theme/geometry reside in `@Resources/Theme.inc` and semantic styles in `@Resources/Styles.inc`.

## Implementation and troubleshooting

`@Resources/DiscoverStorage.ps1` obtains inventory in one read-only snapshot and emits the versioned tab-separated STORAGE1 protocol. `@Resources/Lua/Storage.lua` validates it, reuses the named INI slots and binds native measures. Shared utility modules handle slot reuse, meter caching and scheduling. The UTF-16 LE BOM of the controller is required for Unicode compatibility with Rainmeter 4.5; shared ASCII utility modules are loaded through Lua's dofile.

To inspect discovery from the installed skin root, run the reviewed local script under the applicable PowerShell execution policy:

```powershell
powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File .\@Resources\DiscoverStorage.ps1
```

A complete response begins with STORAGE1 and ends with END; an ERROR record indicates failure. If Windows blocks a downloaded script, review and unblock that specific file where permitted by local policy. Do not change the global execution policy. The static configuration and Lua mock tests cannot verify Windows storage-provider access, performance-counter availability, GUID capacity reads, or rendered Rainmeter layout; these need a Windows smoke test.
