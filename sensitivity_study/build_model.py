"""Compile models/SmartDistrictHeating.mo -> build/district.exe and keep only the needed outputs."""
import re, subprocess
import run_sweep as r
r.BUILD.mkdir(exist_ok=True)
(r.BUILD/"build.mos").write_text('''loadModel(Modelica,{"4.1.0"}); getErrorString();
loadFile("../models/SmartDistrictHeating.mo"); getErrorString();
buildModel(SmartDistrictHeating.CompleteDistrict, fileNamePrefix="district", stopTime=691200, numberOfIntervals=2304, tolerance=1e-6, outputFormat="csv"); getErrorString();
''')
print(subprocess.run([r.OM_BIN + r"\omc.exe", "build.mos"], cwd=r.BUILD, stdin=subprocess.DEVNULL, capture_output=True, text=True, encoding="utf-8", errors="replace").stdout)
xml = r.BUILD/"district_init.xml"; s = xml.read_text(encoding="utf-8")
flt = "|".join(k.replace(".", "[.]") for k in r.KEEP)      # 187 MB -> 2 MB per run
s, n = re.subn(r'(variableFilter\s*=\s*)"[^"]*"', lambda m: m[1] + '"' + flt + '"', s)
assert n == 1; xml.write_text(s, encoding="utf-8")
