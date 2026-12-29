#!/usr/bin/env python3
"""Static checks of all committed Rainmeter INIs, using their declared includes.

This is not a Rainmeter parser or renderer. It checks section/reference integrity
and the suite's core style/adapter-slot contract.
"""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
SECTION = re.compile(r"^\[([^\]]+)\]$")
VARIABLE = re.compile(r"#([^#\r\n]+)#")

def raw_sections(path):
    section, opts = None, {}
    for line in path.read_text(encoding="utf-8-sig").splitlines():
        line = line.strip()
        m = SECTION.fullmatch(line)
        if m:
            if section is not None:
                yield section, opts
            section, opts = m[1], {}
        elif section is not None and line and not line.startswith(";") and "=" in line:
            k,v = line.split("=",1)
            assert k.lower() not in opts, (path,section,k)
            opts[k.lower()] = v
    if section is not None:
        yield section, opts

def expanded(path, active, skin_path):
    assert path not in active, f"Recursive include {path}"
    for name, opts in raw_sections(path):
        yield name, {k:v for k,v in opts.items() if not k.startswith("@include")}
        for k,v in opts.items():
            if k.startswith("@include"):
                rel=v.replace("#@#",str(ROOT / "@Resources")+"/").replace("#CURRENTPATH#",str(skin_path)+"/")
                inc=Path(rel.replace("\\","/"))
                assert inc.is_file(), (path,name,inc)
                yield from expanded(inc, active|{path}, skin_path)

def check(path):
    sections={}
    for name,opts in expanded(path,set(),path.parent):
        key=name.lower()
        if key in sections:
            assert key=="variables",(path,name)
            sections[key].update(opts)
        else: sections[key]=opts
    variables=sections["variables"]
    base=sections["rainmeter"]["update"]
    if base.startswith("#") and base.endswith("#"):
        base=variables[base[1:-1].lower()]
    base_ms=int(base)
    def cadence(name, rate="updatedivider"):
        value=sections[name].get(rate,"1")
        if value.startswith("#") and value.endswith("#"):
            value=variables[value[1:-1].lower()]
        return base_ms*int(value)
    module=path.parent.name
    assert base_ms=={"Clock":5000,"System":2000,"GPU":2000,"Storage":2000,"Wifi":5000,"Network":1000}[module]
    if module=="System":
        for n in ("measureram","measurecommit","metervalueram","metervaluecommit"):
            assert cadence(n)==6000,(path,n)
    if module=="Storage":
        assert variables["cardslots"]=="8" and variables["volumeslots"]=="6"
        assert cadence("measurelayout")==2000
        for i in range(1,9):
            p=f"disk{i}"
            for direction in ("read","write"):
                raw=sections[p+direction+"raw"]
                assert raw["category"]=="PhysicalDisk" and raw["rollup"]=="0"
                assert raw["name"]=="__TECHZILLA_UNBOUND__" and raw["disabled"]=="1"
                assert cadence(p+direction+"raw")==2000
                assert sections[p+direction]["formula"].lower()==p+direction+"raw"
                assert sections[p+direction]["disabled"]=="1"
            for v in range(1,7):
                volume=f"{p}volume{v}"
                used=sections[volume+"used"]
                assert used["measure"]=="FreeDiskSpace" and used["disabled"]=="1"
                assert used["invertmeasure"]=="1" and used["diskquota"]=="0"
                assert cadence(volume+"used")==60000
                assert sections[volume+"value"]["measurename"].lower()==volume+"used"
                assert sections[volume+"value"]["percentual"]=="1"
                assert sections[volume+"branch"]["meter"]=="Shape"
            assert p+"volume7used" not in sections
        assert not any(re.match(r"disk(?:9|1\d)",n) for n in sections)
        assert not any(o.get("name")=="_Total" for o in sections.values())
    if module=="Wifi":
        for direction in ("rx","tx"):
            name=f"measure{direction}"
            measure=sections[name]
            meter=sections[f"metervalue{direction}"]
            assert cadence(name)==5000
            assert measure["measure"].lower()=="plugin" and measure["plugin"].lower()=="wifistatus"
            assert measure["wifiinfotype"].lower()==direction+"rate"
            # WiFiStatus already supplies bps. No conversion or second rate measure.
            assert "formula" not in measure and name+"raw" not in sections
            assert meter["measurename"].lower()==name
            assert '%1bps' in measure["iffalseaction"] and 'N/A' in measure["iftrueaction"]
            assert meter["autoscale"]=="2" and meter["numofdecimals"]=="1" and meter["text"]=="N/A"
    if module=="Network":
        assert cadence("measurelayout")==2000
        assert cadence("measurepublicipv4","updaterate")==cadence("measurepublicipv6","updaterate")==900000
        assert cadence("measureinternetping","updaterate")==5000
        for n in ("bestalias","bestip","bestgateway","beststatus"):
            assert cadence(n)==5000
        for i in range(1,9):
            for suffix in ("in","out"):
                name=f"adapter{i}{suffix}"
                assert cadence(name)==1000
                assert sections[name]["averagesize"]=="#LiveUpdateDivider#"
            assert cadence(f"adapter{i}ping","updaterate")==5000
            for suffix in ("alias","ip","gateway","status","rxspeed","txspeed"):
                assert cadence(f"adapter{i}{suffix}")==5000
    assert sections["rainmeter"]["skinwidth"]=="#PanelWidth#", path
    assert variables["panelwidth"]==dict(raw_sections(ROOT / "@Resources" / "Theme.inc"))["Variables"]["panelwidth"], path
    assert not any("panelwidth" in o for n,o in raw_sections(path) if n.lower()=="variables"), path
    assert "panelwidthcompact" not in variables and "panelwidthcard" not in variables, path
    for name, opts in sections.items():
        assert not ("measure" in opts and "meter" in opts),(path,name)
        for key,value in opts.items():
            for var in VARIABLE.findall(value):
                assert var.lower() in variables or var.lower() in {"@","currentpath","crlf"}, (path,name,key,var)
            if key=="meterstyle":
                for style in value.split("|"):
                    assert style.lower() in sections,(path,name,style)
            if re.fullmatch(r"measurename\d*",key):
                assert value.lower() in sections and "measure" in sections[value.lower()],(path,name,value)
        if "meter" in opts and name!="meterpanel" and "probe" not in name:
            assert "meterstyle" in opts,(path,name)
    assert "stylecard" in sections and "styleh1" in sections
    assert sections["stylelabel"]["fontweight"]=="#FontWeightLabel#"
    assert sections["stylevalue"]["fontweight"]=="#FontWeightValue#"
    assert sections["stylelabel"]["fontface"]==sections["stylevalue"]["fontface"]
    assert sections["stylelabel"]["fontsize"]==sections["stylevalue"]["fontsize"]
    assert variables["fontweightlabel"]=="400" and variables["fontweightvalue"]=="600"
    assert "meterpanel" in sections and sections["meterpanel"]["meterstyle"]=="stylePanel"
    if path.parent.name=="Network":
        for i in range(1,9):
            p=f"adapter{i}"
            for suffix in ("in","out","alias","ip","gateway","status","rxspeed","txspeed","ping"):
                assert sections[p+suffix]["disabled"]=="1",(p,suffix)
            for suffix in ("background","headerdivider","footerdivider","upvalue","downvalue"):
                assert "meter" in sections[p+suffix],(p,suffix)
        assert not any(re.match(r"adapter(?:9|1\d)",n) for n in sections)
        assert sections["meterpublicaddresses"]["meterstyle"]=="styleValue|styleStackedValue"
        assert "meterlabelpublic4" not in sections and "meterlabelpublic6" not in sections
        assert "publicaddresslines" in variables
        for i in range(1,9):
            assert f"adapter{i}bodyheight" in variables
            assert f"adapter{i}label7" not in sections
            for r in range(1,7):
                prop=f"adapter{i}property{r}"
                assert all(prop+k in variables for k in ("offset","stack","lines","align"))
    elif path.parent.name!="Storage":
        if path.parent.name=="Clock":
            assert sections["metertime"]["meterstyle"]=="stylePrimaryDisplay"
            assert sections["meterday"]["stringalign"]==sections["meterdate"]["stringalign"]=="Right"
            assert sections["styleprimarydisplay"]["fontweight"]=="#FontWeightValue#"
            assert int(variables["fontsizeprimarydisplay"])>int(variables["fontsizemetric"])
        assert not any(o.get("measure","").lower()=="script" for o in sections.values())
    return sum("meter" in v for v in sections.values()),sum("measure" in v for v in sections.values())

if __name__ == "__main__":
    files=sorted(ROOT.glob("*/*.ini"))
    assert {p.parent.name for p in files}=={"Clock","GPU","Network","Storage","System","Wifi"} and len(files)==6, files
    for path in files:
        meters,measures=check(path)
        print(f"{path.relative_to(ROOT)}: {meters} meters, {measures} measures")
    print("Static configuration checks passed")
