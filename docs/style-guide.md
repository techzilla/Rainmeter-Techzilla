# Techzilla visual style guide

This guide defines the visual language for new skins and meaningful refactors in the Techzilla suite. Techzilla is a compact desktop monitoring suite derived from Illustro: readable at a glance, information-dense, understated, and consistent across modules. Existing skins do not need to be rewritten solely to comply with this guide.

For code organization, dynamic layouts and data collection, see [Implementation guide](implementation-guide.md).

## 1. Design principles

- Display useful system information directly. Every visible label, icon, divider and status should serve a purpose.
- Keep the original compact, dark, neutral appearance. Avoid dashboard ornamentation, gratuitous badges, oversized headings, gradients and unnecessary charts.
- Use consistent hierarchy, alignment, typography and spacing across the suite. Visual emphasis should reflect the importance of information, not the complexity of its implementation.
- Make the default view useful without hovering, clicking, scrolling, switching between views or opening another skin. Related instances should appear together when their number is manageable.
- Keep each module focused on its domain. Avoid presenting the same metric in multiple places unless there is a clear distinct use for it.

## 2. Typography and color

Use Segoe UI as the default typeface. Enable antialiasing and accurate text rendering. A module title is centered, uppercase and bold; labels are left-aligned and values are right-aligned. Use normal casing for labels, device names and values. Keep names supplied by Windows intact, including spaces and numeric suffixes.

The following values are the starting palette, drawn from the existing skins and NetworkAdvanced prototype. Colors are Rainmeter RGB/RGBA values; sizes are Rainmeter font sizes. Centralize shared tokens rather than choosing new colors in every skin.

| Token | Default | Use |
| --- | --- | --- |
| FontName | Segoe UI | All ordinary text |
| TextSize | 10 | Standard labels and values |
| TitleSize | 10 | Compact, uppercase module title |
| TextColor | 255,255,255,205 | Legacy primary text |
| CardTextColor | 255,255,255,220 | Primary text on card-style modules |
| MutedColor | 199,200,205,225 | Secondary information and descriptions |
| SurfaceColor | 33,33,35,245 | Card-style module background |
| CardColor | 45,46,49,248 | Subtle elevated device surface |
| DividerColor | 255,255,255,24 | Subtle separators |
| UploadColor | 232,184,121,255 | Upload |
| DownloadColor | 137,200,170,255 | Download |

Retain the existing light text shadow on Illustro-style modules where it improves legibility. Cards can use a restrained lighter secondary text style. Reserve accent colors for meaningful data and state; do not assign arbitrary colors to devices. Never communicate direction or an important status solely by color.

## 3. Layout and dimensions

### Compact modules

Use the familiar Illustro layout for a simple group of metrics (System, GPU, Clock, WiFi and fixed Storage variants).

- Use the existing shared `#@#Background.png` where appropriate.
- Preserve the common content geometry: left edge at 10, right-aligned value edge at 200, nominal module center at 100, title at Y=10, first ordinary row at Y=40, and 20-pixel row pitch.
- Keep common rows aligned across modules. Use relative positioning and shared dimensions instead of unrelated per-meter adjustments.
- Keep the title visually separate from the data. Add separators only when they clarify a real distinction.

These are the existing compact-module coordinates, not a requirement to force all future content into a narrow panel.

### Repeated-instance modules

When the subject contains a variable number of related entities, use a single module with vertically stacked cards. NetworkAdvanced is the reference use case. A device is a card, not a separate skin, tab or selectable page.

- Use one overall module title and, when needed, a small group of module-wide values before the cards.
- Use a consistent card width and inner padding. The current NetworkAdvanced prototype uses a 280-pixel panel, 8-pixel card inset, content edges 20 and 260, a 9-pixel panel radius and an 8-pixel card radius. Treat these as starting defaults for card-based layouts rather than a mandated width for compact skins.
- Each card begins with the device's real name, optionally a small functional device-type icon, and a quieter hardware description if useful.
- Present device characteristics as ordinary left-label / right-value rows. Keep live activity values together at the bottom when a card combines identity, configuration and activity.
- Separate the header, data and activity only with subtle lines or spacing. Do not nest decorative cards inside cards.
- Use the same ordering of equivalent rows across devices. Omit irrelevant rows and collapse the space; do not fill each card with empty placeholders.
- Let height grow or shrink with the number of active cards and rows. Keep widths and alignments stable. Do not leave gaps for unused slots.
- Keep the visible device identity stable across refreshes; use the actual Windows alias, not internal slot names or fabricated interface numbering.

Choose the simplest of these two patterns that meets the information requirements. A suite-wide redesign, width change or new visual language should be a deliberate design decision.

## 4. Values and information density

- Use familiar technical labels (CPU Usage, GPU Temp, IPv4, MAC, Gateway RTT, Link Speed). Avoid redundant words and unexplained internal abbreviations.
- Use consistent display units: integer percentages for utilization, °C for temperature, W for power, ms for RTT, Mbps/Gbps for negotiated link speeds and B/s, KB/s, MB/s or GB/s for measured throughput. Use SI decimal scaling for those throughput units; label binary quantities explicitly where applicable.
- Keep precision appropriate: normally whole percentages and RTT, one decimal for scaled throughput, and enough precision to distinguish negotiated speeds. Do not show spurious precision.
- Treat zero as a valid value where appropriate. Use `N/A` for unavailable/unsupported data, `Timeout` for an attempted probe that times out, and `Disconnected` for an actual disconnected state. During initialization, use a brief placeholder or status rather than a fabricated value.
- Do not confuse measured throughput with negotiated link capacity, or link state with Internet reachability.
- Show full values whenever they fit. Preserve complete IPv4 and MAC addresses on suitable layouts. Long IPv6 addresses and device descriptions may be shortened with an ellipsis when necessary; retain the underlying full value.
- Check the longest credible labels, values, adapter names and addresses at the chosen width. Avoid overlap, unintended clipping and values changing the horizontal alignment every update.

## 5. Interaction and tooltips

The skin is primarily a passive display. Essential information must be visible.

- Tooltips are for recovering the full text of a visibly truncated value only, such as a long IPv6 address, an IPv6 gateway or a clipped device description.
- Do not repeat a visible value, explain an obvious metric, announce the refresh interval, describe the collection mechanism, or use tooltips as a hidden inventory or diagnostics panel.
- No tooltip on an IPv4 address, MAC, speed or other value that already fits. Do not attach unrelated DNS servers, interface indexes, GUIDs or additional addresses to a device description tooltip.
- Attach an allowed tooltip to its specific truncated value. A tooltip is not a substitute for deciding whether information belongs on the skin.
- Put infrequent operational actions in the Rainmeter context menu with clear labels (for example, Refresh Interfaces). Do not make the title a hidden refresh button.
- Existing useful direct actions, such as opening a drive or Task Manager, may be retained where appropriate; avoid adding invisible actions simply because a meter can receive clicks.

## 6. Network example

The agreed NetworkAdvanced hierarchy is an example of how these rules apply:

```text
                    NETWORK
Public IPv4                     192.0.2.10
Public IPv6                   2001:db8::…
Internet RTT                         12 ms

  [icon] Ethernet 2
         Adapter description
  ----------------------------------------
  Link Speed                        2.5 Gbps
  IPv4                           192.168.1.20
  IPv6                         2001:db8::…
  MAC                       02:00:00:00:00:01
  Gateway                        192.168.1.1
  Gateway RTT                           1 ms
  ----------------------------------------
       Upload               Download
      24.1 KB/s             3.8 MB/s
```

The upload and download labels and their larger values use their respective accent colors. Additional connected interfaces use the same card pattern. Ethernet link speed belongs in a characteristic row; wireless PHY and negotiated Wi-Fi link rates belong in the WiFi module. The example is conceptual, with illustrative addresses rather than pixel-exact artwork.

## 7. Review checklist

Before accepting a new or revised skin:

- Does it look like part of Techzilla alongside the existing modules?
- Is each displayed item useful, correctly labeled and assigned to the right module?
- Are text, edges, rows, dividers and accents consistent?
- Does the layout remain legible with real devices, long values and changing instance counts?
- Are unavailable data and failures represented accurately?
- Is every tooltip limited to the full text of a truncated value?
- Can the user get the ordinary information without interacting with the skin?

