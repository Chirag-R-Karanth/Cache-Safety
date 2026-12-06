"""Conceptual hardware visualization, not RTL replay."""
import argparse
from pathlib import Path
import matplotlib.pyplot as plt
from matplotlib.widgets import Button
from matplotlib.patches import Rectangle
from matplotlib.animation import FuncAnimation, PillowWriter

SCENARIOS = [
 ("Cache invalidation", ["Valid line", "Invalidate: valid bit clears", "Reload misses", "Refill restores validity"], [1,0,0,1]),
 ("Pipeline squash", ["Predict branch", "Transient load", "Pipeline squash", "Cache side effect remains"], [0,0,0,1]),
 ("Permission fault", ["Permission check fails", "Transient memory activity", "Fault traps", "Residual cache state remains"], [0,0,0,1]),
 ("Mitigated squash", ["Predict branch", "Speculative fill suppressed", "Pipeline squash", "No new cache line installed"], [0,0,0,0]),
]

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--export", action="store_true")
    p.add_argument("--out", type=Path, default=Path("build/python-animations"))
    args=p.parse_args()
    fig=plt.figure(figsize=(13,7.5),facecolor="#101722")
    ax=fig.add_axes([.05,.19,.9,.73])
    state=[0,0]
    running=[False]
    def draw():
        s,k=state
        name,steps,valid=SCENARIOS[s]
        ax.clear(); ax.set_axis_off(); ax.set_xlim(0,100); ax.set_ylim(0,100)
        def txt(x,y,t,size=12,c="#e5edf5",**kw):
            ax.text(x,y,t,fontsize=size,color=c,**kw)
        def box(x,y,w,h,t,c="#26384c"):
            ax.add_patch(Rectangle((x,y),w,h,facecolor=c,edgecolor="#64748b"))
            txt(x+w/2,y+h/2,t,11,ha="center",va="center")
        txt(0,96,name,23); txt(0,89,steps[k],16,"#fbbf24")
        txt(100,96,"CONCEPTUAL MODEL | NOT RTL TRACE",10,ha="right")
        for i,n in enumerate(["IF","ID","EX","MEM","WB"]):
            active=s!=0 and k==1 and i==3
            box(i*19,72,17,10,n+("\nTransient" if active else "\nCleared" if s!=0 and k==2 and i<4 else ""), "#925b19" if active else "#26384c")
        txt(0,65,"Illustrative L1 cache array (selected line only)",12)
        for i in range(32):
            box((i%16)*5.8,53-(i//16)*9,5.2,7,("V="+str(valid[k])) if i==7 else "—","#147d69" if i==7 and valid[k] else "#26384c")
        txt(0,36,"Selected line: "+("valid" if valid[k] else "invalid / absent")+" | Backing memory unchanged")
        waves=[[0,1,0,0] if s==0 else [0]*4,[0,0,1,0] if s else [0]*4,valid]
        for j,(label,vals) in enumerate(zip(["invalidate","squash / trap","line valid"],waves)):
            y=26-j*8; txt(0,y+2,label,10)
            xs=[]; ys=[]
            for i,v in enumerate(vals[:k+1]):
                xs.extend([25+i*17,42+i*17]); ys.extend([y+v*4]*2)
            ax.plot(xs,ys,color=["#60a5fa","#f87171","#34d399"][j],lw=2)
        for i in range(4): txt(33+i*17,0,"Phase "+str(i+1),9,ha="center")
        fig.canvas.draw_idle()
    def frame(k):
        state[1]=k; draw()
    if args.export:
        args.out.mkdir(parents=True,exist_ok=False)
        for s,(name,_,_) in enumerate(SCENARIOS):
            state[0]=s
            stem=name.lower().replace(" ","_")
            a=FuncAnimation(fig,frame,frames=4,interval=1200,repeat=True)
            a.save(args.out/(stem+".gif"),writer=PillowWriter(fps=.8))
            frame(3)
            fig.savefig(args.out/(stem+".jpeg"),dpi=150,facecolor=fig.get_facecolor())
        plt.close(fig)
    else:
        buttons=[]
        def select(s): state[:]=[s,0]; draw()
        def advance(_): frame((state[1]+1)%4)
        def play(_): running[0]=not running[0]
        def tick(_):
            if running[0]: advance(None)
        for i,(name,_,_) in enumerate(SCENARIOS):
            b=Button(fig.add_axes([.05+i*.23,.105,.215,.045]),name)
            b.on_clicked(lambda _,i=i:select(i)); buttons.append(b)
        for i,(name,cb) in enumerate([("Next phase",advance),("Play / pause",play)]):
            b=Button(fig.add_axes([.32+i*.19,.035,.17,.045]),name)
            b.on_clicked(cb); buttons.append(b)
        draw()
        anim=FuncAnimation(fig,tick,interval=1200,cache_frame_data=False)
        plt.show()

if __name__=="__main__":
    main()
