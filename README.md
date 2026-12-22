# Cache-Safety | Python visualisation


From repository root, install `matplotlib` and `pillow` using `python -m pip install matplotlib pillow`.

Interactive: `python python_visualization/cache_lab.py`

Export: `python python_visualization/cache_lab.py --export --out build/python-animations`

Choose a new output directory each time. Four GIFs and four JPEGs are generated locally. The selected cache line, pipeline stages and timing phases are conceptual, not VCD replay or physical FPGA measurements. Existing RTL and CSVs are unchanged. The earlier standalone animation package was rendered; this repository adaptation requires fresh execution validation.


The branch also includes a compact archived-data plotter: `python deliverables/plot.py`. Output goes to `build/professor`.

[Project overview](https://github.com/Chirag-R-Karanth/Cache-Safety/tree/main) · [Branch index](https://github.com/Chirag-R-Karanth/Cache-Safety/blob/main/README.md#deliverables)
