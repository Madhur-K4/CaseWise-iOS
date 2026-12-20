# Case extraction report

Generated 16 November 2026 from the PDFs in `Legal Judgements/`.
Outputs: `Data/Cases.generated.json` (records), `Data/case_extraction_audit.json` (page references, validation results, unresolved items).
**Update (16 November 2026):** at the student's request all 11 records were merged into `Data/Cases.json` (13 cases in total; the original backed up outside the project). `judges` and `counsel` were added from each PDF, and `case010` now has a source URL (see below).

## Summary

| | |
|---|---|
| Judgments intended | 12 |
| PDFs found and processed | **11** (one intended judgment is missing from the folder) |
| Records generated | 11 (`case003`–`case013`) |
| Decode with existing `LegalCase` model | 11 / 11 |
| Pass `CaseRepository.validate` | 11 / 11 |
| Duplicate IDs or titles vs. existing records | none |
| Model changes required | none (see "Model compatibility") |

## Before production integration

1. **Supply the missing 12th judgment.**
2. **Official source URLs.** None of the PDFs contains a document-specific official court URL.
   - 8 Supreme Court records use the Indian Kanoon page printed on each PDF (`https://indiankanoon.org/doc/<id>/`). The app's case study shows this behind "Open official judgment", so either replace these with official Supreme Court URLs or relabel the link (see "Optional model change").
   - The 2 Madras High Court records use `https://www.mhc.tn.gov.in/judis`, the court portal printed on the orders, not a link to the specific order.
   - `case010` (Mohd. Mustaq, Delhi HC): **correction.** This report originally said the PDF had no URL. The Indian Kanoon link `indiankanoon.org/doc/66194488` is printed in the footer of all 8 pages, so `sourceURL` is now `https://indiankanoon.org/doc/66194488/`, like the Supreme Court records.
3. **Confirm the judge in `case013`** from the official copy (see below).
4. **Legal editorial review** of the explanatory fields (`summary`, `legalPrinciple`, `application`, `legalTopics`).

## How fields were filled

- **Court's own findings and orders:** `facts`, `issues`, `rule`, `courtReasoning`, `judgment`, `conclusion`, `proceduralHistory`, `arguments`. These restate the judgment and are traceable to the page references in the audit file.
- **Explanatory restatements for students:** `summary`, `legalPrinciple`, `application`, `legalTopics`. They are written only from the cited pages and add no outside facts.
- **Statutes:** the provisions in force and applied at the time (IPC, CrPC 1898 or 1973, BNS/BNSS 2023 for the 2025–26 orders). Section 375 IPC in `case006` is recorded "as quoted in the judgment, prior to later amendments".
- **Citations:** the principal reporters (AIR, SCR, SCC, SCC (Cri), JT, SCALE) as printed. Spacing was normalised in a few cases (e.g. `AIR1954SC39` → `AIR 1954 SC 39`, `AIR 2014 SUPREME COURT 2756` → `AIR 2014 SC 2756`). The full printed list for each case is kept in the audit file. High Court orders with no printed citation have no `citations` field.
- **`year`:** the judgment year. The existing `case001` uses its reporting year (1962 for a 1961 judgment); that record was left unchanged.
- **`caseStatus: "Closed"`** only where the judgment itself finally disposes of the whole matter: final Supreme Court criminal appeals and the disposed writ petition. It is omitted where a trial remains pending, the matter was remitted, compliance was listed, or finality cannot be verified from the PDF.
- **Victim anonymity:** in `case006` and `case008` the prosecutrix and her relatives are not named, consistent with section 228A IPC and the directions in *State of Punjab v. Gurmit Singh*.
- **No syllabus mappings** are stored in any record. `legalTopics`, `relevantStatutes` and `category` carry the metadata for later classification.

## Case-by-case

| ID | Case | Court | Date | Citations | Status | Validation |
|---|---|---|---|---|---|---|
| case003 | Trimbak v. The State of Madhya Pradesh | Supreme Court of India | 12 March 1953 | AIR 1954 SC 39 | Closed | ok (Indian Kanoon URL) |
| case004 | K. N. Mehra v. The State of Rajasthan | Supreme Court of India | 11 February 1957 | 1957 AIR 369; 1957 SCR 623; 1957 SCC 192 | Closed | ok (Indian Kanoon URL) |
| case005 | Dr. Vimla v. Delhi Administration | Supreme Court of India | 29 November 1962 | 1963 AIR 1572; 1963 SCR Supl. (2) 585 | Closed | ok (Indian Kanoon URL) |
| case006 | Tuka Ram and Anr. v. State of Maharashtra | Supreme Court of India | 15 September 1978 | 1979 AIR 185; 1979 SCR (1) 810; 1979 SCC (2) 143 | Closed | ok (Indian Kanoon URL) |
| case007 | Mrs. Rupan Deol Bajaj and Anr. v. Kanwar Pal Singh Gill and Anr. | Supreme Court of India | 12 October 1995 | 1996 AIR 309; 1995 SCC (6) 194; JT 1995 (7) 299; 1995 SCALE (5) 670 | omitted (remitted for trial) | ok (Indian Kanoon URL) |
| case008 | The State of Punjab v. Gurmit Singh & Ors. | Supreme Court of India | 16 January 1996 | 1996 AIR 1393; 1996 SCC (2) 384; 1996 (1) SCR 532; JT 1996 (1) 298; 1996 SCALE (1) 309 | Closed | ok (Indian Kanoon URL) |
| case009 | Sushil Kumar Sharma v. Union of India and Ors. | Supreme Court of India | 19 July 2005 | AIR 2005 SC 3100; 2005 (6) SCC 281; 2005 SCC (Cri) 1473; (2005) 6 JT 266 (SC); 2005 (5) SCALE 523 | Closed | ok (Indian Kanoon URL) |
| case010 | Mohd. Mustaq v. The State (NCT of Delhi) | High Court of Delhi | 24 January 2013 | none printed | omitted | ok (Indian Kanoon URL) |
| case011 | Arnesh Kumar v. State of Bihar & Anr. | Supreme Court of India | 2 July 2014 | AIR 2014 SC 2756; 2014 (8) SCC 273; 2014 (3) SCC (Cri) 449; 2014 (8) SCALE 250 | omitted (underlying case not concluded) | ok (Indian Kanoon URL) |
| case012 | Ekambaram v. The State of Tamilnadu rep. by the Inspector of Police and Anr. | High Court of Judicature at Madras | 14 November 2025 | none printed | omitted (listed for compliance) | ok (court portal URL) |
| case013 | Selvi @ Saroja v. The State of Tamilnadu, Rep. by the Inspector of Police, Kovilpatti East Police Station | High Court of Judicature at Madras (Madurai Bench) | 21 April 2026 | none printed | omitted (trial pending) | ok (court portal URL) |

### case003 — Trimbak (2 pages)
Section 411 IPC: the three things the prosecution must prove; recovery from an open field does not prove possession; appeals against acquittal. Acquittal restored.
*Unresolved:* only the author (Mahajan, J.) is printed, not the full bench; no appeal number.

### case004 — K. N. Mehra (8 pages)
Theft of an aircraft. Absence of consent and dishonest intention are distinct ingredients; temporary deprivation is enough under sections 23 and 24 IPC, unlike English larceny. Conviction upheld; sentence reduced to time served.

### case005 — Dr. Vimla (10 pages)
Meaning of "fraudulently" (sections 25 and 464 IPC): deceit plus an advantage to the deceiver or a non-economic injury to the deceived. Acquitted of forgery.
*Discrepancies:* Indian Kanoon's "Bench" line omits Subba Rao, J., who delivered the judgment. The headnote text is truncated ("s. 467 and of"); the judgment body (sections 467 and 468) was used.

### case006 — Tuka Ram (10 pages)
Consent and clause Thirdly of section 375 IPC as it then stood; the prosecution must prove every ingredient. Convictions set aside.
*Discrepancies:* the High Court judgment date is printed both as "12th/13th December, 1978" (impossible: after this judgment) and as 12 October 1976, so no High Court date was recorded. The headnote mislabels Ganpat as appellant No. 1; the judgment body was followed.

### case007 — Rupan Deol Bajaj (14 pages)
Quashing an FIR (the *Bhajan Lal* categories); the test for outraging modesty under sections 354 and 509 IPC; section 95 IPC does not apply; reasons are required when a Magistrate accepts a closure report over the complainant's objections. Sent for trial.
*Unresolved:* outcome of the trial; the High Court is not named beyond "the High Court".

### case008 — Gurmit Singh (15 pages)
Testimony of the prosecutrix needs no corroboration as a rule of law; delay in the FIR; in camera trial under section 327(2) and (3) CrPC; anonymity. Respondents convicted.
*Unresolved:* appeal number not printed.

### case009 — Sushil Kumar Sharma (6 pages)
Section 498A IPC upheld: possible misuse does not invalidate a provision. Writ disposed of.

### case010 — Mohd. Mustaq (8 pages, Delhi HC)
Circumstantial evidence (the five *Sharad Birdhichand Sarda* conditions); unreliable identification. Acquitted.
*Corrected:* the Indian Kanoon URL printed on every page is now used. *Other:* no citation; trial court not named; paragraph 14 contains an apparent slip ("Mustaq, Habibullah and the appellant").

### case011 — Arnesh Kumar (7 pages)
Arrest under sections 41 and 41A CrPC for offences punishable up to seven years; binding directions to police and Magistrates. Provisional bail made absolute.
*Note:* the judgment refers to a seven-year maximum while also stating that the maximum under section 498-A is three years; the record states both accurately.

### case012 — Ekambaram (3 pages, Madras HC)
Quashing non-compoundable offences on compromise: individual dispute vs. overriding public interest. FIR quashed subject to Rs. 5,000 costs.
*Discrepancies:* FIR printed as "Crime No.625 of 2024" but "dated 15.09.2025" (partly truncated), so neither was recorded. The prayer says "Section 528 of B.N.S."; BNSS section 528 was used. Precedent spellings are printed as "Parbathbhai Aahir" and "K.Bharthi Devi v. State of Telengana".

### case013 — Selvi @ Saroja (9 pages, Madras HC, Madurai Bench)
Recall of a witness under section 311 CrPC at a late stage; admissibility under section 27 of the Evidence Act left to the trial court. Petition dismissed.
*Discrepancy to confirm:* the PDF metadata names G.R. Swaminathan, J., but the coram and signature name **L. Victoria Gowri, J.**, which is what the record uses. The Tamil confession text is unreadable in the extraction and was not used.

## Judges and counsel

`judges` comes from the bench printed in each PDF (for `case003` only the author, Mahajan, J., is printed; for `case005` the author, Subba Rao, J., is added from the bench block, which Indian Kanoon's summary line omits; for `case013` the coram, L. Victoria Gowri, J.). `counsel` lists advocates named as appearing before the deciding court, as printed:
- `case004`, `case005`, `case006`: from the appearance line in the report.
- `case007`: from the judgment text (Indira Jaisingh; Mr. Tulsi, Additional Solicitor General; Mr. Sanghi). A. S. Chahal, named in a quoted Magistrate's order, appeared in the lower court and is not listed.
- `case010`, `case012`, `case013`: from the appearance block of the order. In `case012` the truncated "(Crl. S" is completed as "(Crl. Side)" from paragraph 6.
- `case003`, `case008`, `case009`, `case011`: the PDFs don't name counsel, so the field is omitted.

## Model compatibility

The only model change is two optional fields, `judges` and `counsel` (added 16 November 2026), so existing records keep decoding. Every other field already existed in `LegalCase`:
- the original required fields;
- the optional fields from earlier phases, including the `courtType`, `citations` and `legalTopics` added in the case-library phase.

The original `citation` string field is not used in new records; `citations` is used instead, as `Data/CASE_SCHEMA.md` recommends. The existing records still decode and validate unchanged; this is checked in `CaseWiseTests/GeneratedCasesTests.swift`.

### Optional model change (not applied)
Add `sourceKind: String?` (for example `"official"`, `"officialPortal"`, `"secondary"`) so the case study can label a non-official link as "Open judgment text" instead of "Open official judgment".
- **Backward compatibility:** optional, so all existing and generated records keep decoding; records without it would keep today's label. It needs one small view change in `CaseSourceReferencesCard`.
- **Alternative:** replace the Indian Kanoon URLs with official ones before integration, in which case no model change is needed.

## Validation performed

- JSON parsed. Types checked against `LegalCase`: strings, integer `year`, string arrays.
- Required text fields are non-empty and `year` is plausible.
- IDs are unique across existing and generated records, and no titles are duplicated.
- `judgmentDate` parses as `d MMMM yyyy` and matches `year`.
- `courtType` agrees with `court`, and `caseStatus` is `Closed` or `Pending` where present.
- No record has both `citation` and `citations`.
- Every PDF in the folder maps to exactly one record and one audit entry.
- Swift: all 11 records decode with the app's `LegalCase`, pass `CaseRepository.validate`, and are bundled unchanged in `Cases.json`; the court-type and High Court identity checks pass.
