# Provenance
Host inputs are original Windows MATLAB R2024b Update 9 result archives. This public tree contains selected CSV, JSON, figures and warning scans and the SHA-256 of their source archives. Earlier phase directories contain historical prepared-run documentation that sometimes says host execution pending; the root P3 closeout and host results supersede these statements. P3.3 attempt 01 is archived (standalone assertions passed, plant simulations blocked); corrected attempt 02 passed all preregistered screens, independently recomputed from full exported traces. Original raw MAT/trace archives and hashes remain separate; not a full data archive. Public model copies have sanitized creator metadata and compressed ZIP entries, with other internal bytes verified unchanged. Original hashes do not match derivative public models; see redactions.json. Optional old audit scripts requiring omitted raw data or nested archives need the original private packages. Core P3.3 and P3.2 runners are self-contained in this tree.

P4: [executed Test Manager campaign](host/P4/README.md) with 59/59 acceptance cases, 177/177 custom criteria, one intended checker failure and 1,250/1,250 classifier cases. Public evidence includes diagnostic summaries, selected trace samples, original archive hash and export hashes; original MLDATX, reports and raw traces retained separately due to size and machine metadata.

P5: [attempt 01](host/P5/attempt_01/README.md), seven native simulations independently audited; structural compatibility error retained; [attempt 02](host/P5/attempt_02/README.md) passed 165/165 structural cases. [Combined closeout](host/P5/closeout.json) records 213,103 audited rows.

Release packaging: P1 golden traces can be restored using P1/python/restore_golden.py and exact original hashes. The compact P2.3b/P2.4b discovery inventories are verified derivatives of omitted originals; see inventory_derivatives.json. Original omission records remain historical. See docs/RELEASE_AUDIT.md.

P6: [native operating-envelope campaign](host/P6/README.md), 42 completed, 24 PASS and 18 FLAGGED; independently audited 927,810 trace rows and seven repeat pairs. Original archive hash and member hashes retained; public case summaries, 12 host figures and three derived figures included.

P7: [diagnostic campaign](host/P7/README.md), 26 completed (3 PASS, 23 FLAGGED), 564,226 independently audited full-campaign rows, four pilot traces reproduced. Full and pilot hashes, case evidence and full host figures retained.

P8: [pilot 01 nominal gate failure](host/P8/pilot_01/README.md), 23,040 rows independently audited; original physical criteria passed, local mass residual failed; no controlled-boundary tests attempted.

P8: [refinement 01](host/P8/refinement_01/README.md), 139,850 rows across three tighter solver settings, all FLAGGED by unchanged local mass gate; no full campaign.

P8: [native mass diagnostic 01](host/P8/native_mass_01/README.md), 12 balances independently reconstructed, six water checks FLAGGED; alternative property parameterization pending host.

P8: [TL derivative candidate 01](host/P8/tl_candidate_01/README.md), 139,693 trace rows, three physically equivalent but FLAGGED.

P8: [isolated evaporator 01](host/P8/tl_isolation_01/README.md), four completed, original tables fail both solvers, analytical control passes both; no full P8 promotion.
