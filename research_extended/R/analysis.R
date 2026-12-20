# Base R reproducible analysis of the archived simulator and RTL CSVs.
# Usage from repository root: Rscript research/analysis.R . new-output-dir
args <- commandArgs(trailingOnly=TRUE)
stopifnot(length(args)==2)
root <- args[1]; out <- args[2]
if (dir.exists(out)) stop("Choose a new output directory")
dir.create(out, recursive=TRUE)
r <- read.csv(file.path(root,"results/results/spectre/recovery.csv"))
s <- read.csv(file.path(root,"results/results/spectre/results.csv"))
m <- read.csv(file.path(root,"results/results/mitigations/comparison.csv"))
w <- read.csv(file.path(root,"sim/results/sweep/comparison.csv"))
stopifnot(nrow(s)==nrow(r)*256, !anyDuplicated(s[c("trial","b")]), all(is.finite(s$latency)))
gap <- r$min_other_latency-r$secret_latency
d <- data.frame(trial=r$trial,gap_cycles=gap,recovered=r$secret==r$argmin & gap>0)
write.csv(d,file.path(out,"recovery_stats.csv"),row.names=FALSE)
write.csv(as.data.frame(table(s$latency)),file.path(out,"latency_counts.csv"),row.names=FALSE)
stopifnot(all(abs(w$hit_rate-w$hits/w$accesses)<1e-6))
png(file.path(out,"latency.png"),width=1100,height=700,res=150)
barplot(t(as.matrix(r[c("secret_latency","min_other_latency")])),beside=TRUE,
 names.arg=r$trial,ylab="Archived RTL cycles",xlab="Trial",col=c("#285F80","#D78542"),
 legend.text=c("Selected","Other minimum"),args.legend=list(x="bottomright"))
dev.off()
png(file.path(out,"cache_sweep.png"),width=1100,height=700,res=150)
q <- subset(w,trace=="locality_demo" & sweep=="ways")
plot(NULL,xlim=range(q$ways),ylim=c(0,100),xlab="Ways",ylab="Hit rate (%)")
for (i in seq_along(unique(q$policy))) {z <- q[q$policy==unique(q$policy)[i],]; z <- z[order(z$ways),]; lines(z$ways,100*z$hit_rate,type="b",col=i,pch=i)}
legend("topleft",legend=unique(q$policy),col=seq_along(unique(q$policy)),pch=seq_along(unique(q$policy)),lty=1)
dev.off()
write.csv(m,file.path(out,"mitigation_report.csv"),row.names=FALSE)
cat("Recovery:",sum(d$recovered),"/",nrow(d),"; mean separation",mean(gap),"cycles\n")
