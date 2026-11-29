# Clean-room provenance

Spotlight Partition Manager is independently implemented from public format specifications:

- UEFI Specification, GUID Partition Table format and CRC32 definition:
  <https://uefi.org/specifications>
- Wikipedia, MBR partition table layout and protective MBR value `0xEE`:
  <https://en.wikipedia.org/wiki/Master_boot_record>
- Microsoft FAT32 file system specification (public format reference):
  <https://learn.microsoft.com/en-us/windows/win32/fileio/file-system-functionality>

No Microsoft binary, leaked source, decompiler output, or third-party implementation is included.
Only the unmodified V standard library and operating-system file APIs are used.
