cat ../raw_data/data_name.txt | while read id; do
    echo "Processing $id ..."
    # 指向 raw_data 里的文件夹
    fasterq-dump --split-3 --threads 8 --outdir ../raw_data ../raw_data/$id
    
    echo "Compressing $id ..."
    # 压缩生成的文件
    gzip ../raw_data/${id}*.fastq
done
