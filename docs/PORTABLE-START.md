# Simple source launchers

Added 2026-10-29. Existing entry points were preserved.

| System | Entry |
| --- | --- |
| Windows | Double-click `Start.bat` |
| macOS | `sh Start.command`; optionally `chmod +x Start.command` once for Finder |
| Ubuntu | `sh start.sh` |

Windows Start.bat opens the in-memory simulator. POSIX start.sh runs Cargo offline against tests/fixtures/controller-empty.txt; this is saved-report CLI output, not the WinForms GUI or physical controller.

Run commands from this project directory; shell launchers also locate their own directory when invoked by path. macOS native execution is unverified. Do not copy a Python virtualenv between operating systems. Install Node/Python/Rust and any project-specific prerequisites separately; wrappers do not install packages. `NODE_EXE` / `PYTHON_EXE` can select a runtime in the new POSIX wrappers; existing launchers may use their own documented selection. No OS services are registered.
