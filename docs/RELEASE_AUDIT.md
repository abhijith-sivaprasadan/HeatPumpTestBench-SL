# P1–P5 portfolio release audit — 23 December 2026
Scope: public package, original exported evidence and recorded outcome consistency, not new host simulation.

- Public audit: 18 SLX ZIP containers tested, 26 redacted artifact and two derived inventory hashes checked, all local inline Markdown links resolved, 338 cross-phase case-index rows (including overlapping campaigns and derived IDs, not independent experiment count).
- 21 original host ZIP hashes matched the published registers. Full original archives remain separately held.
- P1: all 11 omitted golden fixtures reproduced byte-for-byte from Python reference (Python 3.12.16 / NumPy 2.3.5). Both public P1 evidence audit scripts replayed successfully. Run P1/python/restore_golden.py before P1 MATLAB on a public checkout; no need to change acceptance conditions.
- P2: archived P2.2 compressor audit replayed over both original archives (57 runs, 49 pass/8 fail); P2.3b static audit passed against restored minimal inventory. The P2.4b inventory is also restored with exact consumed name/path fields. Derived inventory hashes and original hashes in evidence/inventory_derivatives.json; historical optional inventories and private archives remain omitted. P2.1 and Python HX property recalculation not rerun here (CoolProp not installed); existing host evidence retained.
- P3 public accounting audit passed; P3.3 full corrected archive replay passed.
- P4 and both complementary P5 archive audits replayed successfully. Counts retained, no threshold/physics changed.
- Historical release/package status language is superseded by this closeout; some historical audit scripts need the original private archives and are not self-contained. No real-time, HIL, physical shutdown or experimental qualification. No software license selected.
- Use `python tools/audit_release.py` from repository root with NumPy and pandas available. Optional `--archives PATH` matches the original archives. This checks package integrity, not model validity.

P7 extension: both host archives independently replayed, 26 full and four pilot runs; four shared traces reproduced exactly after CSV parsing, all baseline and tight comparisons met frozen gates. P7 public evidence manifests included in release audit.

## P8 diagnostic closeout

[Final investigation](P8_CLOSEOUT.md): all four isolated evaporator runs completed without warnings. Original water tables failed local mass conservation; analytical reference-density control passed both settings but had a different stored mass response. Full coupled continuation unqualified, not attempted beyond nominal anchor. No threshold relaxation or physical model promotion.
