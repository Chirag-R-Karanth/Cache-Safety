from pathlib import Path
import csv
import matplotlib.pyplot as plt
root=Path(__file__).resolve().parents[1]
out=root/'build/professor'
out.mkdir(parents=True,exist_ok=True)
with (root/'results/results/spectre/recovery.csv').open() as f:
    rows=list(csv.DictReader(f))
x=[int(r['trial']) for r in rows]
plt.plot(x,[int(r['secret_latency']) for r in rows],'o-',label='Selected line')
plt.plot(x,[int(r['min_other_latency']) for r in rows],'s-',label='Other line minimum')
plt.xlabel('Trial'); plt.ylabel('RTL cycles'); plt.title('Archived synthetic RTL latency'); plt.legend(); plt.tight_layout()
plt.savefig(out/'latency.png',dpi=200); plt.close()
with (root/'results/results/mitigations/comparison.csv').open() as f:
    rows=list(csv.DictReader(f))
plt.bar(range(len(rows)),[int(r['leak']=='yes') for r in rows])
plt.xticks(range(len(rows)),[r['attack']+' / '+r['mitigation'] for r in rows],rotation=65,ha='right',fontsize=7)
plt.yticks([0,1],['No','Yes']); plt.title('Archived RTL model leakage'); plt.tight_layout()
plt.savefig(out/'mitigations.png',dpi=200); plt.close()
