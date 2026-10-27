# Adaptec RAID Panel — initial Windows read-only version

Native C# / .NET Framework / WinForms desktop application. Uses the separate
official ARCCONF 3.07.23980 package, not the different binary bundled in maxView.
Does not implement a kernel driver or modify the proprietary maxView source.

Launch `Open-RAID-Panel.cmd` in the portable kit root, approve UAC, then click
«Прочитать состояние». No maxView username/password is required. Reads controller
1 using GETCONFIG; there is no automatic refresh, and repeat reads are limited
to once per 15 minutes within the running instance. One instance per session.

The connector table is parsed from the controller response, including connector,
lane, channel, Device ID and PHY. No invented port states. Device/array details
remain available in the raw response; rich disk management is not implemented.

No array creation/deletion, driver installation, firmware update, background
service, telemetry or network listener. Windows administrator privileges and a
working signed official CLI/driver remain prerequisites. The locally compiled
panel itself is unsigned. No changes to Windows Application Control are made.

Build with Windows .NET Framework csc.exe, `/target:winexe`, references to
System.Windows.Forms.dll, System.Drawing.dll and System.Core.dll.
Run `RaidPanel.exe --check <GETCONFIG-response> [preview.png]` for parser checks
and a fixture-based UI rendering test, without querying any controller.

Current hardware evidence: ASR81605ZQ, Optimal, Simple Volume, no physical disks,
16 reported lanes, 40 C at the captured reading. Current PHY limit is 6 Gbps.
Do not confuse the configured limit with the Series 8 12 Gb/s SAS capability.
Windows live disk/array workflows and Ubuntu UI are not validated/implemented.

Research: https://www.reddit.com/r/homelab/comments/1j44gkq/
https://www.thomas-krenn.com/de/wiki/Adaptec_arcconf_meldet_Controllers_found_0
https://storage.microsemi.com/nr/pdfs/series8_ds.pdf
