Files from [Sihan Chen's repository](https://github.com/cshnican/spatial_demonstratives) released to accompany Chen, Futrell, Mahowald (2023), An information-theoretic approach to the typology of spatial demonstratives.

* `language_info.csv`: information about languages in the data set
* `readable_data_tables/`: spreadsheets with systems for each language
* `get_lang_data.py`: code for reading data tables

Processing pipeline:

1. `create_lang_csv.py`: calls `get_lang_data.py` to read `readable_data_tables/` and create `data/rawdata/nintemann_demonstratives/nintemann_demonstratives.csv`.
2. `read_demonstratives.R`: reads `data/rawdata/nintemann_demonstratives/nintemann_demonstratives.csv` and `language_info.csv`, filters to complete grids, computes distance and orientation (relation) symmetry, and writes `data/nintemann_demonstratives.csv` (requires the `combinat` R package).
