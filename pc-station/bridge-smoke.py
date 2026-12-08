# Sent to Fusion by `pc-station\test-round smoke` (through ClaudeBridge): runs the Fusion-DFM smoke checks
# without the Scripts dialog. Writes ~/FusionDFM/logs/smoke_report.txt like the FusionDFMSmoke script does.
import os
import sys

api_dirs = [os.path.join(os.environ.get("APPDATA", ""), "Autodesk", n, "API") for n in ("Autodesk Fusion", "Autodesk Fusion 360")]
addin = next(os.path.join(d, "AddIns", "FusionDFM") for d in api_dirs if os.path.isdir(os.path.join(d, "AddIns", "FusionDFM")))
if addin not in sys.path:
    sys.path.insert(0, addin)
# drop modules cached from before the last install so the checks run the code on disk
for m in [m for m in sys.modules if m.split(".")[0] in ("fusion_addin", "dfm_engine")]:
    del sys.modules[m]

from fusion_addin import smoke  # noqa: E402

results, report = smoke.run(app)
print(report)
result = sum(1 for _, status, _ in results if status == "FAIL")
