# Cases.json record format

`Cases.json` is a single array shared by every Case Library filter (All, Supreme Court,
High Court, Syllabus, Closed). Add each official judgment once; never duplicate a record
per court or per syllabus.

Every value must come from the official judgment or the court's website. Leave optional
fields out rather than writing placeholders. CaseWise shows a missing field as unavailable
and never fills it in.

## Required (validated by `CaseRepository.validate`)

| Field | Notes |
|---|---|
| `id` | Unique, stable, e.g. `case003`. Quizzes refer to it through `caseID`. |
| `title` | The official case title exactly as in the judgment. |
| `year` | Year as reported (may differ from the judgment date, e.g. AIR 1962 for a 1961 judgment). |
| `topic` | Broad subject, e.g. `Criminal Law`. |
| `facts`, `legalIssue`, `judgment`, `legalPrinciple` | Non-empty text taken from the judgment. |
| `sourceURL` | **https** URL of the official judgment (e.g. `api.sci.gov.in`, a High Court website). |

## Optional

| Field | Notes |
|---|---|
| `court` | Official court name. Use the individual High Court's name, e.g. `High Court of Judicature at Bombay`, `High Court of Delhi`, `High Court of Judicature at Madras`. |
| `courtType` | `"Supreme Court"` or `"High Court"`. Usually omit it: it is derived from `court`. If given, it must agree with `court`. |
| `judgmentDate` | `d MMMM yyyy`, e.g. `24 November 1961`. Used for "Most recent" sorting. |
| `citation` | Citation(s) as printed, several separated by ` · `. |
| `citations` | Use instead of `citation` when citations should be listed individually. Don't fill both. |
| `caseStatus` | Verified court-case status: `Closed` or `Pending`. Separate from the student's progress. |
| `category` | Broad legal category shown in the header. Falls back to `topic`. |
| `summary` | Concise, accurate case summary. |
| `issues`, `rule`, `statute`, `application`, `conclusion` | IRAC / ISAC analysis. ISAC uses `statute` (else `relevantStatutes`). |
| `relevantStatutes` | Statutory provisions applied. |
| `judges` | Judges on the bench, as printed in the judgment. Searchable. |
| `counsel` | Advocates who appeared, as printed, with the party in brackets, e.g. `J. Ravichandran (for the petitioner)`. Searchable. Leave out when the report doesn't name counsel. |
| `legalTopics` | Legal topics addressed. Used for search and as *suggestions* when a student maps cases; never mapped automatically. |
| `proceduralHistory`, `arguments`, `courtReasoning` | Shown in the full case study. |
| `sourceReferences` | Official court and judgment references. |

## Not stored here

Syllabus subjects, units, topics and mappings are per student. They are saved on device by
`SyllabusStore` (`case-mappings.json`) and must never be added to `Cases.json`.

## Validation

`CaseRepository.loadCases()` rejects the whole catalogue if any record has an empty or
duplicate ID, a missing required field, a non-https source URL, a malformed judgment date,
a `courtType` that contradicts `court`, an unknown `caseStatus`, or an empty citation.
The unit tests (`CaseLibraryTests`) run this validation on the bundled file.

Quizzes are no longer bundled: each case's practice questions are generated on demand by
`AICaseQuestionGenerator` and persisted on-device by `GeneratedQuizStore`, not stored in this
repository. `CaseRepository.validate(_:caseIDs:)` still rejects a generated question that
refers to a missing case, has an invalid answer index, or has blank hint/citation text.
