# ATAC-seq Analysis Pipeline

这是一个基于 Shell 的自动化 ATAC-seq 数据分析流程。
包含从数据获取（SRA 转 FASTQ）到比对、过滤、Shift 校正及可视化的完整上游分析。

## 📂 包含的脚本

1. **`sra_tans.sh`**: 
   - 使用 `fasterq-dump` 批量将 SRA 文件转换为 FASTQ 格式。
   - 自动压缩生成的 FASTQ 文件为 `.gz` 格式。
   
2. **`run_ATAC.sh`**: 
   - 完整的 ATAC-seq 处理流程。
   - 包含：QC (fastp) -> 比对 (Bowtie2) -> 过滤 (去除线粒体/低质量比对) -> ATAC Shift 校正 -> BigWig 生成 -> 质控统计。

## 🛠️ 依赖工具 (Requirements)

请确保服务器环境已安装以下软件（建议使用 Conda 环境）：

- sra-tools (fasterq-dump)
- fastp
- bowtie2
- samtools
- deeptools (alignmentSieve, bamCoverage, plot-bamstats)
- gzip

## ⚙️ 配置说明 (Configuration)

**在运行 `run_ATAC.sh` 之前，请务必打开脚本并修改以下路径配置：**

```bash
# 在脚本开头的配置区域修改：
THREADS=20          # 根据你的服务器配置调整线程数
BT2_INDEX_BASE="..." # 你的 Bowtie2 参考基因组索引路径
BLACKLIST="..."      # ENCODE Blacklist 文件路径（用于过滤）
```

## 🚀 使用方法 (Usage)

1. 数据准备 (SRA to FASTQ)

确保目录下有 raw_data 文件夹，并且其中包含 data_name.txt（包含 SRA ID 列表）。
bash
bash sra_tans.sh

2. 运行主流程 (Run Pipeline)

脚本接受三个参数：<SampleName> <Read1> <Read2>
单样本运行示例：
bash
bash run_ATAC.sh SRR21590129 raw_data/SRR21590129_1.fastq.gz raw_data/SRR21590129_2.fastq.gz

批量运行示例 (For Loop)：
bash
### 假设你有一个样本列表 ID
cat sample_list.txt | while read id; do
    bash run_ATAC.sh $id raw_data/${id}_1.fastq.gz raw_data/${id}_2.fastq.gz
done

## 📊 输出结果 (Outputs)

脚本会自动创建以下目录结构：
02_clean_data/: 存放过滤后的 clean reads (fastp)
qc_stats/: 存放比对质控统计图表 (plot-bamstats)
最终结果文件包括：
*.sorted.bam: 比对并排序的文件
*.filtered.sorted.bam: 去除线粒体后的文件
*.shifted.sorted.bam: 经过 Tn5 转座酶 Shift 校正的文件
*.bw: 用于 IGV 可视化的 BigWig 文件

## 📝 Notes

本流程基于 hg38 参考基因组编写，如使用其他物种请更换索引。
脚本针对双端测序 (Paired-end) 数据设计。

