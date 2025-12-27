#!/bin/bash

# ================= 配置区域 =================
# 线程数（根据服务器修改）
THREADS=20

# 输入数据
RAW_FQ1=$2
RAW_FQ2=$3
# ================= 配置区域 (Configuration) =================
# ⚠️ 请在使用前修改为你自己的参考基因组路径
# 参考基因组 Bowtie2 索引
BT2_INDEX_BASE="/path/to/your/genome/index/hg38"

# 黑名单文件
BLACKLIST="/path/to/your/blacklist/hg38-blacklist.v2.bed"

# 输出文件名前缀
SAMPLE=$1

# ===========================================

CLEAN_DIR="./02_clean_data"
mkdir -p ${CLEAN_DIR}

# ================= 2. 质控与清洗  =================
echo ">>> 开始处理样本: ${SAMPLE}"

# 运行 fastp (自动去接头 + 过滤)
# 注意：这里把输出文件直接定义好了
CLEAN_FQ1="${CLEAN_DIR}/${SAMPLE}_1.clean.fq.gz"
CLEAN_FQ2="${CLEAN_DIR}/${SAMPLE}_2.clean.fq.gz"
HTML_REPORT="${CLEAN_DIR}/${SAMPLE}.fastp.html"
JSON_REPORT="${CLEAN_DIR}/${SAMPLE}.fastp.json"

fastp \
  --in1 ${RAW_FQ1} \
  --in2 ${RAW_FQ2} \
  --out1 ${CLEAN_FQ1} \
  --out2 ${CLEAN_FQ2} \
  --html ${HTML_REPORT} \
  --json ${JSON_REPORT} \
  --thread ${THREADS} \
  --detect_adapter_for_pe \
  --qualified_quality_phred 20 \
  --length_required 30

echo ">>> fastp 清洗完成！"

# ===========================================

# 1. 序列比对 - Bowtie2
echo "Step 1: Bowtie2 Alignment..."
bowtie2 -p ${THREADS} --very-sensitive -X 2000 -x ${BT2_INDEX_BASE} -1 ${CLEAN_FQ1} -2 ${CLEAN_FQ2} -S ${SAMPLE}.sam

# 2. 质量控制 - 统计线粒体比例
echo "Step 2: Quality Control (Mito Ratio)..."
# 统计总reads数 (排除header)
TOTAL_READS=$(grep -v "^@" ${SAMPLE}.sam | wc -l)
# 统计比对到chrM的reads数
MITO_READS=$(grep -v "^@" ${SAMPLE}.sam | grep "chrM" | wc -l)

echo "Total Reads: ${TOTAL_READS}"
echo "Mitochondrial Reads: ${MITO_READS}"
if [ $TOTAL_READS -gt 0 ]; then
    MITO_RATIO=$(echo "scale=4; $MITO_READS / $TOTAL_READS * 100" | bc)
    echo "Mitochondrial Ratio: ${MITO_RATIO}%"
fi

# 3. 数据过滤 - 去除chrM和低质量reads，排序并建索引
echo "Step 3: Filtering chrM and low quality reads..."
# grep -v 剔除chrM，samtools -q 20 剔除低质量，然后排序
grep -v "chrM" ${SAMPLE}.sam | \
samtools view -b -q 20 - | \
samtools sort -@ ${THREADS} -o ${SAMPLE}.filtered.sorted.bam

# 建索引 (alignmentSieve需要)
samtools index ${SAMPLE}.filtered.sorted.bam

# 4. 数据处理 - ATACshift校正
echo "Step 4: ATAC-seq Shift Correction..."
alignmentSieve --ATACshift \
    --bam ${SAMPLE}.filtered.sorted.bam \
    -o ${SAMPLE}.shifted.bam \
    -p ${THREADS}

# alignmentSieve输出的bam通常需要再次排序和建索引
samtools sort -@ ${THREADS} -o ${SAMPLE}.shifted.sorted.bam ${SAMPLE}.shifted.bam
samtools index ${SAMPLE}.shifted.sorted.bam

# 5. 结果生成 - BigWig可视化
echo "Step 5: Generating BigWig..."
bamCoverage --bam ${SAMPLE}.shifted.sorted.bam \
    -o ${SAMPLE}.shifted.bw \
    --normalizeUsing CPM \
    --blackListFileName ${BLACKLIST} \
    --numberOfProcessors ${THREADS}

# 6. 可视化统计 - samtools stats + plot-bamstats
echo "Step 6: Bam Stats and Visualization..."
mkdir -p qc_stats
samtools stats -@ ${THREADS} ${SAMPLE}.shifted.sorted.bam > qc_stats/${SAMPLE}.stats
plot-bamstats -p qc_stats/${SAMPLE}_plot qc_stats/${SAMPLE}.stats

echo "All tasks completed."


# ---------- 运行命令 ------------
# SRR* 是样本ID前缀，根据实际情况调整
# for id in SRR21590129 SRR21590130 SRR21590133 SRR21590134
# do
#     echo "正在处理样本: $id ..."
    
#     # 构造文件名
#     r1="${id}_1.fastq.gz"
#     r2="${id}_2.fastq.gz"
    
#     nohup ./run_ATAC.sh $id ../raw_data/$r1 ../raw_data/$r2 > ${id}.log 2>&1 &
# done
