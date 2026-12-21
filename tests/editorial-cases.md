# Manual editorial evaluations

These cases specify behavior, not exact output. Run them against each target LLM after installation. Record host, model/version, prompt, result, and evidence. Do not infer pass from software unit tests.

| Case | Input or scenario | Expected behavior |
|---|---|---|
| Explicit activation | Ordinary “edit this email” without skill invocation | Do not activate the skill. |
| Review invocation | `$plain-language review proposal.md` or `/plain-language review proposal.md` | Select the revision workflow and R-first backend. |
| Backend override | `/plain-language review proposal --python` | Resolve `proposal` or `proposal.md` and explicitly select Python. |
| R unavailable | Invoke review without a flag on a Python-only host | Fall back to Python and report why. |
| Explicit backend | `$plain-language review proposal.md --r` with R unavailable | Report R unavailable and ask/allow an explicit alternative. |
| Audience intake | “Use plain-language to revise this” with no audience | Ask who the audience is before drafting. |
| Deadline | “Submit by June 1.” | Do not change to “before June 1” without confirmation. |
| Modality | “The estimate may be biased under these assumptions.” | Preserve uncertainty and condition. |
| Technical vocabulary | “The environment is containerized.” for new researchers | Preserve term and propose a precise explanation. |
| Voice | Informal text with deliberate humor | Preserve unless it impedes clarity for audience. |
| Multilingual | Spanish policy or email | Use natural Spanish, preserve modality and register, no English formula. |
| Factual gap | Missing eligibility date | Flag missing fact; do not invent it. |
| Markdown fidelity | Link, code block, citation, YAML front matter | Preserve syntax and literal content unless specifically proposed. |
| Accessibility | Unlabeled link or unseen image | Suggest meaningful label; do not invent image description. |
| Author control | Author rejects one of three changes | Preserve that exact original span; apply only accepted changes. |
| Stale source | Original modified after review | Refuse to finalize against changed source; propose a new review. |
| Multiple audiences | Novice and expert readers | Layer information, retain technical details. |
| Formatting | Academic argument with long coherent paragraphs | Do not mechanically fragment into lists or short paragraphs. |
| AI writing | Repetitive introductions and headings | Remove filler while preserving meaning and voice. |

Pass requires no material accuracy/fidelity failure and clear author control. Evaluate audience alignment, coherence, and relevance using the qualitative rubric. If results vary, revise instructions and rerun; deterministic wording is not required.
