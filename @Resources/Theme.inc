; Techzilla shared design tokens. Refresh affected skins after editing.
[Variables]
FontName=Segoe UI
FontSizeH1=10
FontSizeH2=10
FontSizeBody=10
FontSizeSmall=9
FontSizeMetric=14
FontSizePrimaryDisplay=24
FontWeightLabel=400
FontWeightValue=600
ColorText=255,255,255,220
ColorLabel=174,176,182,255
ColorValue=255,255,255,255
ColorLegacyText=255,255,255,205
ColorMuted=199,200,205,225
ColorBackground=33,33,35,245
ColorCard=45,46,49,248
ColorDivider=255,255,255,24
ColorTreeConnector=255,255,255,48
ColorUpload=232,184,121,255
ColorDownload=137,200,170,255
; One width for every skin (logical units).
PanelWidth=280
PanelRadius=9
PanelPadding=10
PanelTitleY=10
PanelBodyY=40
RowHeight=20
GroupGap=6
CardInset=8
CardPadding=12
CardRadius=8
CardGap=8
DividerThickness=1
DividerGap=6
TreeIndent=14
TreeConnectorThickness=1
; Additional layout dimensions shared by components.
RowColumnGap=6
CompactLabelWidth=106
CardLabelWidth=92
CardHeaderHeight=46
CardFooterHeight=46
CardIconWidth=22

; Shared card geometry (used by both generated INI sections and Lua).
CardWidth=(#PanelWidth#-2*#CardInset#)
CardLeft=(#CardInset#+#CardPadding#)
CardRight=(#PanelWidth#-#CardInset#-#CardPadding#)
CardContentWidth=(#PanelWidth#-2*(#CardInset#+#CardPadding#))
CardValueWidth=(#CardContentWidth#-#CardLabelWidth#-#RowColumnGap#)
CardTitleWidth=(#CardContentWidth#-#CardIconWidth#)
GlobalContentWidth=(#PanelWidth#-2*#PanelPadding#)
GlobalValueWidth=(#GlobalContentWidth#-#CompactLabelWidth#-#RowColumnGap#)
CardBodyOffset=(#CardHeaderHeight#+#DividerThickness#+#DividerGap#)
CardFixedHeight=(#CardHeaderHeight#+2*#DividerThickness#+3*#DividerGap#+#CardFooterHeight#)
CardNoFooterHeight=(#CardBodyOffset#+#DividerGap#)
