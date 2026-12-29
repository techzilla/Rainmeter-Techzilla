# Techzilla visual style guide

This guide defines the visual language for new skins and meaningful refactors in the Techzilla suite. Techzilla is a compact desktop monitoring suite with its own visual language: readable at a glance, information-dense, understated, and consistent across modules. Existing skins do not need to be rewritten solely to comply with this guide.

For code organization, dynamic layouts and data collection, see [Implementation guide](implementation-guide.md).

## 1. Design principles

- Display useful system information directly. Every visible label, icon, divider and status should serve a purpose.
- Keep the original compact, dark, neutral appearance. Avoid dashboard ornamentation, gratuitous badges, oversized headings, gradients and unnecessary charts.
- Use consistent hierarchy, alignment, typography and spacing across the suite. Visual emphasis should reflect the importance of information, not the complexity of its implementation.
- Make the default view useful without hovering, clicking, scrolling, switching between views or opening another skin. Related instances should appear together when their number is manageable.
- Keep each module focused on its domain. Avoid presenting the same metric in multiple places unless there is a clear distinct use for it.

## 2. UI component model

The logical component hierarchy and its visual presentation are separate. A skin is a root panel; the content inside it is composed of containers, layout primitives and content elements. Rainmeter's INI does not need to represent this hierarchy with literal nested sections.

| Component | Classification | Responsibility |
| --- | --- | --- |
| Panel | Root container | An entire independently loadable skin |
| Card | Visual container | A distinct, independently identifiable entity |
| Tree | Hierarchical layout | Actual parent–child relationships |
| Group | Logical container | Organizes related content without a visual surface |
| Row | Layout | Arranges related elements horizontally |
| Column | Layout | Arranges related elements vertically |
| Header | Content region | Identifies its parent panel or card |
| Label / value | Content | Identifies a property and displays its data |
| Icon | Content | Communicates meaningful identity or state |
| Divider | Visual primitive | Separates defined regions |
| Bar / graph | Visualization | Represents data when a visual adds value |

A metric is a composition of content (normally a label and a value, optionally a visualization). A section is a logical group, not another distinct container type. Groups have no independent background, border or mandatory title. They may use spacing or a meaningful heading if it clarifies the information or removes repetitive row labels.

### Composition

```text
Panel
├── Header
└── Body
    ├── Group (panel-wide values, if applicable)
    │   └── Row → Label + Value
    ├── Card
    │   ├── Header
    │   ├── Divider
    │   ├── Body
    │   │   ├── Group → Rows
    │   │   └── Tree → Nodes (if applicable)
    │   └── Footer (optional, preceded by Divider)
    └── Card ...
```

The ordinary compositions are Panel → Group, Panel → Card, Panel → Tree and Card → Tree. Avoid tree nodes containing cards, and cards containing other cards; both introduce visual boundaries that compete with the parent structure. Deeper tree relationships are additional node levels within the same tree rather than separate visual trees within trees.

Choose a flat group for a simple collection of metrics, multiple groups for related sets of measurements, cards for independent devices, and a tree for genuine relationships. Do not add a card or a tree just to decorate unrelated rows.

## 3. Typography and color

Use Segoe UI as the default typeface. Enable antialiasing and accurate text rendering. Case, alignment and emphasis are properties of semantic roles, not individual module preferences.

| Role | Shared style | Starting font size | Treatment |
| --- | --- | --- | --- |
| Panel title (H1) | styleH1 | 10 | Centered, uppercase, bold |
| Card/node/group title (H2) | styleH2 | 10 | Left-aligned, natural case, bold |
| Label / key | styleLabel | 10 | Regular (400), muted label color, left-aligned |
| Property value | styleValue | 10 | Semibold (600), bright value color; right-aligned inline, left-aligned when stacked |
| Subtitle / secondary text | styleSecondary | 9 | Muted, left-aligned |
| Emphasized metric | styleMetric | 14 | Bold, larger value, with meaningful regular-weight label and unit |
| Primary display | stylePrimaryDisplay | 24 | Semibold (600), bright value, for a dominant reading such as the time |

A card title retains the device's actual name and casing. A tree's child node label uses the normal body role unless it is a heading in its own right. A group heading is optional and must provide context. Keys and ordinary values share the same typeface and size; their distinct weights and contrast make the relationship immediately recognizable. Reserve bold for headings and emphasized metrics. Existing compact-module typography and shadows may be retained until that module is intentionally restyled; a primary display can replace the conventional title when the main reading identifies the component itself. The Clock uses a horizontal composition with the enlarged time at left and the weekday above the date at right; these are contextual peers, not key/value properties.

Shared defaults are drawn from the existing skins and Network prototype. Colors are Rainmeter RGB/RGBA values. Font sizes are Rainmeter font-size values, geometry is in logical skin units. These are initial design tokens, not a claim of pixel-perfect validation across Windows DPI settings.

| Token | Starting value | Use |
| --- | --- | --- |
| FontName | Segoe UI | Main typeface |
| FontSizeH1 | 10 | Panel title |
| FontSizeH2 | 10 | Secondary heading |
| FontSizeBody | 10 | Label and value |
| FontSizeSmall | 9 | Subtitle and secondary text |
| FontSizeMetric | 14 | Emphasized value |
| FontSizePrimaryDisplay | 24 | Dominant primary display |
| FontWeightLabel | 400 | Regular property and metric labels |
| FontWeightValue | 600 | Semibold property values |
| ColorText | 255,255,255,220 | Primary headings and ordinary foreground |
| ColorLabel | 174,176,182,255 | Muted property keys |
| ColorValue | 255,255,255,255 | Bright property values |
| ColorLegacyText | 255,255,255,205 | Existing compact skins during migration |
| ColorMuted | 199,200,205,225 | Secondary information |
| ColorBackground | 33,33,35,245 | Panel surface |
| ColorCard | 45,46,49,248 | Device card surface |
| ColorDivider | 255,255,255,24 | Region divider |
| ColorTreeConnector | 255,255,255,48 | Tree relationship lines |
| ColorUpload | 232,184,121,255 | Upload |
| ColorDownload | 137,200,170,255 | Download |

Reserve accent colors for meaningful data and state, not decoration. Never communicate direction or important status solely through color. Primary labels and values must both remain readable on the chosen surface. Muted keys and brighter values reinforce the weight distinction; secondary descriptions remain visually subordinate.

## 4. Panel, card and tree standards

### Panel

The panel is the root surface for one loadable skin. It has a header and a body. The default header is a single centered uppercase title, except for purpose-driven primary displays such as Clock, described above. Use vertical spacing to separate panel title and body; **do not add a panel-header divider by default**. Mandatory internal dividers are a distinguishing feature of cards, not a requirement for every panel or group.

Compact skins use the shared Techzilla panel geometry and native rounded Shape surfaces. The legacy `#@#Background.png` is retained for compatibility, rather than used as the standard panel background. A single panel may contain multiple vertically arranged groups, cards or a tree. Panel-wide measurements precede instance-level measurements. Do not turn each detected device into its own independent skin, tab or page when multiple devices can be shown together.

Keep a stable panel width, allow height to grow or shrink with content, and omit space for hidden rows and inactive instances. All panels use the same shared `PanelWidth` token so the suite aligns vertically. Change the suite-wide width in Theme.inc and refresh all skins; individual modules must not override it.

### Card

Every card has a standard anatomy:

| Region or boundary | Requirement | Purpose |
| --- | --- | --- |
| Header | Required | Entity identity; optional functional icon and secondary description |
| Header/body divider | Required | Separates identity from content |
| Body | Required | Ordinary property rows, groups, measurements and/or a tree |
| Body/footer divider | Required if a footer exists | Separates body content from footer |
| Footer | Optional | Summarized or emphasized activity metrics |

A card uses the shared surface, corner radius, inset, padding and typography. All cards within a panel share the same width and content edges. The card header shows the real device name, not a generated slot number. Use equivalent row order across comparable entities and omit irrelevant rows instead of leaving empty placeholders.

Dividers are a one-logical-unit horizontal line inset to the card's content edges, using the shared divider color and spacing. Do not add arbitrary dividers within a card body; use groups and spacing first. Do not insert a divider between adjacent cards; use the card gap. If a footer is absent, its divider and space are also absent.

### Tree

Use a tree when the underlying data genuinely has parent–child relationships, such as a physical disk with its known associated volumes or a wireless adapter with MLO links. Establish relationships from actual data rather than inferring them from naming or order. A flat list of independently identifiable devices can be shown as cards instead.

- Trees can be the body of a panel or part of a card body.
- Align root nodes to the container's content edge. Indent each child by one shared indentation step.
- Use subtle, solid, one-logical-unit branch connectors: a vertical continuation line with horizontal elbows to child nodes, stopping at the final sibling. Do not use box-drawing glyphs as a substitute for aligned visual connectors in the actual skin.
- Align labels to their node depth and values to the common right edge. Keep value columns stable regardless of node depth; avoid a new value column for every branch.
- Use consistent row spacing and readable node identity. Avoid excessive levels, redundant parent labels and unnecessary icons.
- Keep nodes expanded by default. Do not hide essential monitoring data in collapsed branches or require interaction to view an ordinary hierarchy.
- Omit branches with no relevant children and avoid empty connector lines.

For example:

```text
                  STORAGE

  Samsung 990 Pro
  2 TB · NVMe
  --------------------------------
  ├── C: System                62%
  └── D: Data                  34%

  Crucial MX500
  1 TB · SATA
  --------------------------------
  └── E: Backup                81%
```

Each disk is a card; the associated volumes are child nodes. The horizontal divider is required even when the card body is a tree. This example assumes the volume-to-disk relationships are known.

### Shared geometry

Use named geometry tokens. The default width preserves the approved Network appearance while aligning all panel edges. The new spacing/indentation defaults are starting values to be checked together at implementation time, not new requirements for an immediate legacy migration.

| Token | Starting value (logical units) | Purpose |
| --- | ---: | --- |
| PanelWidth | 280 | Common panel width across every skin |
| PanelRadius | 9 | Rounded panel surface |
| PanelPadding | 10 | Compact content inset |
| PanelTitleY | 10 | Title top position |
| PanelBodyY | 40 | First ordinary compact body row |
| RowHeight | 20 | Standard row pitch |
| GroupGap | 6 | Separation between logical groups |
| CardInset | 8 | Card edge inset from panel |
| CardPadding | 12 | Card content inset from card edge |
| CardRadius | 8 | Card corner radius |
| CardGap | 8 | Separation between cards |
| DividerThickness | 1 | Region-separating rule |
| DividerGap | 6 | Space before and after divider |
| TreeIndent | 14 | Indentation per depth |
| TreeConnectorThickness | 1 | Branch connector stroke |

At the default 280-unit width, compact content edges are 10 and 270; card content edges are 20 and 260. Conventional panel titles are centered at 140; purpose-driven primary displays can use another alignment. Calculate edges and positions from the common width and the applicable padding. Use the shared row pitch and stretch/allocate space when a larger font requires it. Do not reduce font sizes to fit unbounded text; use the truncation policy in the next section.

## 5. Values and information density

### Property layouts

- **Inline:** left-aligned key and right-aligned value on one row. Use for values that comfortably fit, such as MAC, RTT and link speed.
- **Stacked:** key above a left-aligned, full-width value. Use the same semantic styles, typeface, font size and weights as an inline property. Allocate additional lines when necessary, rather than squeezing long technical identifiers into the right column. Wrap long identifiers at sensible boundaries, preserving every character. Fully visible wrapped values do not receive tooltips.
- **Grouped values:** one purpose label above a left-aligned, full-width list of related values. Use when the values form a natural set rather than repeating labels per item. Network uses Public addresses, Local addresses and Gateway addresses, with IPv4 first and IPv6 next; their formats identify the protocol. Give each address its own line and wrap a long address at a balanced colon boundary when practical, preserving any scope identifier. Separate groups and the ordinary inline properties with the shared GroupGap, without extra dividers or containers. Omit empty local/gateway groups; show N/A when neither public address is available.
- Keep ordinary scalar properties inline. A stacked property or grouped list is a layout primitive, not a card or additional visual container.

### Formatting

- Use familiar technical labels (CPU Usage, GPU Temp, IPv4, MAC, Gateway RTT, Link Speed). Avoid redundant words and unexplained internal abbreviations.
- Use consistent display units: integer percentages for utilization, °C for temperature, W for power, ms for RTT, Mbps/Gbps for negotiated link speeds and B/s, KB/s, MB/s or GB/s for measured throughput. Use SI decimal scaling for those throughput units; label binary quantities explicitly where applicable.
- Keep precision appropriate: normally whole percentages and RTT, one decimal for scaled throughput, and enough precision to distinguish negotiated speeds. Do not show spurious precision.
- Treat zero as a valid value where appropriate. Use `N/A` for unavailable/unsupported data, `Timeout` for an attempted probe that times out, and `Disconnected` for an actual disconnected state. During initialization, use a brief placeholder or status rather than a fabricated value.
- Do not confuse measured throughput with negotiated link capacity, or link state with Internet reachability.
- Preserve complete IPv4, IPv6 and MAC addresses on suitable layouts. Use full-width address groups for IP addresses, allowing wrapping. Device descriptions and other genuinely constrained text may be shortened with an ellipsis when necessary; retain the underlying full value.
- Check the longest credible labels, values, adapter names and addresses at the chosen width. Avoid overlap, unintended clipping and values changing the horizontal alignment every update.

## 6. Interaction and tooltips

The skin is primarily a passive display. Essential information must be visible.

- Tooltips are for recovering the full text of a visibly truncated value only, such as a clipped device description or unusually long inline value.
- Do not repeat a visible value, explain an obvious metric, announce the refresh interval, describe the collection mechanism, or use tooltips as a hidden inventory or diagnostics panel.
- No tooltip on an IPv4 address, MAC, speed or other value that already fits. Do not attach unrelated DNS servers, interface indexes, GUIDs or additional addresses to a device description tooltip.
- Attach an allowed tooltip to its specific truncated value. A tooltip is not a substitute for deciding whether information belongs on the skin.
- Put infrequent operational actions in the Rainmeter context menu with clear labels (for example, Refresh Interfaces). Do not make the title a hidden refresh button.
- Existing useful direct actions, such as opening a drive or Task Manager, may be retained where appropriate; avoid adding invisible actions simply because a meter can receive clicks.

## 7. Network example

The card anatomy applies directly to the agreed Network hierarchy:

```text
                    NETWORK
Public addresses
192.0.2.10
2001:db8:1234:5678:a1b2:c3d4:e5f6:7890

Internet RTT                         12 ms

  [icon] Ethernet 2
         Adapter description
  ----------------------------------------
  Local addresses
  192.168.1.20
  2001:db8:1234:5678:906e:c8da:573a:6acc

  Gateway addresses
  192.168.1.1
  fe80::1%17

  MAC                       02:00:00:00:00:01
  Link Speed                        2.5 Gbps
  Gateway RTT                           1 ms
  ----------------------------------------
       Upload               Download
      24.1 KB/s             3.8 MB/s
```

The address group labels are regular and muted, and values are semibold and bright. The upload and download labels and their larger values use their respective accent colors. Additional connected interfaces use the same card pattern. Ethernet link speed belongs in a characteristic row; wireless PHY and negotiated Wi-Fi link rates belong in the WiFi module. The example is conceptual, with illustrative addresses rather than pixel-exact artwork.

## 8. Review checklist

Before accepting a new or revised skin:

- Does it look like part of Techzilla alongside the existing modules?
- Is each displayed item useful, correctly labeled and assigned to the right module?
- Are text styles, edges, rows, tree connectors, card dividers and accents consistent with the shared definitions?
- Are groups logical rather than additional visual containers? Do cards and trees represent actual entities and relationships?
- Does each card have its required header/body divider and, where applicable, its footer divider? Is the panel header separated by spacing?
- Does the layout remain legible with real devices, long values and changing instance counts?
- Are unavailable data and failures represented accurately?
- Is every tooltip limited to the full text of a truncated value?
- Can the user get the ordinary information without interacting with the skin?

