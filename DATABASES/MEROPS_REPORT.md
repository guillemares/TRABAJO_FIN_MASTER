# MEROPS Database Processing Report

Date: 10 December 2026

This report documents the changes made while preparing the MEROPS data for a peptide-protease or protease-inhibitor machine-learning dataset.

## Source location

- MEROPS archive: [meropsweb121.tar.gz](./MEROPS/meropsweb121.tar.gz)
- Generated tables: [tables](./MEROPS/tables)
- Processing notebook: [treat_databases.ipynb](./SCRIPTS/treat_databases.ipynb)
- Notebook figures: [figures](./figures)

## Database relationships

```text
peptidase_inhibitor_complex
        |
        +-- peptidase_code
        |
        +-- inhibitor_code
        |
        +-- Ki

domain
        |
        +-- code = peptidase_code or inhibitor_code
        |
        +-- sequence_id

sequence
        |
        +-- sequence_id
        |
        +-- sequence

alternative_id
        |
        +-- sequence_id
        |
        +-- alternative_id
        |
        +-- type = uniprot

seq_pdb
        |
        +-- uniprot_acc
        |
        +-- pdb_id
```

The direct relationship is therefore:

```text
MEROPS code
  -> domain.code
  -> domain.sequence_id
  -> sequence.sequence_id
  -> sequence.sequence
  -> alternative_id.sequence_id
  -> alternative_id.alternative_id
  -> seq_pdb.uniprot_acc
  -> seq_pdb.pdb_id
```

Not every MEROPS code has a corresponding sequence or PDB structure.

## Generated tables

### `peptidase_inhibitor_sequences.csv`

[peptidase_inhibitor_sequences.csv](./MEROPS/tables/peptidase_inhibitor_sequences.csv) contains one preferred protease sequence and one preferred inhibitor sequence for each mapped complex.

Current size:

- 1,389 rows
- Approximately 1.2 MB

Main columns:

| Column | Description |
|---|---|
| `complex_id` | MEROPS complex identifier |
| `peptidase_code` | MEROPS peptidase code |
| `peptidase_sequence_id` | Selected sequence identifier |
| `peptidase_sequence` | Full peptidase amino-acid sequence |
| `peptidase_protein` | Protein name |
| `peptidase_start`, `peptidase_end` | Domain or sequence boundaries |
| `inhibitor_code` | MEROPS inhibitor code |
| `inhibitor_sequence_id` | Selected sequence identifier |
| `inhibitor_sequence` | Full inhibitor amino-acid sequence |
| `inhibitor_protein` | Inhibitor protein name |
| `inhibitor_start`, `inhibitor_end` | Domain or sequence boundaries |
| `Ki` | Original text Ki value |
| `ref` | Source reference |

The preferred mapping uses a holotype sequence when available. Otherwise, the sequence ID is sorted alphabetically and the first result is selected.

This selection is only a representative sequence. It does not prove that the exact experimentally used protein was represented.

## Source table summary

### `peptidase_inhibitor_complex.csv`

[peptidase_inhibitor_complex.csv](./MEROPS/tables/peptidase_inhibitor_complex.csv) contains:

- 6,483 data rows
- 6,483 unique complex IDs
- 991 unique peptidase codes
- 1,674 distinct non-empty inhibitor codes
- 1,639 rows with a non-empty Ki value
- 4,844 rows without Ki

The original `Ki` column is text rather than numeric. Examples include:

- `5 nM`
- `0.6 fM`
- `100,000 pM`
- `1.5 nM`
- `0.2-0.4 nM`
- `nM`

The exploratory notebook parser now recognizes common concentration units and aliases, comma-separated thousands, and simple ranges. After that parser correction, 1,579 of the 1,639 non-empty Ki values can be converted to molar for plotting; 60 remain unparsed. Some unparsed entries are censored limits (for example, values beginning with `<` or `>`), while others are unitless, malformed, or otherwise ambiguous. Retain the original text and do not treat these as missing or as exact values.

It is therefore necessary to distinguish:

1. Present versus missing Ki.
2. A numeric value in a recognized unit.
3. A range, whose geometric midpoint is used only for visualization.
4. Censored, unitless, malformed, or otherwise unparsed text.

The parser deliberately does not convert censored values to exact concentrations. Its output is a first-pass cleaning aid, not a fully curated assay dataset.

![Ki availability and parseability](./figures/ki_availability.png)

![Distribution of Ki values converted to molar concentration](./figures/ki_numeric_distribution.png)

### `domain.csv`

The `domain` source table connects MEROPS codes to sequence IDs.

- 894 of 991 peptidase codes have a domain mapping.
- 477 of 1,674 non-empty inhibitor codes have a domain mapping.
- 1,368 MEROPS codes across both types have mappings.

There are 5,094 complex rows for which at least one side has no mapping.

This is the reason [peptidase_inhibitor_sequences.csv](./MEROPS/tables/peptidase_inhibitor_sequences.csv) contains only 1,389 of the 6,483 source complexes.

## Partner reuse

The complex table is a bipartite graph:

- Each row connects a peptidase code to an inhibitor code.
- A peptidase can interact with several inhibitors.
- An inhibitor can interact with several peptidases.

Verified counts:

| Metric | Result |
|---|---:|
| Peptidases with one inhibitor | 345 |
| Peptidases with more than one inhibitor | 646 |
| Maximum inhibitor partners for one peptidase | 257 |
| Inhibitors with one peptidase | 968 |
| Inhibitors with more than one peptidase | 706 |
| Maximum peptidase partners for one inhibitor | 240 |

The notebook includes:

- Histograms of partner counts.
- Circular charts comparing one partner with multiple partners.
- Bar charts for the top 15 peptidases and inhibitors by partner count.

![Partner-count distributions](./figures/partner_count_distributions.png)

![Entities with one versus multiple partners](./figures/single_vs_multiple_partners.png)

![Top peptidases and inhibitors by partner count](./figures/top_partner_counts.png)

## MEROPS family-prefix distribution

The notebook groups each code by the text before its first dot (for example, `S01.001` becomes `S01`). This is a useful first pass using MEROPS family labels, but it is not a new sequence-similarity clustering result. Prefixes are not always exactly three characters: valid identifiers such as `XT01.001` and `LI25.002` have four-character prefixes, so the parser accepts the literal prefix rather than assuming a fixed width.

| Entity | Complex rows | Rows with a valid code | Missing codes | Malformed codes | Distinct codes | Prefix families |
|---|---:|---:|---:|---:|---:|---:|
| Peptidases | 6,483 | 6,483 | 0 | 0 | 991 | 169 |
| Inhibitors | 6,483 | 6,127 | 356 | 0 | 1,674 | 124 |

There are 703 observed peptidase-family/inhibitor-family combinations among rows where both codes are present. The most frequent combinations are S01–J01 (305 records), S01–I04 (217), M10–J04 (193), C01–I25 (141), and A02–J05 (139). These record counts reflect repeated database observations and are not counts of unique structures or independent assays.

The most represented peptidase families by complex-record count are S01 (1,549 rows; 145 distinct codes), C01 (770; 94), and M10 (418; 35). For inhibitors, they are J04 (654; 162), J01 (461; 201), and J10 (444; 95).

![Distinct codes and complex-record counts by family](./figures/merops_family_distributions.png)

The heatmap below shows the 12 most represented families on each side, selected by complex-record count. It shows where records are concentrated; an empty cell is not evidence that the pair was tested and found not to interact.

![Observed family-pair record counts](./figures/merops_family_pair_heatmap.png)

## Sequence coverage

### `sequence.csv`

[sequence.csv](./MEROPS/tables/sequence.csv):

- 1,256,053 data rows plus header
- Approximately 2.9 GB
- 1.4 GB when stored as Parquet

The sequence file must not be loaded entirely into memory. The notebook streams it and retains only the sequence IDs required by the pair table.

The compact pair table contains 159,447 unique sequence IDs from the full-domain mapping check, although this is not the number stored in the final one-representative-per-code table.

## PDB coverage

The PDB mapping was evaluated for the 1,389 compact pair rows:

| Side | In PDB | Not in PDB |
|---|---:|---:|
| Peptidase | 537 | 852 |
| Inhibitor | 202 | 1,187 |

This means PDB coverage is based on a UniProt accession connected to a sequence ID and is not proof of an experimentally resolved peptidase-inhibitor complex. It is entity-level presence, not evidence that the matching peptidase and inhibitor occur together in the same structure. A PDB ID can represent a homolog or a different chain.

The source [seq_pdb.csv](./MEROPS/tables/seq_pdb.csv) contains approximately 48,417 PDB mapping rows.

![Sequence mapping coverage](./figures/sequence_pair_mapping_coverage.png)

![PDB coverage for peptidases and inhibitors](./figures/pdb_mapping_coverage.png)

## Notebook additions

The following sections were added to [treat_databases.ipynb](./SCRIPTS/treat_databases.ipynb):

1. MEROPS sequence-pair construction.
2. Ki availability, parsing, and distribution plots.
3. Sequence and PDB coverage plots.
4. Peptidase and inhibitor partner-count plots.
5. Family-prefix distributions and the family-pair heatmap.

## Recommended project route: from MEROPS to co-folded features

### 1. Decide the prediction target before making labels

The current MEROPS column is `Ki`, not `Kd`. They are different measurements: do not relabel Ki as Kd or assume a direct conversion. If the scientific target is Kd, collect measured Kd values and their assay conditions separately. With the current table, the more defensible first target is either:

- regression/ranking on curated, numeric Ki values (often represented as pKi = `-log10(Ki [M])`), or
- a binary inhibition label, but only after collecting experimentally tested non-inhibitory pairs as well as inhibitors.

The complex table contains reported interactions, not a complete screen of tested and non-tested pairs. Missing Ki does not mean “non-inhibitor,” and an absent peptidase-inhibitor pair is not a valid negative label by itself. With only known positive interactions, a calibrated inhibition probability cannot be learned as an ordinary supervised binary classifier.

### 2. Curate the modeling table and the protein constructs

Use the 1,389-row sequence-joined file as a starting point, not as 1,389 independent structures or exact assay constructs. Keep an assay-level table (original Ki text, reference, organism/construct if available, units, and censoring) separate from a fold-level table. Deduplicate co-folding jobs by the actual sequence pair and construct boundaries, while retaining multiple measurements as separate observations.

For each side, verify the sequence ID and whether the selected representative covers the mature catalytic domain or inhibitor domain used in the assay. Preserve important inhibitor loops, disulfides, termini, and known processing; avoid automatically sending signal peptides, long propeptides, or unrelated domains into a pilot. Keep the original sequences and record every crop or trimming operation.

The current parser converts 1,579 Ki values for plotting and leaves 60 present values unparsed. Before using these as model labels, manually review units, ranges, censored inequalities, assay types, and duplicate/conflicting reports. For regression, use only measurements with interpretable concentration units and document how ranges are handled; do not silently substitute their plotted midpoint as an exact label.

### 3. Establish an exact-complex structural benchmark

Use `seq_pdb.csv` to find candidate structures, then inspect the PDB entries and chains. Confirm that the peptidase and inhibitor are present together in the same experimentally resolved complex, that both chains match the intended sequences, and that the observed construct represents the relevant binding state. The current counts of 537 peptidase and 202 inhibitor PDB mappings are entity-level coverage only, not a count of co-complexes.

For exact co-complex examples, compare Boltz-2 predictions with the experimental structure after sequence alignment. Evaluate interface recovery and pose agreement (for example, interface contacts and interface RMSD), not confidence scores alone. A predicted high-confidence pose is not experimental evidence of inhibition.

### 4. Run a small, stratified Boltz-2 pilot — not all rows

Do **not** co-fold all 6,483 source rows yet. Many rows do not have both preferred sequences, and multiple records can reuse the same sequence pair. First select a manageable pilot (for example, 20–50 unique, sequence-resolved pairs) stratified across:

- peptidase and inhibitor families, including both common and less represented groups;
- peptide versus larger protein inhibitors and sequence/construct lengths;
- numeric Ki availability; and
- whether an exact experimental co-complex is available for validation.

Include known co-complexes as positive structural controls and a few challenging families, then run replicate seeds for a subset to assess pose stability. Compare full-length versus biologically justified mature-domain constructs where uncertain. Use the Boltz-2 structure output to test feasibility, active-site placement, interface quality, confidence, runtime, and failure modes before scaling.

Boltz2ESI is a useful *design precedent*: it uses MSA-guided co-folding to localize an enzyme pocket, followed by an MSA-free local refold, and combines local structural features with evolutionary and molecular context. Its task is enzyme–small-molecule substrate compatibility, however, not peptide/protein inhibitor potency. The two-stage idea should therefore be benchmarked for these protein/peptide pairs rather than transferred as a validated recipe.

Do not treat Boltz-2's built-in affinity output as a Ki/Kd estimate for these pairs. Its affinity head is designed around protein–small-molecule affinity data and an IC50-related target; protein–protein/peptide inhibition is a different domain. Use Boltz-2 here primarily as a candidate structure generator, then train and calibrate a task-specific predictor against MEROPS/assay labels.

### 5. Extract interface features and establish baselines

For accepted pilot structures, extract interpretable features such as interface contact counts and area, hydrogen bonds, salt bridges, hydrophobic contacts, clashes, interface confidence, and distances/orientation relative to catalytic residues. MEROPS family-residue annotations can help define catalytic-site context. Keep structural confidence and fold failures as explicit quality fields rather than dropping them silently.

Compare at least:

1. a family/sequence-only baseline;
2. an interface-feature-only model; and
3. a combined sequence-plus-structure model.

For a numeric target, begin with a carefully curated pKi regression/ranking task. For inhibition probability, first obtain tested negative pairs from experiments or literature. Synthetic pose decoys can teach a model to distinguish plausible from implausible interfaces, but they do not automatically represent biological non-binders.

### 6. Evaluate for generalization, then scale

Split by peptidase sequence clusters/families and inhibitor sequence clusters/families—not random complex rows—so close homologues and repeated pairs cannot leak across train and test. Include a stricter leave-family-out test if the aim is to predict unseen families. Report regression metrics such as MAE and Spearman correlation for pKi, or AUROC, AUPRC, MCC, and calibration for a properly labeled classifier. Compare every structural model with the sequence-only baseline.

Only after the pilot reproduces known structures reasonably and the validation scheme is fixed should co-folding be scaled to unique, sequence-resolved construct pairs. Preserve failed folds and exclusions in the results table; they are part of the coverage and reliability assessment.

### How the reference papers apply

- [Boltz2ESI preprint](../BIBLIOGRAPHY/2026.07.30.741672v1.full.pdf): supports trying co-folding plus local interface/evolutionary features for enzyme–substrate compatibility. It does not directly validate inhibition-probability or Ki/Kd prediction for protein inhibitors.
- [CLIMBS paper](../BIBLIOGRAPHY/ci6c00126.pdf) ([DOI](https://doi.org/10.1021/acs.jcim.6c00126)): provides an example of interface-focused structural classification and synthetic negative structures. Its carbohydrate task and “failed design” negatives should not be reused as biological peptidase-inhibitor negatives without independent validation.
- [Boltz-2 paper](https://pmc.ncbi.nlm.nih.gov/articles/PMC12262699/): relevant to complex structure generation and its small-molecule affinity head; the affinity target is not a substitute for Ki or Kd in this dataset.
- [MEROPS classification overview](https://www.ebi.ac.uk/merops/index.shtml): explains the family/clan classification used for stratification and later sequence-similarity analysis.

## Current conclusion

The next step should be **label/construct curation and an exact-complex benchmark**, followed by a small, family-stratified co-folding pilot. Cofolding every MEROPS row now would spend compute on missing/repeated representatives and would not solve the key problem: the current interaction table does not supply reliable negative labels or a homogeneous Ki/Kd target.
