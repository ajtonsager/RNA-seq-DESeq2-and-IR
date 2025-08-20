import pysam
import argparse
from collections import defaultdict


def parse_introns(gtf_path):
    introns = []
    with open(gtf_path) as f:
        for line in f:
            if line.startswith("#"):
                continue
            fields = line.strip().split("\t")
            chrom, source, feature, start, end, score, strand, frame, attributes = fields

            if feature != "intron":
                continue

            if chrom in ("chrM", "Mito", "mt", "chrMT"):
                continue  # Exclude mitochondrial

            attr_dict = {}
            for attr in attributes.split(";"):
                attr = attr.strip()
                if not attr:
                    continue
                key, val = attr.split(" ", 1)
                attr_dict[key] = val.strip('"')

            gene_id = attr_dict.get("gene_id")
            introns.append({
                "chrom": chrom,
                "start": int(start),
                "end": int(end),
                "strand": strand,
                "gene_id": gene_id
            })
    return introns


def classify_read(read, intron):
    start, end = intron["start"], intron["end"]
    strand = intron["strand"]

    if read.is_unmapped:
        return None

    if read.reference_start > end or read.reference_end < start:
        return None

    if read.is_reverse and strand == "+":
        return None
    if not read.is_reverse and strand == "-":
        return None

    # Check if spliced (contains N and spans intron)
    if read.cigartuples:
        ref_pos = read.reference_start
        for i, (op, length) in enumerate(read.cigartuples):
            if op == 3:  # N
                skipped_start = ref_pos
                skipped_end = ref_pos + length
                if skipped_start <= start and skipped_end >= end:
                    # Check flanking M ops (>=4nt)
                    left_ok = right_ok = False

                    if i > 0 and read.cigartuples[i-1][0] == 0 and read.cigartuples[i-1][1] >= 4:
                        left_ok = True
                    if i < len(read.cigartuples)-1 and read.cigartuples[i+1][0] == 0 and read.cigartuples[i+1][1] >= 4:
                        right_ok = True

                    if left_ok and right_ok:
                        return "spliced"
            if op in (0, 2, 3, 7, 8):  # Advance ref
                ref_pos += length

    # Unspliced cases
    if read.reference_start >= start and read.reference_end <= end:
        return "unspliced"

    # Spans junctions without N
    splice_margin = 4
    if (read.reference_start <= start <= read.reference_end and
        read.reference_end >= start + splice_margin):
        return "unspliced"
    if (read.reference_start <= end <= read.reference_end and
        read.reference_start <= end - splice_margin):
        return "unspliced"

    return None


def count_reads_per_intron(bam_path, introns):
    bamfile = pysam.AlignmentFile(bam_path, "rb")
    counts = defaultdict(lambda: {"spliced": 0, "unspliced": 0})

    for intron in introns:
        chrom = intron["chrom"]
        start = intron["start"]
        end = intron["end"]
        gene = intron["gene_id"]

        try:
            for read in bamfile.fetch(chrom, start - 100, end + 100):
                cls = classify_read(read, intron)
                if cls:
                    counts[gene][cls] += 1
        except ValueError:
            continue  # Chromosome not in BAM

    return counts


def write_counts(counts, output_path):
    with open(output_path, 'w') as out:
        out.write("gene_id\tspliced\tunspliced\tintron_retention\n")
        for gene, data in counts.items():
            s = data["spliced"]
            u = data["unspliced"]
            total = s + u
            ir = round(u / total, 4) if total > 0 else "NA"
            out.write(f"{gene}\t{s}\t{u}\t{ir}\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--input', required=True, help="Input BAM file")
    parser.add_argument('--intron_gtf', required=True, help="GTF file with introns")
    parser.add_argument('--output', required=True, help="Output TSV path")
    args = parser.parse_args()

    introns = parse_introns(args.intron_gtf)
    counts = count_reads_per_intron(args.input, introns)
    write_counts(counts, args.output)


if __name__ == "__main__":
    main()

