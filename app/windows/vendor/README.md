# ARCCONF

The panel reads the controller through ARCCONF, the official command-line tool
from Microchip. Its license does not allow redistribution, so it is not included.

1. Download `arcconf_v3_07_23980.zip` from the
   [vendor site](https://ww1.microchip.com/downloads/eula/aemDocuments/documents/adaptec/software/arcconf_v3_07_23980.zip).
   Product page: <https://www.microchip.com/en-us/adaptec>.
2. Copy everything from `windows_x64/cmdline` to `app/windows/vendor/arcconf`:
   `arcconf.exe`, `afaapi.dll`, `storarc.dll`, `msvcp110.dll`, `msvcr110.dll`,
   `License.txt` and `README.TXT`.

Do not use the copy from the maxView package
(`msm_windows_x64_v3_07_23980.zip`): on the test computer it found no controllers.
