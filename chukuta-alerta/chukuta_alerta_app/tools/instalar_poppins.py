from pathlib import Path
from urllib.request import urlretrieve
root = Path(__file__).resolve().parents[1]
folder = root / "assets/fonts"
folder.mkdir(parents=True, exist_ok=True)
base = "https://raw.githubusercontent.com/google/fonts/main/ofl/poppins/"
weights = {"Regular":400,"Medium":500,"SemiBold":600,"Bold":700,"ExtraBold":800}
for name in weights:
    urlretrieve(base + "Poppins-" + name + ".ttf", folder / ("Poppins-" + name + ".ttf"))
urlretrieve(base + "OFL.txt", folder / "OFL.txt")
pub = root / "pubspec.yaml"
s = pub.read_text()
if "family: Poppins" not in s:
    s += "\n  fonts:\n    - family: Poppins\n      fonts:\n" + "".join(f"        - asset: assets/fonts/Poppins-{name}.ttf\n          weight: {weight}\n" for name, weight in weights.items())
    pub.write_text(s)
app = root / "lib/app.dart"
s = app.read_text()
if "fontFamily: 'Poppins'" not in s:
    app.write_text(s.replace("useMaterial3: true,", "useMaterial3: true,\n        fontFamily: 'Poppins',"))
print("Poppins configurada. Ejecuta flutter pub get.")
